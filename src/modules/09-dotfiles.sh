#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if dotfiles was already loaded
[[ -n "${_HYPRSHELL_MOD_DOTFILES_LOADED:-}" ]] && return 0
# Mark dotfiles as loaded
readonly _HYPRSHELL_MOD_DOTFILES_LOADED=1

# =============================================================================
#  MAIN
# =============================================================================
module_dotfiles() {
    local dotfiles_src="${DOTFILES_DIR:-$SCRIPT_DIR/src/dotfiles}"

    log_info "Creating the dotfile directories and a Backup."
    mkdir -p "$HOME/.config" "$BACKUP_DIR"
    log_ok "Directories created."

    if [[ -d "$dotfiles_src" ]]; then
        log_info "Copying dotfiles to their directories."
        local -a app_dirs=()
        shopt -s nullglob
        app_dirs=("$dotfiles_src"/*/)
        shopt -u nullglob

        local app_dir app
        for app_dir in "${app_dirs[@]}"; do
            app="$(basename "${app_dir%/}")"
            local -a extra=()
            if [[ "$app" == "quickshell" ]]; then
                extra+=(--delete)
            fi
            sync_dir "config/$app" "$app_dir" "$HOME/.config/$app" "${extra[@]}"
        done
        log_ok "Directories succesfully copied."
    else
        log_warn "'$dotfiles_src' directory not found, skipping config sync."
    fi

    log_info "Making dotfile scripts executable..."
    if [[ -d "$HOME/.config" ]]; then
        find "$HOME/.config" -type f \
            \( -name "*.sh" -o -name "*.zsh" -o -name "*.py" \) \
            -exec chmod +x {} +
    fi
    log_ok "Scripts permissions updated."

    if find "$BACKUP_DIR" -mindepth 1 -print -quit 2>/dev/null | grep -q .; then
        log_info "Backups of overwritten files saved to: $BACKUP_DIR"
    fi

    log_ok "Dotfiles installation complete."
}
