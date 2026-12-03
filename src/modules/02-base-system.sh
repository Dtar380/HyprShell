#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if base system was already loaded
[[ -n "${_HYPRSHELL_MOD_BASE_SYSTEM_LOADED:-}" ]] && return 0
# Mark base system as loaded
readonly _HYPRSHELL_MOD_BASE_SYSTEM_LOADED=1

# =============================================================================
#  HELPERS
# =============================================================================
_enable_multilib() {
    if grep -Eq '^[[:space:]]*\[multilib\][[:space:]]*$' /etc/pacman.conf; then
        log_ok "multilib already enabled."
        return 0
    fi

    if grep -Eq '^[[:space:]]*#[[:space:]]*\[multilib\][[:space:]]*$' /etc/pacman.conf; then
        sudo sed -i -E '
            /^[[:space:]]*#[[:space:]]*\[multilib\][[:space:]]*$/, /^[[:space:]]*$/ {
                s/^[[:space:]]*#[[:space:]]*(\[multilib\])/\1/
                s/^[[:space:]]*#[[:space:]]*(Include[[:space:]]*=[[:space:]]*\/etc\/pacman\.d\/mirrorlist)/\1/
            }
        ' /etc/pacman.conf
        log_ok "Enabled [multilib] in /etc/pacman.conf."
    else
        printf '\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n' | sudo tee -a /etc/pacman.conf >/dev/null
        log_ok "Appended [multilib] to /etc/pacman.conf."
    fi
}

_detect_header_pkgs() {
    local pkg base
    local -a found=()
    local -a kernels=(linux linux-lts linux-zen linux-hardened linux-rt linux-rt-lts)

    for pkg in "${kernels[@]}"; do
        if pacman -Qq "$pkg" &>/dev/null; then
            found+=("${pkg}-headers")
        fi
    done

    if [[ "${#found[@]}" -eq 0 && -r "/usr/lib/modules/$(uname -r)/pkgbase" ]]; then
        base="$(< "/usr/lib/modules/$(uname -r)/pkgbase")"
        [[ -n "$base" ]] && found+=("${base}-headers")
    fi

    if [[ "${#found[@]}" -gt 0 ]]; then
        printf '%s\n' "${found[@]}"
    fi
}

# =============================================================================
#  MAIN
# =============================================================================
module_base_system() {
    _enable_multilib

    log_info "Updating system..."
    sudo pacman -Syu --noconfirm
    log_ok "System updated."

    log_info "Installing base dependencies..."
    local -a base_packages=(base-devel pciutils usbutils lshw git curl wget unzip vim rsync lua python jq)
    local -a header_pkgs=()
    mapfile -t header_pkgs < <(_detect_header_pkgs)

    if (( ${#header_pkgs[@]} )); then
        log_info "Kernel headers: ${header_pkgs[*]}"
        base_packages+=("${header_pkgs[@]}")
    else
        log_warn "No installed kernel package found; skipping headers (DKMS drivers won't build)."
    fi

    sudo pacman -S --needed --noconfirm "${base_packages[@]}"
    log_ok "Base dependencies installed."
}
