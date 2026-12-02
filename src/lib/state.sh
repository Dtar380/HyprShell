#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if globals was already loaded
[[ -n "${_HYPRSHELL_STATE_LOADED:-}" ]] && return 0
# Mark globals as loaded
readonly _HYPRSHELL_STATE_LOADED=1

# =============================================================================
#  STATE INIT
# =============================================================================
state_init() {
    mkdir -p "$(dirname "$STATE_FILE")"
    if [[ "$MODE" == "run" ]]; then
        : > "$STATE_FILE"
    elif [[ "$MODE" == "resume" && ! -f "$STATE_FILE" ]]; then
        log_warn "No state file found at $STATE_FILE. Starting fresh."
        MODE="run"
        : > "$STATE_FILE"
    fi
}

# =============================================================================
#  STEPS CHECKPOINT SYSTEM
# =============================================================================
step_is_done() {
    local step_id="$1"
    [[ -f "$STATE_FILE" ]] && grep -qxF -- "$step_id" "$STATE_FILE"
}

step_mark_done() {
    local step_id="$1"
    if ! step_is_done "$step_id"; then
        printf '%s\n' "$step_id" >> "$STATE_FILE"
    fi
    log_ok "Completed: $step_id"
}

run_step() {
    local step_id="$1"; shift

    if [[ "$SKIP_DONE" -eq 1 ]] && step_is_done "$step_id"; then
        log_info "Skipping '$step_id' (already completed)."
        SKIPPED_MODULES+=("$step_id")
        return 0
    fi

    log_step "$step_id"
    "$@"
    step_mark_done "$step_id"
}
