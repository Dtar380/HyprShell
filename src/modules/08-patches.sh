#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if patches was already loaded
[[ -n "${_HYPRSHELL_PATCHES_LOADED:-}" ]] && return 0
# Mark patches as loaded
readonly _HYPRSHELL_PATCHES_LOADED=1

# =============================================================================
#  HELPERS
# =============================================================================
_apply_pkg_patches() {
    local pkg_dir="$1"
    local pkg_name="${pkg_dir##*/}"
    local meta_file="$pkg_dir/meta.env"

    local -a patch_files=()
    shopt -s nullglob
    patch_files=("$pkg_dir"/*.patch)
    shopt -u nullglob

    if [[ "${#patch_files[@]}" -eq 0 ]]; then
        log_info "No .patch files found for $pkg_name; skipping."
        return 0
    fi

    local REPO_URL="https://aur.archlinux.org/${pkg_name}.git"
    local BASE_SHA=""
    if [[ -f "$meta_file" ]]; then
        source "$meta_file"
    fi

    local build_dir=""
    build_dir="$(mktemp -d "/tmp/hyprshell-patch-${pkg_name}.XXXXXX")"
    trap '[[ -n "${build_dir:-}" ]] && rm -rf "$build_dir"' RETURN

    log_info "Cloning $pkg_name from $REPO_URL..."
    git clone "$REPO_URL" "$build_dir/$pkg_name"

    (
        cd "$build_dir/$pkg_name"

        if [[ -n "$BASE_SHA" ]]; then
            log_info "Checking out base commit $BASE_SHA..."
            git checkout --detach "$BASE_SHA"
        fi

        local patch_file
        for patch_file in "${patch_files[@]}"; do
            log_info "Applying patch: ${patch_file##*/}"
            git apply --verbose "$patch_file"
        done

        if [[ -f PKGBUILD ]]; then
            if command -v paru >/dev/null 2>&1; then
                local -a deps=()
                mapfile -t deps < <(
                    makepkg --printsrcinfo \
                        | awk -F' = ' '/^[[:space:]]*(depends|makedepends) = / {print $2}' \
                        | awk '{print $1}' \
                        | sort -u
                )
                if [[ "${#deps[@]}" -gt 0 ]]; then
                    paru -S --asdeps --needed --noconfirm "${deps[@]}"
                fi
            fi

            log_info "Building and installing patched $pkg_name..."
            makepkg -si --noconfirm --needed
        else
            log_warn "No PKGBUILD found in $build_dir/$pkg_name; skipping makepkg."
            return 1
        fi
    )

    log_ok "Patched $pkg_name installed."
}

# =============================================================================
#  MAIN
# =============================================================================
module_patches() {
    if [[ ! -d "$PATCHES_DIR" ]]; then
        log_info "Patches directory not found ($PATCHES_DIR), skipping."
        return 0
    fi

    local -a pkg_dirs=()
    shopt -s nullglob
    pkg_dirs=("$PATCHES_DIR"/*/)
    shopt -u nullglob

    if [[ "${#pkg_dirs[@]}" -eq 0 ]]; then
        log_info "No package patch directories found, skipping."
        return 0
    fi

    local dir
    for dir in "${pkg_dirs[@]}"; do
        dir="${dir%/}"
        if ! _apply_pkg_patches "$dir"; then
            log_warn "Failed to patch/build ${dir##*/}"
            FAILED_PACKAGES+=("${dir##*/}")
        fi
    done
}
