#!/bin/sh
set -u

ROOT=$(cd "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d) || exit 1

trap 'rm -rf "$TMP"; exit 130' INT TERM
trap 'rm -rf "$TMP"' EXIT

PASS=0
FAIL=0

ok() {
	PASS=$((PASS + 1))
	printf 'ok   %s\n' "$1"
}
fail() {
	FAIL=$((FAIL + 1))
	printf 'FAIL %s\n' "$1"
}

# ---- extract ----
if sh -c '! "$1"' sh "$ROOT/bin/extract" >/dev/null 2>&1; then
	ok "extract: no args exits 1"
else
	fail "extract: no args exits 1"
fi

mkdir "$TMP/x"
printf 'hello\n' >"$TMP/x/a.txt"
(cd "$TMP/x" && tar -czf ../a.tar.gz a.txt)
(cd "$TMP" && "$ROOT/bin/extract" a.tar.gz >/dev/null 2>&1)
if [ -f "$TMP/a/a.txt" ]; then
	ok "extract: tar.gz -> auto subdir"
else
	fail "extract: tar.gz -> auto subdir"
fi

# ---- pack ----
(cd "$TMP/x" && "$ROOT/bin/pack" "$TMP/p.tar.gz" a.txt >/dev/null 2>&1)
if [ -f "$TMP/p.tar.gz" ] && tar -tzf "$TMP/p.tar.gz" | grep -q 'a.txt'; then
	ok "pack: creates tar.gz"
else
	fail "pack: creates tar.gz"
fi

if sh -c '! "$1" "$2" "$3"' sh "$ROOT/bin/pack" "$TMP/z.gz" /nonexistent-xyz >/dev/null 2>&1; then
	ok "pack: missing source rejected"
else
	fail "pack: missing source rejected"
fi

# ---- bak ----
printf 'v1\n' >"$TMP/f.txt"
"$ROOT/bin/bak" "$TMP/f.txt" >/dev/null 2>&1
D=$(date +%Y%m%d)
if [ -f "$TMP/f.txt.bak.$D" ]; then
	ok "bak: creates .bak.YYYYMMDD"
else
	fail "bak: creates .bak.YYYYMMDD"
fi

"$ROOT/bin/bak" "$TMP/f.txt" >/dev/null 2>&1
if [ -f "$TMP/f.txt.bak.$D.1" ]; then
	ok "bak: same-day second backup uses .1"
else
	fail "bak: same-day second backup uses .1"
fi

# ---- swap ----
printf 'A\n' >"$TMP/sa.txt"
printf 'B\n' >"$TMP/sb.txt"
"$ROOT/bin/swap" "$TMP/sa.txt" "$TMP/sb.txt" >/dev/null 2>&1
if [ "$(cat "$TMP/sa.txt")" = "B" ] && [ "$(cat "$TMP/sb.txt")" = "A" ]; then
	ok "swap: exchanges contents"
else
	fail "swap: exchanges contents"
fi

# ---- trash ----
mkdir -p "$TMP/home"
printf 'x\n' >"$TMP/home/t.txt"
XDG_DATA_HOME="$TMP/home/data" "$ROOT/bin/trash" "$TMP/home/t.txt" >/dev/null 2>&1
if [ -f "$TMP/home/data/Trash/files/t.txt" ] && [ -f "$TMP/home/data/Trash/info/t.txt.trashinfo" ]; then
	ok "trash: moves file and writes .trashinfo"
else
	fail "trash: moves file and writes .trashinfo"
fi

# ---- calc ----
if [ "$("$ROOT/bin/calc" '1 + 2' 2>/dev/null)" = "3" ]; then
	ok "calc: integer arithmetic"
else
	fail "calc: integer arithmetic"
fi

# ---- port ----
if sh -c '! "$1" abc' sh "$ROOT/bin/port" >/dev/null 2>&1; then
	ok "port: non-numeric rejected"
else
	fail "port: non-numeric rejected"
fi

# ---- psg ----
sleep 30 &
_psg_pid=$!
if "$ROOT/bin/psg" sleep 2>/dev/null | grep -q "$_psg_pid"; then
	ok "psg: finds running process"
else
	fail "psg: finds running process"
fi
kill "$_psg_pid" 2>/dev/null

# ---- lib/nav.sh ----
(. "$ROOT/lib/nav.sh" && mkcd "$TMP/navtest" && [ "$PWD" = "$TMP/navtest" ]) >/dev/null 2>&1
if [ -d "$TMP/navtest" ]; then
	ok "nav: mkcd creates and cds"
else
	fail "nav: mkcd creates and cds"
fi

# ---- summary ----
printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
