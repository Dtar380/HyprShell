#!/usr/bin/env bash
set -euo pipefail

# Copy logs out even when something fails (only if the mount exists)
collect_logs() {
    [[ -d /ci-logs ]] || return 0
    cp /tmp/run*.log /ci-logs/ 2>/dev/null || true
    cp /home/tester/.local/state/hyprshell/* /ci-logs/ 2>/dev/null || true
    chmod -R a+rX /ci-logs 2>/dev/null || true
}
trap collect_logs EXIT

# Uncomment if you see Landlock/sandbox errors from pacman in Docker:
# sed -i 's/^#\?DisableSandbox.*//' /etc/pacman.conf && echo 'DisableSandbox' >> /etc/pacman.conf

pacman -Syu --noconfirm --needed base-devel git sudo pciutils

useradd -m -G wheel tester
echo '%wheel ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/ci
uid=$(id -u tester)
mkdir -p "/run/user/$uid" && chown tester "/run/user/$uid"

cp -r /repo /home/tester/HyprShell
chown -R tester /home/tester/HyprShell

runuser -u tester -- bash -euxo pipefail -c '
  cd ~/HyprShell
  ./install --check
  ./install --run < /dev/null 2>&1 | tee /tmp/run1.log
  # idempotency: a resume after a full run should skip everything
  ./install --resume < /dev/null 2>&1 | tee /tmp/run2.log

  # assertions
  grep -q "All installed" /tmp/run1.log || {
    echo "Failed packages:"
    sed -n "/Packages:.*failed/,/Retry with/p" /tmp/run1.log
    exit 1
  }
  source src/lib/globals.sh
  for s in "${STEPS[@]}"; do
    grep -qxF "$s" "$STATE_FILE" || { echo "Step not completed: $s"; exit 1; }
  done
  command -v paru
  command -v zsh
'
