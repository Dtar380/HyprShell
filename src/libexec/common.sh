#!/usr/bin/env bash
# shellcheck disable=SC2034  # variables are consumed by the scripts that source this file

# =============================================================================
#  Shared helpers for the hyprshell-* scripts. Source it, do not execute it.
# =============================================================================

[[ -n "${_HYPRSHELL_COMMON_LOADED:-}" ]] && return 0
_HYPRSHELL_COMMON_LOADED=1

# =============================================================================
#  PATHS
# =============================================================================
HYPRSHELL_PATH="${HYPRSHELL_PATH:-${XDG_DATA_HOME:-$HOME/.local/share}/hyprshell}"
export HYPRSHELL_PATH

THEMES_DIR="$HYPRSHELL_PATH/library/themes"
CURSORS_DIR="$HYPRSHELL_PATH/library/cursors"
TEMPLATES_DIR="$HYPRSHELL_PATH/templates"
STATE_DIR="$HYPRSHELL_PATH/state"
ACTIVE_JSON="$STATE_DIR/active.json"

# =============================================================================
#  LOGGING (stderr, so stdout stays clean for --json output)
# =============================================================================
log_info() { printf '\033[34m[INFO]\033[0m %s\n' "$*" >&2; }
log_ok()   { printf '\033[32m[OK]\033[0m %s\n' "$*" >&2; }
log_warn() { printf '\033[33m[WARN]\033[0m %s\n' "$*" >&2; }
die()      { printf '\033[31m[ERROR]\033[0m %s\n' "$*" >&2; exit 1; }

# =============================================================================
#  STATE HELPERS
# =============================================================================
link_atomic() {
    local target="$1" link="$2"
    local tmp="${link}.tmp.$$"
    ln -sfn "$target" "$tmp"
    mv -T "$tmp" "$link"
}

active_get() {
    [[ -s "$ACTIVE_JSON" ]] || return 0
    jq -er --arg k "$1" '.[$k] // empty' "$ACTIVE_JSON" 2>/dev/null || true
}

active_update() {
    local filter="$1"
    shift
    local base='{}'
    local tmp="$ACTIVE_JSON.tmp.$$"

    if [[ -s "$ACTIVE_JSON" ]] && jq -e . "$ACTIVE_JSON" >/dev/null 2>&1; then
        base="$(cat "$ACTIVE_JSON")"
    elif [[ -e "$ACTIVE_JSON" ]]; then
        log_warn "active.json was invalid; recreating it."
    fi

    jq "$@" "(.schema_version //= 1) | $filter" <<<"$base" > "$tmp"
    mv -f "$tmp" "$ACTIVE_JSON"
}

lock_state() {
    [[ -n "${HYPRSHELL_LOCK_HELD:-}" ]] && return 0
    mkdir -p "$STATE_DIR"
    exec 9>"$STATE_DIR/.lock"
    flock -w 10 9 || die "Timed out waiting for another HyprShell change to finish."
    export HYPRSHELL_LOCK_HELD=1
}
