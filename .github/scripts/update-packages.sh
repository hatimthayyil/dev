#!/usr/bin/env bash
# Usage: update-packages.sh update
#        update-packages.sh build
#        update-packages.sh pull-request
# The steps of .github/workflows/update-packages.yml, which share files in RUNNER_TEMP.
# Reads BASE, BRANCH, GH_REPO, RUN_URL and GITHUB_EVENT_NAME from the environment.
set -euo pipefail

state=$RUNNER_TEMP
system=x86_64-linux

versions() {
  nix eval --json ".#packages.$system" --apply 'builtins.mapAttrs (_: package: package.version or "")'
}

# True when BRANCH already holds this update on top of the checked-out commit.
proposed() {
  git fetch --quiet --depth 2 origin "$BRANCH" 2>/dev/null || return 1
  [[ $(git rev-parse --verify --quiet 'FETCH_HEAD^') == "$(git rev-parse HEAD)" ]] &&
    git diff --quiet FETCH_HEAD -- pkgs
}

update() {
  versions >"$state/before.json"
  devenv shell -- update
  versions >"$state/after.json"

  local changed=true
  if [[ -z $(git status --porcelain -- pkgs) ]]; then
    echo "No package changed."
    changed=false
  elif [[ $GITHUB_EVENT_NAME == schedule ]] && proposed; then
    # Otherwise every scheduled run would rebuild and push the same update.
    echo "$BRANCH already holds this update."
    changed=false
  fi
  echo "changed=$changed" >>"$GITHUB_OUTPUT"
}

build() {
  local name names result failed=false
  mapfile -t names < <(jq -r 'keys[]' "$state/after.json")
  : >"$state/builds.tsv"
  for name in "${names[@]}"; do
    echo "::group::Build $name"
    result=built
    if ! nix build ".#packages.$system.$name" --no-link --print-build-logs; then
      result=failed
      failed=true
    fi
    echo "::endgroup::"
    printf '%s\t%s\n' "$name" "$result" >>"$state/builds.tsv"
  done
  echo "failed=$failed" >>"$GITHUB_OUTPUT"
}

pull_request() {
  local name result before after version title number body moved=() message=()
  body=$(mktemp)
  {
    echo "\`update\` changed the packages in \`pkgs/\`. Run: $RUN_URL"
    echo
    echo "| Package | Version | Build |"
    echo "|---|---|---|"
  } >"$body"
  while IFS=$'\t' read -r name result; do
    before=$(jq -r --arg name "$name" '.[$name] // ""' "$state/before.json")
    after=$(jq -r --arg name "$name" '.[$name]' "$state/after.json")
    if [[ $before != "$after" ]]; then
      version="\`$before\` → \`$after\`"
      moved+=("$name $before -> $after")
    elif [[ -n $(git status --porcelain -- "pkgs/$name") ]]; then
      version="\`$after\`, recipe changed"
    else
      version="\`$after\`, unchanged"
    fi
    echo "| \`$name\` | $version | $result |" >>"$body"
  done <"$state/builds.tsv"

  title="chore(pkgs): update packages"
  message=(-m "$title")
  if ((${#moved[@]})); then
    printf -v title '%s, ' "${moved[@]}"
    title="chore(pkgs): update ${title%, }"
    message+=(-m "$(printf '%s\n' "${moved[@]}")")
  fi

  git config user.name "github-actions[bot]"
  git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
  git switch --quiet --force-create "$BRANCH"
  git add pkgs
  # --no-verify: `devenv shell` installed the pre-commit hook, and a hook failure would keep
  # the update out of the pull request.
  git commit --quiet --no-verify "${message[@]}"
  git push --quiet --force origin "$BRANCH"

  number=$(gh api "repos/$GH_REPO/pulls?state=open&head=${GH_REPO%%/*}:$BRANCH" --jq '.[0].number // empty')
  if [[ -n $number ]]; then
    gh api --silent --method PATCH "repos/$GH_REPO/pulls/$number" -f title="$title" -F body=@"$body"
    echo "Updated pull request #$number."
  else
    gh pr create --base "$BASE" --head "$BRANCH" --title "$title" --body-file "$body"
  fi
}

case ${1:-} in
  update) update ;;
  build) build ;;
  pull-request) pull_request ;;
  *)
    echo "usage: update-packages.sh update | build | pull-request" >&2
    exit 1
    ;;
esac
