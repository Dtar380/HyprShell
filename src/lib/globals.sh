#!/usr/bin/env bash
# shellcheck disable=SC2034

set -Eeuo pipefail


# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if globals was already loaded
[[ -n "${_HYPRSHELL_GLOBALS_LOADED:-}" ]] && return 0
# Mark globals as loaded
readonly _HYPRSHELL_GLOBALS_LOADED=1

# =============================================================================
#  GLOBAL VARIABLES AND CONSTANTS
# =============================================================================
# Version and time
readonly SCRIPT_VERSION="0.2.0"
_RUN_TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
readonly _RUN_TIMESTAMP

# Runtime Paths
readonly ROOT_DIR="${ROOT_DIR:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)}"
readonly STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/hyprshell"
readonly CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/hyprshell"
readonly STATE_FILE="${HYPRSHELL_STATE_FILE:-$STATE_DIR/install.state}"
readonly LOG_FILE="${HYPRSHELL_LOG_FILE:-$STATE_DIR/install-$_RUN_TIMESTAMP.log}"
readonly BACKUP_DIR="$HOME/.dotfiles_backup/$_RUN_TIMESTAMP"

# Internal Paths
readonly PACKAGES_DIR="$ROOT_DIR/src/packages"
readonly PATCHES_DIR="$ROOT_DIR/src/patches"
readonly MODULES_DIR="$ROOT_DIR/src/modules"
readonly DOTFILES_DIR="$ROOT_DIR/src/dotfiles"
readonly BIN_DIR="$ROOT_DIR/src/bin"
readonly LIBEXEC_DIR="$ROOT_DIR/src/libexec"
readonly TEMPLATES_DIR="$ROOT_DIR/src/templates"
readonly DEFAULTS_DIR="$ROOT_DIR/src/defaults"

# Sudo Paths
SUDO_KEEPALIVE_PID_FILE="/run/user/$(id -u)/hyprshell_sudo_keepalive.pid"
readonly SUDO_KEEPALIVE_PID_FILE
readonly SUDOERS_DROP="/etc/sudoers.d/hyprshell-installer"

# Requirements
readonly MIN_DISK_MB=$((12*1024))

# HyprShell defaults
readonly DEFAULT_THEME="nord"
readonly HYPRSHELL_DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/hyprshell"

# Steps
readonly -a STEPS=(
    preflight
    base_system
    aur_helper
    gpu_drivers
    zsh
    services
    packages
    patches
    dotfiles
    rice_state
    finalize
)

# Mutable run state
MODE="run"
SKIP_DONE=0
FAILED_PACKAGES=()
FAILED_SERVICES=()
SKIPPED_MODULES=()
