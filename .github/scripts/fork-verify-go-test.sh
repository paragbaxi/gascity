#!/usr/bin/env bash
# Run the named tests of one package, verbose, and fail unless each name
# printed a "--- PASS: <name>..." line.
#
#     fork-verify-go-test.sh <package> <test name>...
#
# go test exits 0 when -run matches no test ("testing: warning: no tests to
# run"), so a renamed test leaves its step green while it checks nothing:
# fork-verify.yml named TestFirstStoreWithWork for four months after #4747
# renamed it TestBestStoreWithWork (2026-08-04). Each name is matched as -run
# reads it, unanchored, so a name can stand for every test it is a part of.
set -euo pipefail

if [ "$#" -lt 2 ]; then
  echo "usage: fork-verify-go-test.sh <package> <test name>..." >&2
  exit 2
fi
pkg=$1
shift
pattern=$(IFS='|'; echo "$*")
log=$(mktemp)
trap 'rm -f "$log"' EXIT

go test "$pkg" -run "$pattern" -count=1 -v 2>&1 | tee "$log"

missing=()
for name in "$@"; do
  grep -Eq -- "--- PASS: [A-Za-z0-9_/]*${name}" "$log" || missing+=("$name")
done
if [ "${#missing[@]}" -gt 0 ]; then
  echo "::error::fork-verify: no test in ${pkg} passed for: ${missing[*]}. go test runs nothing for a name that matches no test, and still exits 0: find what the test is called now (git log -S'<name>') and name that." >&2
  exit 1
fi
echo "fork-verify: a test passed for each of the $# names in ${pkg}"
