#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if finalize was already loaded
[[ -n "${_HYPRSHELL_MOD_FINALIZE_LOADED:-}" ]] && return 0
# Mark finalize as loaded
readonly _HYPRSHELL_MOD_FINALIZE_LOADED=1

# =============================================================================
#  MAIN
# =============================================================================
module_finalize() {
    if command -v xdg-user-dirs-update >/dev/null 2>&1; then
        log_info "Creating user directories..."
        xdg-user-dirs-update
        log_ok "User directories created."
    else
        log_warn "User directories couldn't be created"
    fi

    log_info "Cleaning up installer temp files"
    rm -rf /tmp/paru-build-*
    paru -Sc --noconfirm 2>/dev/null
    sudo pacman -Sc --noconfirm 2>/dev/null
    log_ok "Cleanup complete (user cache left intact)"

    log_ok "Finalization complete."
}
