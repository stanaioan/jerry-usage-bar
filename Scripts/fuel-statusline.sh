#!/bin/sh
# Fuel "postman": Claude Code runs this as its statusLine command and sends
# session JSON on stdin. When the JSON has rate_limits, it is saved unchanged
# for the Fuel app to read. Uses no network and no credentials.
#
# It must never break the status line: it always prints one line and exits 0.

PATH=/usr/bin:/bin
dir="${HOME}/Library/Application Support/Fuel"
tmp=

# Never leave a temp file behind, even if Claude Code stops us midway.
trap '[ -z "$tmp" ] || rm -f "$tmp"' EXIT
trap 'exit 0' HUP INT TERM

save_usage() {
    [ -n "$HOME" ] || return 1
    umask 077 # new files and folders are private to this user
    mkdir -p "$dir" || return 1

    # Same folder as usage.json, so the final mv is an atomic rename.
    # A file (not a variable) keeps the JSON byte for byte.
    tmp=$(mktemp "$dir/.usage.json.XXXXXX") || return 1
    cat >"$tmp" || return 1

    # No rate_limits yet: keep the usage.json we already have.
    grep -q '"rate_limits"[[:space:]]*:[[:space:]]*{' "$tmp" || return 0

    chmod 600 "$tmp" && mv -f "$tmp" "$dir/usage.json"
}

save_usage 2>/dev/null
cat >/dev/null 2>&1 # if saving failed early, still read the rest of stdin

printf '%s\n' '⛽ Fuel'
exit 0
