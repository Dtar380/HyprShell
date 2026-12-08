#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if zsh was already loaded
[[ -n "${_HYPRSHELL_MOD_ZSH_LOADED:-}" ]] && return 0
# Mark zsh as loaded
readonly _HYPRSHELL_MOD_ZSH_LOADED=1

# =============================================================================
#  MAIN
# =============================================================================
module_zsh() {
    if ! command -v zsh &>/dev/null; then
        log_info "Installing ZSH..."
        sudo pacman -S --needed --noconfirm zsh
    fi
    log_ok "ZSH installed."

    log_info "Configuring ZSH to use ~/.config/zsh via /etc/zsh/zshenv..."
    sudo mkdir -p /etc/zsh
    if ! grep -q "ZDOTDIR" /etc/zsh/zshenv 2>/dev/null; then
        echo 'export ZDOTDIR="$HOME/.config/zsh"' | sudo tee -a /etc/zsh/zshenv >/dev/null
        log_ok "Added ZDOTDIR redirection to /etc/zsh/zshenv."
    else
        log_ok "ZDOTDIR is already configured in /etc/zsh/zshenv."
    fi

    mkdir -p "$HOME/.config/zsh"

    local current_shell zsh_path
    current_shell=$(getent passwd "$USER" | cut -d: -f7)
    zsh_path=$(which zsh)
    if [ "$current_shell" != "$zsh_path" ]; then
        sudo chsh -s "$zsh_path" "$USER"
    fi
    log_ok "ZSH set as default shell."
}
