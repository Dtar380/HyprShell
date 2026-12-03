#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if packages was already loaded
[[ -n "${_HYPRSHELL_PACKAGES_LOADED:-}" ]] && return 0
# Mark packages as loaded
readonly _HYPRSHELL_PACKAGES_LOADED=1

# =============================================================================
#  HELPERS
# =============================================================================
_pkg_read_file() {
    local file="$1"
    [[ -f file ]] || return 0

    awk '
        {
            sub(/#.*/, "", $0)
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", $0)
            if (length($0) > 0) print $0
        }
    '
    "$file"
}

_pkg_collect_list() {
    local -n pkgs_ref="$1"

    pkgs_ref=()

    if [[ ! -d "$PACKAGES_DIR" ]]; then
        log_warn "Packages directory not found: $PACKAGES_DIR."
        return 0
    fi

    local -a files=()
    shopt -s nullglob
    files=("$PACKAGES_DIR"/*.txt)
    shopt -u nullglob

    if [[ "${#files[@]}" -eq 0 ]]; then
        log_warn "No .txt package files found in $PACKAGES_DIR"
        return 0
    fi

    local file base line
    for file in "${files[@]}"; do
        base="${file##*/}"
        while IFS= read -r line; do
            if [[ "$base" == aur* || "$base" == *-aur.txt ]]; then
                _aur_pkgs_ref+=("$line")
            else
                _repo_pkgs_ref+=("$line")
            fi
        done < <(_pkg_read_file "$file")
    done
}

_pkg_install_batch() {
    local -a pkgs=("$@")

    [[ "${#pkgs[@]}" -eq 0 ]] && return 0

    if ! command -v paru >/dev/null 2>&1; then
        log_warn "paru not found; skipping AUR packages."
        FAILED_PACKAGES+=("${pkgs[@]}")
        return 0
    fi

    local pkg
    for pkg in "${pkgs[@]}"; do
        if ! paru -S --needed --noconfirm "$pkg" >/dev/null 2>&1; then
            log_warn "Failed AUR package: $pkg"
            FAILED_PACKAGES+=("$pkg")
        fi
    done
}

# =============================================================================
#  MAIN
# =============================================================================
module_packages() {
    local -a pkgs=()

    log_info "Reading packages lists from $PACKAGES_DIR..."
    _pkg_collect_list pkgs

    if [[ "${#pkgs[@]}" -gt 0 ]]; then
        log_info "Installing ${#pkgs[@]} packages..."
        _pkg_install_batch "${pkgs[@]}"
    else
        log_warn "No packages found."
    fi
}
