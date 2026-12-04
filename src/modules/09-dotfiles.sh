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
#  HELPERS
# =============================================================================
_sync_dir() {
    local label="$1"
    local src_dir="$2"
    local dest_dir="$3"
    shift 3

    if [[ ! -d "$src_dir" ]]; then
        log_warn "'$src_dir' not found, skipping $label sync."
        return 0
    fi

    mkdir -p "$dest_dir"
    log_info "Syncing $label: $src_dir → $dest_dir"
    rsync -av \
        --backup \
        --backup-dir="$BACKUP_DIR/$label" \
        "$@" \
        "$src_dir/" "$dest_dir/"
    log_ok "$label sync complete."
}

# =============================================================================
#  MAIN
# =============================================================================
module_dotfiles() {
    local dotfiles_src="${DOTFILES_DIR:-$SCRIPT_DIR/src/dotfiles}"
    local bin_src="${BIN_DIR:-$SCRIPT_DIR/src/bin}"

    log_info "Creating the dotfile directories and a Backup."
    mkdir -p "$HOME/.config" "$HOME/.local/bin" "$HOME/.local/share" "$BACKUP_DIR"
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
            _sync_dir "config/$app" "$app_dir" "$HOME/.config/$app" "${extra[@]}"
        done
        log_ok "Directories succesfully copied."
    else
        log_warn "'$dotfiles_src' directory not found, skipping config sync."
    fi

    log_info "Copying scripts to bin."
    _sync_dir "bin" "$bin_src" "$HOME/.local/bin"
    log_ok "Scripts succesfully copied"

    log_info "Making scripts executable..."
    if [[ -d "$HOME/.local/bin" ]]; then
        find "$HOME/.local/bin" -maxdepth 1 -type f \
            \( -name "rice-*" -o -name "*.zsh" -o -name "*.sh" -o -name "*.py" \) \
            -exec chmod +x {} +
    fi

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
