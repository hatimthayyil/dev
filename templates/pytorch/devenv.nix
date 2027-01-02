# Development environment for PyTorch with uv
#
# See full reference at https://devenv.sh/reference/options/

{
  # https://devenv.sh/basics/
  enterShell = ''
    python --version
    uv --version
  '';

  # Off, since PyTorch is a download of a few GB: `uv sync`, or the first `uv run python`, gets it.
  # languages.python.uv.sync.enable = true;

  # https://devenv.sh/git-hooks/
  # git-hooks.hooks.shellcheck.enable = true;
}
