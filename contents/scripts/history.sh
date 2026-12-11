#!/usr/bin/env bash
# Activity history for the Microsoft Defender plasmoid.
#
# Defender keeps no local event log: detections never reach journald and its
# own logs are root-only. The widget therefore records what it observes into a
# small JSONL file and prunes it itself.
#
#   history.sh list                   print stored events, newest first
#   history.sh keys                   print only the dedupe keys, one per line
#   history.sh append <days>          read events (JSONL) on stdin, merge them
#   history.sh export json|csv <file> write the history to a file
#   history.sh clear                  delete the history
#
# An event is one JSON object per line:
#   {"key":"threat:<id>","ts":<epoch ms>,"kind":"threat","title":"...","detail":"...","status":"..."}

set -uo pipefail

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/ms-defender-widget"
HISTORY="$STATE_DIR/activity.jsonl"
MAX_EVENTS=5000

mkdir -p "$STATE_DIR"

require_jq() {
    if ! command -v jq >/dev/null 2>&1; then
        echo "history.sh needs jq: refusing to touch $HISTORY" >&2
        exit 3
    fi
}

case "${1:-list}" in
list)
    [ -f "$HISTORY" ] || exit 0
    cat "$HISTORY"
    ;;

keys)
    [ -f "$HISTORY" ] || exit 0
    require_jq
    jq -r '.key' "$HISTORY" 2>/dev/null
    ;;

append)
    days="${2:-90}"
    case "$days" in
    ''|*[!0-9]*) days=90 ;;
    esac
    require_jq

    incoming=$(mktemp)
    merged=""
    trap 'rm -f "$incoming" ${merged:+"$merged"}' EXIT
    cat > "$incoming"
    [ -s "$incoming" ] || exit 0

    merged=$(mktemp)
    cutoff=$(( ($(date +%s) - days * 86400) * 1000 ))

    # Newest wins per key, then drop anything past the retention window and cap
    # the file so a long-running desktop cannot grow it without bound.
    { [ -f "$HISTORY" ] && cat "$HISTORY"; cat "$incoming"; } \
        | jq -c --argjson cutoff "$cutoff" --argjson max "$MAX_EVENTS" '
            select(.key != null and .ts != null)
            | select(.ts >= $cutoff)
          ' 2>/dev/null \
        | jq -sc --argjson max "$MAX_EVENTS" 'group_by(.key) | map(max_by(.ts)) | sort_by(-.ts) | .[0:$max] | .[]' \
        > "$merged" || exit 4

    mv "$merged" "$HISTORY"
    ;;

export)
    format="${2:-json}"
    target="${3:-}"
    [ -n "$target" ] || { echo "usage: history.sh export json|csv <path>" >&2; exit 2; }
    [ -f "$HISTORY" ] || { : > "$target"; exit 0; }
    require_jq

    case "$format" in
    csv)
        {
            printf '"time","kind","title","detail","status"\n'
            jq -r '[(.ts/1000 | strftime("%Y-%m-%d %H:%M:%S")), .kind, .title, .detail, .status] | @csv' "$HISTORY"
        } > "$target"
        ;;
    *)
        jq -s '.' "$HISTORY" > "$target"
        ;;
    esac
    ;;

clear)
    rm -f "$HISTORY"
    ;;

*)
    echo "usage: history.sh list|keys|append <days>|export json|csv <path>|clear" >&2
    exit 2
    ;;
esac
