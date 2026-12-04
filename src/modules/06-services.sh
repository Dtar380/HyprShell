#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if services was already loaded
[[ -n "${_HYPRSHELL_MOD_SERVICES_LOADED:-}" ]] && return 0
# Mark services as loaded
readonly _HYPRSHELL_MOD_SERVICES_LOADED=1

# =============================================================================
#  HELPERS
# =============================================================================
_unit_exists() {
    local unit="$1"
    [[ "$unit" != *.service && "$unit" != *.socket && "$unit" != *.timer ]] && unit="${unit}.service"
    systemctl list-unit-files --full --no-legend "$unit" 2>/dev/null | grep -q "^${unit}[[:space:]]"
}

_enable_system_service() {
    local unit="$1"
    if ! _unit_exists "$unit"; then
        log_warn "System unit '$unit' not found, skipping."
        FAILED_SERVICES+=("$unit (not found)")
        return 0
    fi

    if sudo systemctl enable --now "$unit"; then
        if sudo systemctl is-active --quiet "$unit"; then
            log_ok "Service '$unit' enabled and active."
        else
            log_warn "Service '$unit' enabled but not yet active (may require reboot)."
        fi
    else
        log_warn "Failed to enable service '$unit'."
        FAILED_SERVICES+=("$unit")
    fi
}

_enable_user_service() {
    local unit="$1"
    if systemctl --user enable --now "$unit" 2>/dev/null; then
        log_ok "User service '$unit' enabled."
    else
        log_warn "Failed to enable user service '$unit'. May require a graphical session or reboot."
        FAILED_SERVICES+=("user:$unit")
    fi
}

_has_bluetooth_hardware() {
    if compgen -G "/sys/class/bluetooth/*" >/dev/null 2>&1; then
        return 0
    fi
    if lsusb 2>/dev/null | grep -qiE 'bluetooth|hci'; then
        return 0
    fi
    if lspci 2>/dev/null | grep -qiE 'bluetooth'; then
        return 0
    fi
    return 1
}

# =============================================================================
#  MAIN
# =============================================================================
module_services() {
    local -a service_packages=(
        networkmanager
        network-manager-applet
        bluez
        bluez-utils
        bluetui
        pipewire
        pipewire-audio
        pipewire-pulse
        wireplumber
        pavucontrol
        power-profiles-daemon
        upower
    )

    local -a system_units=(
        NetworkManager
        power-profiles-daemon
        upower
    )

    local -a user_units=(
        pipewire.socket
        pipewire-pulse.socket
        wireplumber.service
    )

    log_info "Installing service packages..."
    sudo pacman -S --needed --noconfirm "${service_packages[@]}"
    log_ok "Service packages installed."

    if _has_bluetooth_hardware; then
        system_units+=(bluetooth)
    else
        log_info "No Bluetooth hardware detected, skipping bluetooth service."
    fi

    log_info "Enabling system services..."
    local unit
    for unit in "${system_units[@]}"; do
        _enable_system_service "$unit"
    done

    log_info "Enabling user services..."
    for unit in "${user_units[@]}"; do
        _enable_user_service "$unit"
    done

    log_ok "Service configuration complete."
}
