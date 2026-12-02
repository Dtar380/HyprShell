#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if globals was already loaded
[[ -n "${_HYPRSHELL_MOD_GPU_DRIVERS_LOADED:-}" ]] && return 0
# Mark globals as loaded
readonly _HYPRSHELL_MOD_GPU_DRIVERS_LOADED=1

# =============================================================================
#  MAIN
# =============================================================================
module_gpu_drivers() {

}
