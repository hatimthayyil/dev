#!/usr/bin/env bash
# Usage: update.sh update
#        update.sh build
#        update.sh pull-request
#        update.sh upload
#        update.sh merge
# The steps of .github/workflows/update.yml, which share files in RUNNER_TEMP.
# Reads BASE, BRANCH, GH_REPO and RUN_URL from the environment; upload reads NIKS3, NIKS3_SERVER_URL and
# NIKS3_TOKEN_SCRIPT.
set -euo pipefail

state=$RUNNER_TEMP
system=x86_64-linux
# What `update` writes.
updated=(flake.lock devenv.lock pkgs)

# {"<input or package>": "<date and revision, or version>"}
inputs() {
  jq --slurp --sort-keys 'map(.nodes) | add
    | with_entries(select(.value.locked.rev)
      | .value = (.value.locked | "\(.lastModified | todate[:10]) \(.rev[:9])"))' devenv.lock flake.lock
}
packages() {
  nix eval --json ".#packages.$system" --apply 'builtins.mapAttrs (_: package: package.version or "")'
}

update() {
  local changed=true
  inputs >"$state/inputs-before.json"
  packages >"$state/packages-before.json"
  devenv shell -- update
  inputs >"$state/inputs-after.json"
  packages >"$state/packages-after.json"

  if [[ -z $(git status --porcelain -- "${updated[@]}") ]]; then
    echo "Nothing changed."
    changed=false
  fi
  echo "changed=$changed" >>"$GITHUB_OUTPUT"
}

# Runs a build that prints its store paths. Records its result for the pull request, the paths for the upload.
record() {
  local kind=$1 name=$2 result=built
  shift 2
  echo "::group::Build $kind $name"
  "$@" | grep --only-matching '/nix/store/[^"]*' | tee --append "$state/paths.txt" || result=failed
  echo "::endgroup::"
  echo "$kind $name: $result"
  printf '%s\t%s\t%s\n' "$kind" "$name" "$result" >>"$state/builds.tsv"
}

build() {
  local name names failed=false
  : >"$state/builds.tsv"
  : >"$state/paths.txt"
  df --human-readable /nix
  mapfile -t names < <(jq -r 'keys[]' "$state/packages-after.json")
  for name in "${names[@]}"; do
    record package "$name" nix build ".#packages.$system.$name^*" --no-link --print-out-paths --print-build-logs
  done
  for name in envs/*/; do
    name=$(basename "$name")
    record environment "$name" devenv shell -- check "$name"
  done
  df --human-readable /nix
  if grep --quiet 'failed$' "$state/builds.tsv"; then
    failed=true
  fi
  echo "failed=$failed" >>"$GITHUB_OUTPUT"
}

# Lines of name, before and after for each value that differs. "none" is an added or removed name.
moved() {
  jq --raw-output --null-input --slurpfile before "$state/$1-before.json" --slurpfile after "$state/$1-after.json" '
    $before[0] as $b | $after[0] as $a | ($b + $a | keys[]) | select($b[.] != $a[.])
    | [., $b[.] // "none", $a[.] // "none"] | @tsv'
}

pull_request() {
  local kind name before after result title number body titles=() lines=()
  body=$(mktemp)
  {
    echo "Run: $RUN_URL"
    echo
    echo "| Moved | From | To |"
    echo "|---|---|---|"
    for kind in inputs packages; do
      while IFS=$'\t' read -r name before after; do
        echo "| \`$name\` | \`$before\` | \`$after\` |"
        lines+=("$name $before -> $after")
        if [[ $kind == packages ]]; then
          titles+=("$name $before -> $after")
        elif [[ ${titles[0]:-} != inputs ]]; then
          titles+=(inputs)
        fi
      done < <(moved "$kind")
    done
    echo
    echo "| Built | Result |"
    echo "|---|---|"
    while IFS=$'\t' read -r kind name result; do
      echo "| $kind \`$name\` | $result |"
    done <"$state/builds.tsv"
  } >"$body"

  if ((${#titles[@]})); then
    printf -v title '%s, ' "${titles[@]}"
    title="chore: update ${title%, }"
  else
    title="chore: update package hashes"
  fi

  git config user.name "github-actions[bot]"
  git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
  git switch --quiet --force-create "$BRANCH"
  git add "${updated[@]}"
  # --no-verify: `devenv shell` installed the pre-commit hook, and a hook failure would keep
  # the update out of the pull request.
  git commit --quiet --no-verify -m "$title" -m "$(printf '%s\n' "${lines[@]}")"
  git push --quiet --force origin "$BRANCH"

  number=$(gh api "repos/$GH_REPO/pulls?state=open&head=${GH_REPO%%/*}:$BRANCH" --jq '.[0].number // empty')
  if [[ -n $number ]]; then
    gh api --silent --method PATCH "repos/$GH_REPO/pulls/$number" -f title="$title" -F body=@"$body"
    echo "Updated pull request #$number."
  else
    number=$(gh pr create --base "$BASE" --head "$BRANCH" --title "$title" --body-file "$body")
    number=${number##*/}
    echo "Opened pull request #$number."
  fi
  echo "$number" >"$state/number"
}

# Uploads what was built, with all that it needs at run time. niks3 leaves out what the cache has.
upload() {
  local paths
  mapfile -t paths < <(sort --unique "$state/paths.txt")
  "$NIKS3" push --auth-token-script "$NIKS3_TOKEN_SCRIPT" "${paths[@]}"
}

# Merges what was built. The merge commit holds exactly that tree, and the push is refused when
# $BASE has moved since the checkout: the pull request then stays open, and the next run retries.
merge() {
  local commit
  commit=$(git commit-tree "$BRANCH^{tree}" -p "$BRANCH^" -p "$BRANCH" \
    -m "Merge pull request #$(<"$state/number") from ${GH_REPO%%/*}/$BRANCH" \
    -m "$(git log -1 --format=%s "$BRANCH")")
  git push origin "$commit:refs/heads/$BASE"
}

case ${1:-} in
  update) update ;;
  build) build ;;
  pull-request) pull_request ;;
  upload) upload ;;
  merge) merge ;;
  *)
    echo "usage: update.sh update | build | pull-request | upload | merge" >&2
    exit 1
    ;;
esac
