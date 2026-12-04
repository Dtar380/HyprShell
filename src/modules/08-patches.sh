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
_inject_patches_into_pkgbuild() {
    local pkg_dir="$1"
    local work_dir="$2"
    shift 2
    local -a patch_files=("$@")

    local patch_file patch_name
    for patch_file in "${patch_files[@]}"; do
        patch_name="${patch_file##*/}"
        cp -f "$patch_file" "$work_dir/$patch_name"
    done

    python3 - "$work_dir/PKGBUILD" "${patch_files[@]}" <<'PYEOF'
import sys
from pathlib import Path

pkgbuild_path = Path(sys.argv[1])
patch_names = [Path(p).name for p in sys.argv[2:]]
content = pkgbuild_path.read_text(encoding="utf-8")

apply_lines = []
for name in patch_names:
    apply_lines.append(f'  local p="$startdir/{name}"')
    apply_lines.append('  if [ ! -f "$p" ]; then p="./' + name + '"; fi')
    apply_lines.append('  if git -C "$src_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then')
    apply_lines.append('    git -C "$src_dir" apply --check "$p" && git -C "$src_dir" apply "$p" || patch -Np1 -d "$src_dir" -i "$p"')
    apply_lines.append('  else')
    apply_lines.append('    patch -Np1 -d "$src_dir" -i "$p"')
    apply_lines.append('  fi')

snippet = (
    "\n  # Applied automatically by HyprShell patches module\n"
    "  local src_dir\n"
    '  src_dir="$(find "$srcdir" -mindepth 1 -maxdepth 1 -type d | head -n 1)"\n'
    '  : "${src_dir:=$srcdir}"\n'
    + "\n".join(apply_lines)
    + "\n"
)

if "prepare() {" in content or "prepare(){" in content:
    idx = content.find("prepare()")
    brace_idx = content.find("{", idx)
    if brace_idx != -1:
        content = content[: brace_idx + 1] + snippet + content[brace_idx + 1 :]
else:
    content += "\nprepare() {\n" + snippet + "}\n"

pkgbuild_path.write_text(content, encoding="utf-8")
PYEOF
}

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
        # shellcheck disable=SC1090
        source "$meta_file"
    fi

    local build_dir=""
    build_dir="$(mktemp -d "/tmp/hyprshell-patch-${pkg_name}.XXXXXX")"
    trap '[[ -n "${build_dir:-}" && -d "$build_dir" ]] && rm -rf "$build_dir"' RETURN

    log_info "Cloning $pkg_name from $REPO_URL..."
    git clone "$REPO_URL" "$build_dir/$pkg_name"

    if ! (
        set -euo pipefail
        cd "$build_dir/$pkg_name"

        if [[ -n "$BASE_SHA" ]]; then
            log_info "Checking out base commit $BASE_SHA..."
            git checkout --detach "$BASE_SHA"
        fi

        if [[ ! -f PKGBUILD ]]; then
            log_warn "No PKGBUILD found in $build_dir/$pkg_name."
            exit 1
        fi

        log_info "Injecting ${#patch_files[@]} patch(es) into PKGBUILD prepare()..."
        _inject_patches_into_pkgbuild "$pkg_dir" "$build_dir/$pkg_name" "${patch_files[@]}"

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
    ); then
        return 1
    fi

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
