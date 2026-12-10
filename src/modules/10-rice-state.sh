#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if rice state was already loaded
[[ -n "${_HYPRSHELL_MOD_RICE_STATE_LOADED:-}" ]] && return 0
# Mark rice state as loaded
readonly _HYPRSHELL_MOD_RICE_STATE_LOADED=1

# =============================================================================
#  MAIN
# =============================================================================
module_rice_state() {
    true;
}
