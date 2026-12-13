# Shared by the lab scripts. Always leave stdout available for generated IR.
lab_step() {
  printf '[%s +%ss] %s\n' "$LAB_NAME" "$SECONDS" "$*" >&2
}

lab_error() {
  printf '[FAIL] %s line %s (exit %s): %s\n' "$1" "$2" "$3" "$4" >&2
  if [[ ${GITHUB_ACTIONS:-} == true ]]; then
    printf '::error::%s failed at line %s (exit %s)\n' "$1" "$2" "$3" >&2
  fi
}

trap 'lab_error "$0" "$LINENO" "$?" "$BASH_COMMAND"' ERR
if [[ ${LAB_DEBUG:-0} == 1 ]]; then
  PS4='+ ${BASH_SOURCE##*/}:${LINENO} '
  set -x
fi
