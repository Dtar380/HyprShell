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

    local REPO_URL=""
    local BASE_SHA=""
    local FETCH_REF=""
    local BUILD_DEPS=""
    local CMAKE_ARGS="-DCMAKE_BUILD_TYPE=Release"

    if [[ -f "$meta_file" ]]; then
        # shellcheck disable=SC1090
        source "$meta_file"
    fi

    if [[ -z "$REPO_URL" ]]; then
        log_warn "No REPO_URL set for $pkg_name in $meta_file; skipping."
        return 1
    fi

    if [[ "${#BUILD_DEPS[@]}" -gt 0 ]] || [[ -n "$BUILD_DEPS" ]]; then
        local -a deps_arr=()
        read -r -a deps_arr <<<"$BUILD_DEPS"
        if [[ "${#deps_arr[@]}" -gt 0 ]]; then
            sudo pacman -S --needed --noconfirm "${deps_arr[@]}"
        fi
    fi

    local build_dir="/tmp/hyprshell-patch-${pkg_name}-$$"
    rm -rf "$build_dir"
    trap 'rm -rf "$build_dir"' RETURN

    log_info "Cloning $pkg_name from $REPO_URL..."
    git clone "$REPO_URL" "$build_dir"

    if [[ -n "$FETCH_REF" ]]; then
        git -C "$build_dir" fetch origin "$FETCH_REF"
    fi

    if [[ -n "$BASE_SHA" ]]; then
        log_info "Checking out base commit $BASE_SHA..."
        git -C "$build_dir" checkout --detach "$BASE_SHA"
    fi

    local patch_file
    for patch_file in "${patch_files[@]}"; do
        log_info "Applying patch: ${patch_file##*/}"
        git -C "$build_dir" apply "$patch_file"
    done

    log_info "Building and installing $pkg_name..."
    # shellcheck disable=SC2086
    cmake -S "$build_dir" -B "$build_dir/build" $CMAKE_ARGS
    cmake --build "$build_dir/build" -j"$(nproc)"
    sudo cmake --install "$build_dir/build"

    hash -r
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
