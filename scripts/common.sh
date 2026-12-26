#!/usr/bin/env bash
# Shared helpers for the device scripts. Source it, do not run it.
set -Eeuo pipefail

PKG="dev.johan.tvlauncher"
HOME_ACTIVITY="$PKG/.MainActivity"
STOCK_PKG="com.google.android.tvlauncher"
STOCK_ACTIVITY="$STOCK_PKG/.MainActivity"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# The TV's address: TV_ADDR, or `tv.addr=<tv-ip>:5555` in local.properties (git-ignored).
TV_ADDR="${TV_ADDR:-}"
if [[ -z "$TV_ADDR" ]] && [[ -f "$ROOT_DIR/local.properties" ]]; then
    TV_ADDR="$(sed -n 's/^[[:space:]]*tv\.addr[[:space:]]*=//p' "$ROOT_DIR/local.properties" | tail -1 | tr -d '[:space:]')"
fi

if [[ -z "${JAVA_HOME:-}" ]] && [[ -x /usr/libexec/java_home ]]; then
    JAVA_HOME="$(/usr/libexec/java_home -v 21 2>/dev/null || true)"
    export JAVA_HOME
fi

log() { printf '\033[1;33m==>\033[0m %s\n' "$*"; }

tv() { adb -s "$TV_ADDR" "$@"; }

ensure_connected() {
    [[ -n "$TV_ADDR" ]] || {
        echo "TV address unknown: export TV_ADDR=<tv-ip>:5555, or add tv.addr=<tv-ip>:5555 to local.properties" >&2
        exit 1
    }
    if ! adb devices | grep -q "^$TV_ADDR[[:space:]]*device"; then
        log "Connecting to $TV_ADDR"
        adb connect "$TV_ADDR" >/dev/null
        sleep 1
    fi
    adb devices | grep -q "^$TV_ADDR[[:space:]]*device" || {
        echo "TV $TV_ADDR is not reachable over ADB (accept the prompt on the TV?)" >&2
        exit 1
    }
}

current_home() {
    tv shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME | tail -1
}

# Makes $1 (package/.Activity) the HOME app, both as preferred activity and role holder.
set_home() {
    local activity="$1"
    tv shell cmd package set-home-activity "$activity" >/dev/null
    tv shell cmd role add-role-holder android.app.role.HOME "${activity%%/*}" >/dev/null 2>&1 || true
}
