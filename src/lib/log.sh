#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if globals was already loaded
[[ -n "${_HYPRSHELL_LOG_LOADED:-}" ]] && return 0
# Mark globals as loaded
readonly _HYPRSHELL_LOG_LOADED=1

# =============================================================================
#  LOG INIT
# =============================================================================
_LOG_INITIALIZED=0

log_init() {
    if [[ "$_LOG_INITIALIZED" -eq 1 ]]; then
        return 0
    fi
    mkdir -p "$(dirname "$LOG_FILE")"
    : > "$LOG_FILE"
    exec > >(tee -a "$LOG_FILE") 2>&1
    _LOG_INITIALIZED=1
}

# =============================================================================
#  LOGGER
# =============================================================================
_log() {
    local level="$1"; shift
    local symbol color reset
    reset=$'\033[0m'

    case "$level" in
        INFO)  symbol="[→]"; color=$'\033[34m' ;;
        OK)    symbol="[✓]"; color=$'\033[32m' ;;
        WARN)  symbol="[!]"; color=$'\033[33m' ;;
        ERROR) symbol="[x]"; color=$'\033[31m' ;;
        STEP)  symbol="[▶]"; color=$'\033[36m' ;;
        *)     symbol="[*]"; color="" ;;
    esac

    if [[ -z "${NO_COLOR:-}" && -w /dev/tty ]]; then
        printf '%s%s %s%s\n' "$color" "$symbol" "$*" "$reset"
    else
        printf '%s %s\n' "$symbol" "$*"
    fi
}

log_info()  { _log INFO  "$@"; }
log_ok()    { _log OK    "$@"; }
log_warn()  { _log WARN  "$@"; }
log_error() { _log ERROR "$@"; }
log_step()  { printf '\n'; _log STEP "=== $* ==="; }
