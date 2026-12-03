#!/usr/bin/env bash
# Run the cattery test suites and print a PASS/FAIL line per test.
#
#   tests/run-tests.sh [pattern]   only tests whose "file :: group :: test" matches (grep -E)
#   nix flake check                the CI gate (checks.unit-tests and checks.module-eval)
#
# Tests of one file share their evaluated configurations, so each file runs in
# a single `nix eval` and its results print as soon as that file finishes.
set -uo pipefail
cd "$(dirname "$0")"

RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BOLD=$'\033[1m'
RESET=$'\033[0m'
pattern="${1:-}"

CATTERY_ROOT="$(cd .. && pwd)"
export CATTERY_ROOT

prelude='
  flake = builtins.getFlake (builtins.getEnv "CATTERY_ROOT");
  inputs = flake.inputs // { self = flake; };
  inherit (inputs.nixpkgs) lib;
'

lines=$(nix eval --raw --impure --expr "
  let $prelude in
  lib.concatMapStringsSep \"\n\" (t: \"\${t.file}\t\${t.group}\t\${t.test}\")
    (import ./list-tests.nix { inherit lib inputs; })
" 2>/dev/null) || {
  echo "failed to enumerate tests, re-run with:" >&2
  echo "  nix eval --impure --expr 'import ./tests/list-tests.nix { ... }' --show-trace" >&2
  exit 1
}

declare -A selected=()
files=()
while IFS=$'\t' read -r file group test; do
  [ -n "${file:-}" ] || continue
  if [ -n "$pattern" ] && ! grep -Eq -- "$pattern" <<<"$file :: $group :: $test"; then
    continue
  fi
  [ -n "${selected[$file]+x}" ] || files+=("$file")
  selected[$file]+="$group"$'\t'"$test"$'\n'
done <<<"$lines"

errFile=$(mktemp)
trap 'rm -f "$errFile"' EXIT

total=0
passed=0
failed=0
failedNames=()

for file in "${files[@]}"; do
  printf '%s%s%s\n' "$BOLD" "$file" "$RESET"
  # Names go through the environment, so quotes and `$` in them are harmless.
  out=$(CATTERY_FILE="$file" CATTERY_SELECTED="${selected[$file]}" nix eval --raw --impure --expr "
    let $prelude in
    import ./run-one.nix {
      inherit lib inputs;
      file = builtins.getEnv \"CATTERY_FILE\";
      selected = builtins.getEnv \"CATTERY_SELECTED\";
    }" 2>"$errFile")
  if ! jq -e 'type == "array"' >/dev/null 2>&1 <<<"$out"; then
    count=$(grep -c . <<<"${selected[$file]}")
    total=$((total + count))
    failed=$((failed + count))
    failedNames+=("$file :: <whole file>")
    printf '%s[FAIL]%s %s could not be evaluated\n' "$RED" "$RESET" "$file"
    grep -v "^warning:" "$errFile" | tail -n 15 | sed 's/^/    /'
    continue
  fi
  while IFS=$'\t' read -r status group test detail; do
    name="$file :: $group :: $test"
    total=$((total + 1))
    if [ "$status" = "false" ]; then
      passed=$((passed + 1))
      printf '%s[PASS]%s %s\n' "$GREEN" "$RESET" "$name"
    else
      failed=$((failed + 1))
      failedNames+=("$name")
      printf '%s[FAIL]%s %s\n' "$RED" "$RESET" "$name"
      printf '%b\n' "$detail"
    fi
  done < <(jq -r '.[] | [(.failed | tostring), .group, .test, .detail] | @tsv' <<<"$out")
done

printf '\n  %-9s %d\n  %-9s %d\n  %-9s %d\n' total: "$total" passed: "$passed" failed: "$failed"

if [ "$failed" -gt 0 ]; then
  printf '\n%sFailed tests:%s\n' "$YELLOW" "$RESET"
  printf '    %s\n' "${failedNames[@]}"
  exit 1
fi
