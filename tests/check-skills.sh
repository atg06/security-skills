#!/bin/sh
# Checks every skills/<name>/ folder: SKILL.md with frontmatter `name` (equal to
# the folder name) and `description`, a non-empty example.md, SKILL.md at most
# 160 lines ("about 150"), and a row in the README skill table.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
fail=0
n_ok=0
for d in "$root"/skills/*/; do
    [ -d "$d" ] || continue
    name=$(basename "$d")
    f="$d/SKILL.md"
    if [ ! -f "$f" ]; then echo "FAIL $name: no SKILL.md"; fail=1; continue; fi
    [ "$(sed -n 1p "$f")" = "---" ] || { echo "FAIL $name: SKILL.md does not start with frontmatter"; fail=1; }
    fm=$(sed -n '2,/^---$/p' "$f")
    printf '%s\n' "$fm" | grep -qx "name: $name" || { echo "FAIL $name: frontmatter name is not '$name'"; fail=1; }
    printf '%s\n' "$fm" | grep -q '^description: ..' || { echo "FAIL $name: frontmatter has no description"; fail=1; }
    [ -s "$d/example.md" ] || { echo "FAIL $name: no example.md, or it is empty"; fail=1; }
    lines=$(wc -l < "$f")
    [ "$lines" -le 160 ] || { echo "FAIL $name: SKILL.md has $lines lines (max 160)"; fail=1; }
    grep -Fq "| [$name](skills/$name/) |" "$root/README.md" || { echo "FAIL $name: not in the README skill table"; fail=1; }
    n_ok=$((n_ok + 1))
done
[ "$fail" -eq 0 ] && echo "ok: $n_ok skills checked"
exit "$fail"
