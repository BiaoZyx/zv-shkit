#!/bin/sh
set -u

usage() {
    cat <<'EOF'
Usage: install.sh [-p prefix] [-f rcfile] [-u]
  -p prefix   install under PREFIX/bin and PREFIX/lib/tools (default: $HOME/.local)
  -f rcfile   append PATH+source block to rcfile (marked, removable with -u)
  -u          uninstall
  -h          show this help
EOF
}

PREFIX=$HOME/.local
RCFILE=
UNINSTALL=0

while getopts 'p:f:uh' opt; do
    case "$opt" in
        p) PREFIX=$OPTARG ;;
        f) RCFILE=$OPTARG ;;
        u) UNINSTALL=1 ;;
        h) usage; exit 0 ;;
        *) usage >&2; exit 1 ;;
    esac
done
shift $((OPTIND - 1))

while [ "${PREFIX%/}" != "$PREFIX" ]; do PREFIX=${PREFIX%/}; done
[ -z "$PREFIX" ] && PREFIX=/

BIN_DIR=$PREFIX/bin
LIB_DIR=$PREFIX/lib/tools
MARK_BEGIN='# >>> tools >>>'
MARK_END='# <<< tools <<<'

ROOT=$(cd "$(dirname "$0")" && pwd)
[ -d "$ROOT/bin" ] || { printf 'install: no bin/ under %s\n' "$ROOT" >&2; exit 1; }
[ -f "$ROOT/lib/nav.sh" ] || { printf 'install: no lib/nav.sh under %s\n' "$ROOT" >&2; exit 1; }

_rc_add() {
    _rc=$1
    [ -f "$_rc" ] || : > "$_rc" || return 1
    if grep -qF "$MARK_BEGIN" "$_rc"; then
        printf 'install: %s already has a tools block, skipping\n' "$_rc"
        return 0
    fi
    {
        printf '\n%s\n' "$MARK_BEGIN"
        printf 'case ":$PATH:" in\n'
        printf '    *":%s:"*) ;;\n' "$BIN_DIR"
        printf '    *) PATH="%s:$PATH" ;;\n' "$BIN_DIR"
        printf 'esac\n'
        printf 'export PATH\n'
        printf '[ -f "%s" ] && . "%s"\n' "$LIB_DIR/nav.sh" "$LIB_DIR/nav.sh"
        printf '%s\n' "$MARK_END"
    } >> "$_rc" || return 1
    printf 'install: appended tools block to %s\n' "$_rc"
}

_rc_remove() {
    _rc=$1
    [ -f "$_rc" ] || return 0
    grep -qF "$MARK_BEGIN" "$_rc" || return 0
    awk -v b="$MARK_BEGIN" -v e="$MARK_END" '
        $0 == b { skip = 1; next }
        $0 == e { skip = 0; next }
        !skip
    ' "$_rc" > "$_rc.tools.tmp" && mv "$_rc.tools.tmp" "$_rc" || return 1
    printf 'install: removed tools block from %s\n' "$_rc"
}

if [ "$UNINSTALL" -eq 1 ]; then
    for f in "$ROOT"/bin/*; do
        name=${f##*/}
        if [ -e "$BIN_DIR/$name" ]; then
            rm -f "$BIN_DIR/$name" && printf 'removed %s\n' "$BIN_DIR/$name"
        fi
    done
    if [ -e "$LIB_DIR/nav.sh" ]; then
        rm -f "$LIB_DIR/nav.sh" && printf 'removed %s\n' "$LIB_DIR/nav.sh"
    fi
    rmdir "$LIB_DIR" 2>/dev/null
    [ -n "$RCFILE" ] && _rc_remove "$RCFILE"
    exit 0
fi

command -v install >/dev/null 2>&1 || {
    printf 'install: need install (coreutils or busybox)\n' >&2
    exit 1
}

mkdir -p "$BIN_DIR" "$LIB_DIR" || exit 1

for f in "$ROOT"/bin/*; do
    install -m 755 "$f" "$BIN_DIR/${f##*/}" || exit 1
done
install -m 644 "$ROOT/lib/nav.sh" "$LIB_DIR/nav.sh" || exit 1

printf 'installed:\n'
for f in "$ROOT"/bin/*; do
    printf '  %s\n' "$BIN_DIR/${f##*/}"
done
printf '  %s\n' "$LIB_DIR/nav.sh"

if [ -n "$RCFILE" ]; then
    _rc_add "$RCFILE"
else
    printf '\nPATH and source setup not touched. If %s is already in PATH,\n' "$BIN_DIR"
    printf 'just add this line to your shell rc:\n'
    printf '  [ -f "%s" ] && . "%s"\n' "$LIB_DIR/nav.sh" "$LIB_DIR/nav.sh"
    printf '\nOtherwise re-run with -f <rcfile> to append the full block:\n'
    printf '  ./install.sh -f ~/.profile\n'
fi
