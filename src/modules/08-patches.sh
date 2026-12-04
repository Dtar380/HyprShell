#!/usr/bin/env bash

set -Eeuo pipefail

# =============================================================================
#  REPETITION LOGIC
# =============================================================================
# Check if patches was already loaded
[[ -n "${_HYPRSHELL_MOD_PATCHES_LOADED:-}" ]] && return 0
# Mark patches as loaded
readonly _HYPRSHELL_MOD_PATCHES_LOADED=1

# =============================================================================
#  HELPERS
# =============================================================================
_build_patched_pkg() {
    local pkg_dir="$1"
    local pkg_name="${pkg_dir##*/}"
    local meta_file="$pkg_dir/meta.env"

    local -a patch_files=()
    shopt -s nullglob
    patch_files=("$pkg_dir"/*.patch)
    shopt -u nullglob

    if [[ "${#patch_files[@]}" -eq 0 ]]; then
        log_info "No .patch files found for $pkg_name; skipping."
        return 2
    fi

    local REPO_URL=""
    local FETCH_REF=""
    local BASE_SHA=""
    local CMAKE_ARGS="-DCMAKE_BUILD_TYPE=Release"

    if [[ -f "$meta_file" ]]; then
        # shellcheck disable=SC1090
        source "$meta_file"
    fi

    if [[ -z "${REPO_URL:-}" ]]; then
        log_error "Missing REPO_URL in $meta_file"
        return 1
    fi

    local build_dir="/tmp/${pkg_name}-patch-build-$$"
    rm -rf "$build_dir"

    git clone --filter=blob:none "$REPO_URL" "$build_dir"

    if [[ -n "${FETCH_REF:-}" ]]; then
        git -C "$build_dir" fetch origin "$FETCH_REF"
    fi

    if [[ -n "${BASE_SHA:-}" ]]; then
        git -C "$build_dir" fetch --depth=1 origin "$BASE_SHA" 2>/dev/null || true
        git -C "$build_dir" checkout --detach "$BASE_SHA"
    fi

    local patch_file
    for patch_file in "${patch_files[@]}"; do
        log_info "Applying ${patch_file##*/} to $pkg_name..."
        git -C "$build_dir" apply "$patch_file"
    done

    # shellcheck disable=SC2086
    cmake -S "$build_dir" -B "$build_dir/build" $CMAKE_ARGS
    cmake --build "$build_dir/build" -j"$(nproc)"
    sudo cmake --install "$build_dir/build"

    rm -rf "$build_dir"
}

_verify_patched_pkg() {
    local pkg_name="$1"
    local expected_bin="${2:-/usr/local/bin/${pkg_name}}"
    local check_wayland="${3:-0}"

    hash -r
    local bin=""
    bin="$(command -v "$pkg_name" 2>/dev/null || true)"

    if [[ -z "$bin" ]]; then
        log_warn "$pkg_name not found in PATH after install."
        return 0
    fi

    if [[ "$check_wayland" == "1" ]]; then
        local ldd_out=""
        ldd_out="$(ldd "$bin" 2>/dev/null || true)"
        if grep -q "libwayland-client" <<<"$ldd_out"; then
            log_ok "$pkg_name built with Wayland support."
        else
            log_warn "$pkg_name does not appear to have Wayland support."
        fi
    fi

    if [[ "$bin" == "$expected_bin" ]]; then
        log_ok "Patched $pkg_name is first in PATH."
    else
        log_warn "Expected $expected_bin first, found: $bin"
    fi
}

_run_pkg_patch() {
    local pkg_dir="$1"
    local pkg_name="${pkg_dir##*/}"
    local meta_file="$pkg_dir/meta.env"

    local BUILD_DEPS=""
    local EXPECTED_BIN="/usr/local/bin/${pkg_name}"
    local CHECK_WAYLAND="0"

    if [[ -f "$meta_file" ]]; then
        # shellcheck disable=SC1090
        source "$meta_file"
    fi

    if [[ -n "${BUILD_DEPS:-}" ]]; then
        local -a deps_arr=()
        read -r -a deps_arr <<<"$BUILD_DEPS"
        if [[ "${#deps_arr[@]}" -gt 0 ]]; then
            sudo pacman -S --needed --noconfirm "${deps_arr[@]}"
        fi
    fi

    local rc=0
    _build_patched_pkg "$pkg_dir" || rc=$?

    if [[ "$rc" -eq 2 ]]; then
        return 0
    fi

    if [[ "$rc" -ne 0 ]]; then
        log_warn "$pkg_name patch build failed. Fix the issue and re-run with: ./install --resume."
        rm -rf "/tmp/${pkg_name}-patch-build-$$"
        return 1
    fi

    _verify_patched_pkg "$pkg_name" "$EXPECTED_BIN" "$CHECK_WAYLAND"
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
        if ! _run_pkg_patch "$dir"; then
            FAILED_PACKAGES+=("${dir##*/}")
        fi
    done
}
