#!/bin/sh
# JerryUsageBar "postman": Claude Code runs this as its statusLine command and sends
# session JSON on stdin. When the JSON has rate_limits, it is saved unchanged
# for the JerryUsageBar app to read. Uses no network and no credentials.
#
# If there was another status line before JerryUsageBar, the app saved its command. That
# command then gets the same JSON, and its output is shown instead of "⛽ Jerry".
#
# Raise this number with every change, so the app updates older copies:
# jerryusagebar-statusline-version: 3

dir="${HOME}/Library/Application Support/JerryUsageBar"
newline='
'

# Keep all of stdin. The extra x protects line breaks at the end.
input=$(/bin/cat; printf x)
input=${input%x}

# In a subshell ( ), so nothing in here affects the other status line below.
save_usage() (
    [ -n "$HOME" ] || exit 1

    # No rate_limits yet: keep the usage.json we already have.
    printf '%s' "$input" | /usr/bin/grep -q '"rate_limits"[[:space:]]*:[[:space:]]*{' || exit 0

    umask 077 # new files and folders are private to this user
    tmp=
    trap '[ -z "$tmp" ] || /bin/rm -f "$tmp"' EXIT
    trap 'exit 1' HUP INT TERM
    /bin/mkdir -p "$dir" || exit 1

    # Same folder as usage.json, so the final mv is an atomic rename.
    tmp=$(/usr/bin/mktemp "$dir/.usage.json.XXXXXX") || exit 1
    printf '%s' "$input" >"$tmp" && /bin/chmod 600 "$tmp" && /bin/mv -f "$tmp" "$dir/usage.json"
)
save_usage 2>/dev/null

# JERRY_STATUSLINE prevents a loop, in case that command runs this script again.
original=$(/bin/cat "$dir/original-statusline-command" 2>/dev/null)
if [ -n "$original" ] && [ -z "${JERRY_STATUSLINE:-}" ]; then
    export JERRY_STATUSLINE=1
    input=${input%"$newline"}
    # exec: the command takes this script's place, so Claude Code can stop it as before.
    exec /bin/sh -c "$original" <<EOT
$input
EOT
fi

printf '%s\n' '⛽ Jerry'
exit 0
