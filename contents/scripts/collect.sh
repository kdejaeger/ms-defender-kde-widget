#!/usr/bin/env bash
# Gather Microsoft Defender state into one JSON document on stdout.
#
# Everything here runs as the desktop user. Only the calls that Defender
# guards behind root are left out; the widget fetches those separately with
# pkexec when the Exclusions page asks for them.
#
#   collect.sh          fast: what the 30 second poll needs
#   collect.sh --deep   also the per-section health details the Config page shows
#
# Each command is independent: a failure blanks that field and is reported in
# "errors" instead of taking the whole refresh down.

set -uo pipefail

deep=0
[ "${1:-}" = "--deep" ] && deep=1

errors=()

grab() { # grab <fallback-json> <command...>
    local fallback="$1"; shift
    local out
    if out=$("$@" 2>/dev/null) && [ -n "$out" ]; then
        printf '%s' "$out"
    else
        errors+=("$*")
        printf '%s' "$fallback"
    fi
}

health=$(grab '{}' mdatp health --output json)
scheduled=$(grab '{}' mdatp health --details scheduled_scan --output json)
threats=$(grab '{"threats":{"scans":[]}}' mdatp threat list --output json)
quarantine=$(grab '{"threats":[]}' mdatp threat quarantine list --output json)
scans=$(grab '[]' mdatp scan list --output json)
allowed=$(grab '{"list":[]}' mdatp threat allowed list --output json)

# The managed directory is world-readable even though the profile inside it is
# not, so the widget can report whether a central policy exists.
managed_present=false
[ -f /etc/opt/microsoft/mdatp/managed/mdatp_managed.json ] && managed_present=true
service_state=$(systemctl is-active mdatp.service 2>/dev/null || echo unknown)

deep_json='null'
if [ "$deep" -eq 1 ]; then
    # The Config page wants the individual isManaged flags, which only the
    # per-section details carry.
    parts=""
    for section in antivirus cloud definitions edr engine features \
                   network_protection scheduled_scan tamper_protection \
                   advanced_settings; do
        body=$(grab '{}' mdatp health --details "$section" --output json)
        parts+="\"$section\":$body,"
    done
    deep_json="{${parts%,}}"
fi

err_json="[]"
if [ ${#errors[@]} -gt 0 ]; then
    err_json=$(printf '%s\n' "${errors[@]}" | awk 'BEGIN{printf "["} {gsub(/"/,""); printf "%s\"%s\"", (NR>1?",":""), $0} END{printf "]"}')
fi

printf '{"ts":%s,"ok":%s,"errors":%s,"managedProfile":%s,"serviceState":"%s","home":"%s","health":%s,"scheduled":%s,"threats":%s,"quarantine":%s,"scans":%s,"allowed":%s,"deep":%s}\n' \
    "$(date +%s%3N)" \
    "$([ ${#errors[@]} -eq 0 ] && echo true || echo false)" \
    "$err_json" \
    "$managed_present" \
    "$service_state" \
    "$HOME" \
    "$health" \
    "$scheduled" \
    "$threats" \
    "$quarantine" \
    "$scans" \
    "$allowed" \
    "$deep_json"
