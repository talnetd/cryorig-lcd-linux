#!/bin/bash
# Installs cryorig-lcd for the current user and starts it.
set -euo pipefail
cd "$(dirname "$0")"
install -Dm755 cryorig-lcd ~/.local/bin/cryorig-lcd
install -Dm644 cryorig-lcd.service ~/.config/systemd/user/cryorig-lcd.service
if [[ ! -f /etc/udev/rules.d/70-cryorig-lcd.rules ]]; then
  echo "Installing the udev rule so your user can open the screen (needs sudo)"
  sudo install -m644 70-cryorig-lcd.rules /etc/udev/rules.d/70-cryorig-lcd.rules
  sudo udevadm control --reload
  sudo udevadm trigger --subsystem-match=hidraw --action=change
fi
systemctl --user daemon-reload
systemctl --user enable --now cryorig-lcd.service
echo "Done. Logs: journalctl --user -u cryorig-lcd -f"
