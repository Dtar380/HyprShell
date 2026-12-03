#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if aur helper was already loaded
[[ -n "${_HYPRSHELL_MOD_AUR_HELPER_LOADED:-}" ]] && return 0
# Mark aur helper as loaded
readonly _HYPRSHELL_MOD_AUR_HELPER_LOADED=1

# =============================================================================
#  MAIN
# =============================================================================
module_aur_helper() {
    if command -v paru &>/dev/null; then
        log_ok "Paru is already installed"
        return 0
    fi

    log_info "Installing paru AUR helper..."
    local paru_build_dir="/tmp/paru-build-$$"
    git clone https://aur.archlinux.org/paru.git "$paru_build_dir"
    pushd "$paru_build_dir" > /dev/null
    makepkg -si --noconfirm
    popd > /dev/null
    rm -rf "$paru_build_dir"
    log_ok "paru installed."
}
