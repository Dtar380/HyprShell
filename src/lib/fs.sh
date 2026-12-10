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
    local use_backup=1
    if [[ "${1:-}" == "--no-backup" ]]; then
        use_backup=0
        shift
    fi

    local label="$1"
    local src_dir="$2"
    local dest_dir="$3"
    shift 3

    if [[ -z "$src_dir" || ! -d "$src_dir" ]]; then
        log_warn "'${src_dir:-<empty>}' not found, skipping $label sync."
        return 0
    fi

    mkdir -p "$dest_dir"
    log_info "Syncing $label: $src_dir → $dest_dir"

    local -a rsync_opts=(-av)
    if (( use_backup )); then
        rsync_opts+=(--backup --backup-dir="$BACKUP_DIR/$label")
    fi

    rsync "${rsync_opts[@]}" "$@" "$src_dir/" "$dest_dir/"

    log_ok "$label sync complete."
}
