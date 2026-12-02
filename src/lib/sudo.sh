#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if globals was already loaded
[[ -n "${_HYPRSHELL_SUDO_LOADED:-}" ]] && return 0
# Mark globals as loaded
readonly _HYPRSHELL_SUDO_LOADED=1

# =============================================================================
#  SUDO KEEPALIVE
# =============================================================================
_SUDO_KEEPALIVE_PID=""

# Start process
sudo_keepalive_start() {
    mkdir -p "$(dirname "$SUDO_KEEPALIVE_PID_FILE")"

    if ! sudo -v; then
        log_error "Failed to obtain sudo credentials."
        return 1
    fi

    if [[ -f "$SUDO_KEEPALIVE_PID_FILE" ]]; then
        local old_pid
        old_pid="$(cat "$SUDO_KEEPALIVE_PID_FILE" 2>/dev/null || true)"
        if [[ -n "$old_pid" ]] && kill -0 "$old_pid" 2>/dev/null; then
            kill "$old_pid" 2>/dev/null || true
        fi
    fi

    local target_user
    target_user="$(id -un)"
    if [[ -n "$target_user" && ! -f "$SUDOERS_DROP" ]]; then
        log_info "Granting temporary password-less sudo for installer..."
        local tmp_sudoers
        tmp_sudoers="$(mktemp)"
        printf '%s ALL=(ALL) NOPASSWD: ALL\n' "$target_user" > "$tmp_sudoers"

        if sudo visudo -cf "$tmp_sudoers" >/dev/null 2>&1; then
            sudo install -o root -g root -m 440 "$tmp_sudoers" "$SUDOERS_DROP"
            log_ok "Temporary NOPASSWD granted for $target_user."
        else
            log_warn "visudo validation failed; falling back to standard sudo keepalive."
        fi
        rm -f "$tmp_sudoers"
    fi

    (
        while kill -0 "$$" 2>/dev/null; do
            sleep 50
            sudo -n true </dev/null 2>/dev/null || true
        done
    ) &
    _SUDO_KEEPALIVE_PID=$!
    disown "$_SUDO_KEEPALIVE_PID" 2>/dev/null || true
    printf '%s\n' "$_SUDO_KEEPALIVE_PID" > "$SUDO_KEEPALIVE_PID_FILE"
    log_info "Sudo keepalive active (PID: $_SUDO_KEEPALIVE_PID)."
}

# Stop process
sudo_keepalive_stop() {
    if [[ -n "$_SUDO_KEEPALIVE_PID" ]] && kill -0 "$_SUDO_KEEPALIVE_PID" 2>/dev/null; then
        kill "$_SUDO_KEEPALIVE_PID" 2>/dev/null || true
    fi
    if [[ -f "$SUDO_KEEPALIVE_PID_FILE" ]]; then
        local pid_from_file
        pid_from_file="$(cat "$SUDO_KEEPALIVE_PID_FILE" 2>/dev/null || true)"
        if [[ -n "$pid_from_file" ]] && kill -0 "$pid_from_file" 2>/dev/null; then
            kill "$pid_from_file" 2>/dev/null || true
        fi
        rm -f "$SUDO_KEEPALIVE_PID_FILE"
    fi
    if [[ -f "$SUDOERS_DROP" ]]; then
        sudo rm -f "$SUDOERS_DROP" 2>/dev/null || true
        log_ok "Removed temporary sudoers rule."
    fi
}
