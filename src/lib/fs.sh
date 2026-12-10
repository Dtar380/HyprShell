#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if file system was already loaded
[[ -n "${_HYPRSHELL_FILE_SYSTEM_LOADED:-}" ]] && return 0
# Maif file system as loaded
readonly _HYPRSHELL_FILE_SYSTEM_LOADED=1

# =============================================================================
#  SYNC DIRECTORY
# =============================================================================
sync_dir() {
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
