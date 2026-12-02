#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if globals was already loaded
[[ -n "${_HYPRSHELL_MOD_GPU_DRIVERS_LOADED:-}" ]] && return 0
# Mark globals as loaded
readonly _HYPRSHELL_MOD_GPU_DRIVERS_LOADED=1

# =============================================================================
#  HELPERS
# =============================================================================
_gpu_detection() {
    lspci -mm 2>/dev/null | awk -F'"' '$2 ~ /^(VGA|3D)/ {
        slot = $1
        gsub(/[[:space:]]+$/, "", slot)
        vendor = $4
        device = $6
        printf "%s|%s %s\n", slot, vendor, device
    }'
}

_gpu_selection() {
    local -a entries=("$@")
    local count="${#entries[@]}"

    if [[ "$count" -eq 0 ]]; then
        return 1
    elif [[ "$count" -eq 1 ]]; then
        printf '%s\n' "${entries[0]}"
        return 0
    fi

    log_info "Multiple GPUs detected:"
    printf '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n'
    local i slot desc tag
    for i in "${!entries[@]}"; do
        slot="${entries[$i]%%|*}"
        desc="${entries[$i]#*|}"
        if [[ "$slot" =~ ^00:0[12]\. ]]; then
            tag="[INTEGRATED]"
        else
            tag="[DEDICATED] "
        fi
        printf '  %d) %s %s (%s)\n' "$((i + 1))" "$tag" "$desc" "$slot"
    done
    printf '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n'

    local choice
    while true; do
        if [[ -t 0 ]]; then
            read -rp "Select your primary GPU number [1-${count}]: " choice
        else
            choice="1"
            log_warn "Non-interactive shell detected; defaulting to GPU #1."
        fi

        if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= count )); then
            printf '%s\n' "${entries[$((choice - 1))]}"
            return 0
        fi

        log_warn "Invalid selection '$choice'. Please enter a number between 1 and ${count}."
    done
}

_gpu_confirmation() {
    local prompt="$1"
    if [[ ! -t 0 ]]; then
        return 0
    fi
    local reply
    read -rp "$prompt" reply
    [[ ! "$reply" =~ ^[Nn]$ ]]
}

_gpu_install_fallback() {
    log_info "Installing generic Mesa fallback..."
    sudo pacman -S --needed --noconfirm mesa
    log_ok "Generic Mesa installed."
}

# =============================================================================
#  MAIN
# =============================================================================
module_gpu_drivers() {
    log_info "Detecting GPU hardware..."

    local -a all_gpus=()
    mapfile -t all_gpus < <(_gpu_detection)

    if [[ "${#all_gpus[@]}" -eq 0 ]]; then
        log_warn "No GPU hardware detected via lspci."
        local fallback_confirm
        if [[ -t 0 ]]; then
            read -rp "  Continue with generic Mesa fallback? [Y/n]: " fallback_confirm
        fi
        if [[ ! "$fallback_confirm" =~ ^[Yy]$ ]]; then
            log_error "GPU detection failed and user chose not to continue."
            return 1
        fi
        _gpu_install_fallback
        return 0
    fi

    local selected_entry selected_name selected_lower
    selected_entry="$(_gpu_select_from_list "${all_gpus[@]}")"
    selected_name="${selected_entry#*|}"
    selected_lower="${selected_name,,}"

    printf '\n'
    log_info "Selected GPU: $selected_name"
    if ! _gpu_confirm_yes_default "Install drivers for this GPU? [Y/n]: "; then
        log_warn "GPU driver installation skipped by user."
        return 0
    fi

    case "$selected_lower" in
        *nvidia*)
            log_warn "Note: nvidia-open-dkms requires Turing (RTX 20xx) or newer."
            log_warn "If you have an older card (GTX 10xx or earlier), you may need 'nvidia-dkms' instead."
            if ! _gpu_confirm_yes_default "  Continue with nvidia-open-dkms? [Y/n]: "; then
                log_info "Skipping NVIDIA driver installation."
                return 0
            fi

            log_info "Installing NVIDIA drivers (nvidia-open-dkms)..."
            sudo pacman -S --needed --noconfirm \
                nvidia-open-dkms nvidia-utils lib32-nvidia-utils nvidia-settings egl-wayland

            log_info "Configuring NVIDIA for Wayland (modeset)..."
            printf 'options nvidia_drm modeset=1 fbdev=1\n' | sudo tee /etc/modprobe.d/nvidia.conf >/dev/null
            sudo modprobe nvidia_drm || log_warn "Could not modprobe nvidia_drm (will take effect on next boot)."
            log_ok "NVIDIA drivers configured."
            ;;
        *amd*|*radeon*)
            log_info "Installing AMD drivers (Mesa/open source)..."
            sudo pacman -S --needed --noconfirm \
                mesa vulkan-radeon lib32-mesa lib32-vulkan-radeon
            log_ok "AMD drivers installed."
            ;;
        *intel*)
            log_info "Installing Intel drivers (Mesa/open source)..."
            sudo pacman -S --needed --noconfirm \
                mesa intel-media-driver vulkan-intel lib32-mesa lib32-vulkan-intel
            log_ok "Intel drivers installed."
            ;;
        *)
            log_warn "Could not identify GPU vendor for: $selected_name"
            _gpu_install_mesa_fallback
            ;;
    esac
}
