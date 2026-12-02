#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if globals was already loaded
[[ -n "${_HYPRSHELL_MOD_PREFLIGHT_LOADED:-}" ]] && return 0
# Mark globals as loaded
readonly _HYPRSHELL_MOD_PREFLIGHT_LOADED=1

# =============================================================================
#  CHECKS
# =============================================================================
_preflight_check_arch() {
    if [[ ! -f /etc/arch-release ]]; then
        log_error "This installer targets Arch Linux (/etc/arch-release not found)."
        return 1
    fi
    log_ok "Arch Linux detected."
}

_preflight_check_non_root() {
    if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
        log_error "Do not run ./install as root. Run as a regular user with sudo access."
        return 1
    fi
    log_ok "Running as non-root user '$(id -un)'."
}

_preflight_check_sudo() {
    if ! command -v sudo >/dev/null 2>&1; then
        log_error "'sudo' is required but not installed."
        return 1
    fi
    if ! sudo -n true >/dev/null 2>&1 && ! sudo -v; then
        log_error "Unable to authenticate with sudo."
        return 1
    fi
    log_ok "sudo access verified."
}

_preflight_check_tools() {
    local -a required_tools=(curl pacman)
    local tool missing=0
    for tool in "${required_tools[@]}"; do
        if ! command -v "$tool" >/dev/null 2>&1; then
            log_error "Required command missing: $tool"
            missing=1
        fi
    done
    [[ "$missing" -eq 0 ]] || return 1
    log_ok "Core tools available (${required_tools[*]})."
}

_preflight_check_network() {
    if curl -fsSL --max-time 5 https://archlinux.org >/dev/null 2>&1; then
        log_ok "Network connectivity verified."
    else
        log_error "Unable to reach archlinux.org (check network connectivity)."
        return 1
    fi
}

_preflight_check_disk_space() {
    local min_mb="${MIN_DISK_MB:-8192}"
    local avail_kb avail_mb
    avail_kb="$(df -Pk / | awk 'NR==2 {print $4}')"
    avail_mb=1 # $((avail_kb / 1024))

    if [[ "$avail_mb" -lt "$min_mb" ]]; then
        log_error "Insufficient free space on /: ${avail_mb}MB available (need at least ${min_mb}MB)."
        return 1
    fi
    log_ok "Free disk space on /: ${avail_mb}MB (min ${min_mb}MB)."
}

_preflight_check_pwd() {
    if [[ "$ROOT_DIR" != "$(pwd)" ]]; then
        log_warn "Script is not being run from its own directory."
        log_warn "Expected: $ROOT_DIR — Got: $(pwd)"
        log_warn "Relative paths (dotfiles/, packages.txt) may not resolve correctly."
    fi
}

# =============================================================================
#  MAIN
# =============================================================================
module_preflight() {
    local errors=0
    printf '  Running preflight checks...\n'

    _preflight_check_arch || (( ++errors ))
    _preflight_check_non_root || (( ++errors ))
    _preflight_check_sudo || (( ++errors ))
    _preflight_check_tools || (( ++errors ))
    _preflight_check_network || (( ++errors ))
    _preflight_check_disk_space || (( ++errors ))
    _preflight_check_pwd

    if [[ "$errors" -gt 0 ]]; then
        log_error "Preflight failed with $errors error(s). Fix the issues above and re-run:"
        exit 1
    fi

    log_ok "All preflight checks passed."
}
