#!/bin/sh
# Every check, side by side. From the top of the repository: sh tools/ci/check.sh
out=$(mktemp -d) || exit 1
trap 'rm -rf "$out"' EXIT
run() { name=$1; shift; ("$@" > "$out/$name.log" 2>&1; echo $? > "$out/$name.code") & }
run syntax sh -c 'find . -name "*.lua" -not -path "./.git/*" -exec sh -c "for f; do luac5.1 -p \"\$f\" || exit 1; done" sh {} +'
run toc python3 tools/ci/toc.py
run curseforge python3 tools/curseforge/test_upload.py
run locales lua5.1 tests/locales.lua
run gui lua5.1 tests/gui/test.lua
run helper lua5.1 tests/helper/test.lua
run neats lua5.1 tests/neats/test.lua
run combat lua5.1 tests/combat/test.lua
run probe lua5.1 tests/probe.lua
wait
bad=0
for c in "$out"/*.code; do
    n=$(basename "$c" .code)
    if [ "$(cat "$c")" = 0 ]; then echo "ok    $n: $(tail -1 "$out/$n.log")"; else bad=1; echo "FAIL  $n"; tail -30 "$out/$n.log"; fi
done
exit $bad
