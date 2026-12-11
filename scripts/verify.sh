#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

usage() {
  printf 'Usage: bash scripts/verify.sh <%s> [expected-sha]\n' 'config|test' >&2
  exit 2
}

[[ $# -ge 1 && $# -le 2 ]] || usage
case "$1" in
  config) command=(node --check Gruntfile.js) ;;
  test) command=(yarn test-i18n) ;;
  *) usage ;;
esac

head=$(git rev-parse HEAD)
expected=${2:-}
initial_status=$(git --no-optional-locks status --porcelain --untracked-files=normal)
if [[ -n "$expected" ]]; then
  if [[ "$expected" != "$head" ]]; then
    printf 'Expected HEAD %s, found %s.\n' "$expected" "$head" >&2
    exit 2
  fi
fi

status=0
"${command[@]}" || status=$?

if [[ $(git rev-parse HEAD) != "$head" ]]; then
  printf 'HEAD changed during verification. Run the check again.\n' >&2
  status=2
fi

final_status=$(git --no-optional-locks status --porcelain --untracked-files=normal)

report() {
  # The backticks are Markdown delimiters in the report.
  # shellcheck disable=SC2016
  printf '### Verification: %s\n\n- SHA: `%s`\n- Command: `%s`\n- Exit code: %s\n' "$1" "$head" "${command[*]}" "$status"
  if [[ -n "$initial_status" || -n "$final_status" ]]; then
    printf '%s\n' '- Checkout includes uncommitted files.'
  fi
}

report "$1"
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
  report "$1" >> "$GITHUB_STEP_SUMMARY"
fi
exit "$status"
