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
#  HELPERS
# =============================================================================
_rice_state_dirs() {
    log_info "Creating the rice directories."
    mkdir -p \
        "$HOME/.local/bin" \
        "$HYPRSHELL_DATA_DIR/registry" \
        "$HYPRSHELL_DATA_DIR/templates" \
        "$HYPRSHELL_DATA_DIR/library/themes" \
        "$HYPRSHELL_DATA_DIR/library/cursors" \
        "$HYPRSHELL_DATA_DIR/library/wallpapers" \
        "$HYPRSHELL_DATA_DIR/libexec" \
        "$HYPRSHELL_DATA_DIR/state"
    log_ok "Directories created."
}

_rice_state_bin() {
    log_info "Installing the HyprShell CLI."
    sync_dir --no-backup "bin" "$BIN_DIR" "$HOME/.local/bin" --chmod=F755
    log_ok "CLI installed."
}

_rice_state_libexec() {
    log_info "Installing CLI helpers."
    sync_dir --no-backup "libexec" "$LIBEXEC_DIR" \
        "$HYPRSHELL_DATA_DIR/libexec" --chmod=F644 --delete
    log_ok "CLI helpers installed."
}

_rice_state_templates() {
    log_info "Installing templates."
    sync_dir --no-backup "templates" "$TEMPLATES_DIR" \
        "$HYPRSHELL_DATA_DIR/templates" --delete
    log_ok "Templates installed."
}

_rice_state_defaults() {
    local kind
    log_info "Seeding the default library."
    for kind in themes cursors wallpapers; do
        sync_dir --no-backup "defaults/$kind" "$DEFAULTS_DIR/$kind" \
            "$HYPRSHELL_DATA_DIR/library/$kind" --ignore-existing
    done
    log_ok "Library seeded."
}

_rice_state_theme() {
    local active="$HYPRSHELL_DATA_DIR/state/active.json"
    local theme="$DEFAULT_THEME"

    if [[ -f "$active" ]]; then
        theme="$(jq -er '.theme' "$active")" || theme="$DEFAULT_THEME"
    fi

    log_info "Applying theme '$theme'."
    "$HOME/.local/bin/hyprshell" theme apply "$theme"
    log_ok "Theme '$theme' applied."
}

_rice_state_verify() {
    local state="$HYPRSHELL_DATA_DIR/state"

    if [[ ! -L "$state/current_theme" ]]; then
        log_error "Missing symlink: $state/current_theme"
        return 1
    fi
    if ! jq empty "$state/active.json"; then
        log_error "Invalid JSON: $state/active.json"
        return 1
    fi
}

# =============================================================================
#  MAIN
# =============================================================================
module_rice_state() {
    _rice_state_dirs
    _rice_state_bin
    _rice_state_libexec
    _rice_state_templates
    _rice_state_defaults
    _rice_state_theme
    _rice_state_verify

    log_ok "Rice state ready."
}
