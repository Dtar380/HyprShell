#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source src/lib/globals.sh

rc=0
declare -A expected=()

for i in "${!STEPS[@]}"; do
    step="${STEPS[$i]}"
    file="$(printf '%02d' $((i + 1)))-${step//_/-}.sh"
    expected["$file"]=1

    if [[ ! -f "$MODULES_DIR/$file" ]]; then
        echo "Missing module file for step '$step': $file"
        rc=1
    elif ! grep -qE "^module_${step}\(\)" "$MODULES_DIR/$file"; then
        echo "$file does not define module_${step}()"
        rc=1
    fi
done

for f in "$MODULES_DIR"/*.sh; do
    [[ -n "${expected[$(basename "$f")]:-}" ]] || { echo "Module not listed in STEPS: $(basename "$f")"; rc=1; }
done

exit "$rc"
