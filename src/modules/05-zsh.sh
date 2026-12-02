#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if globals was already loaded
[[ -n "${_HYPRSHELL_ZSH_LOADED:-}" ]] && return 0
# Mark globals as loaded
readonly _HYPRSHELL_ZSH_LOADED=1

# =============================================================================
#  MAIN
# =============================================================================
module_zsh() {
    if ! command -v zsh &>/dev/null; then
        log_info "Installing ZSH..."
        sudo pacman -S --needed --noconfirm zsh
    fi
    log_ok "ZSH installed."

    local current_shell=$(getent passwd "$USER" | cut -d: -f7)
    local zsh_path=$(which zsh)
    if [ "$current_shell" != "$zsh_path" ]; then
        sudo chsh -s "$zsh_path" "$USER"
    fi
    log_ok "ZSH set as default shell."
}
