#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if globals was already loaded
[[ -n "${_HYPRSHELL_MOD_BASE_SYSTEM_LOADED:-}" ]] && return 0
# Mark globals as loaded
readonly _HYPRSHELL_MOD_BASE_SYSTEM_LOADED=1

# =============================================================================
#  HEADER DETECTOR
# =============================================================================
_detect_header_pkgs() {
    local pkg base
    local -a found=()
    for pkg in linux linux-lts linux-zen linux-hardened linux-rt linux-rt-lts; do
        if pacman -Qq "$pkg" &>/dev/null; then found+=("${pkg}-headers"); fi
    done

    if (( ${#found[@]} == 0 )) && [[ -r "/usr/lib/modules/$(uname -r)/pkgbase" ]]; then
        base="$(< "/usr/lib/modules/$(uname -r)/pkgbase")"
        found+=("${base}-headers")
    fi
    if (( ${#found[@]} )); then printf '%s\n' "${found[@]}"; fi
}

# =============================================================================
#  MAIN
# =============================================================================
module_base_system() {
    log_info "Updating system..."
    sudo pacman -Syu --noconfirm
    log_ok "System updated."

    if ! grep -q "^\[multilib\]" /etc/pacman.conf; then
        sudo sed -i '/\[multilib\]/{n;s/^#//}' /etc/pacman.conf
        sudo sed -i 's/^#\(\[multilib\]\)/\1/' /etc/pacman.conf
        sudo pacman -Syu --noconfirm
        log_ok "multilib enabled."
    else
        log_ok "multilib already enabled."
    fi

    log_info "Installing base dependencies..."
    local -a base_packages=(base-devel pciutils usbutils lshw git curl wget unzip vim rsync lua python jq)
    local -a header_pkgs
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
