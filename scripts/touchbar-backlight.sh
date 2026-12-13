#!/usr/bin/env bash
# Opt-in helper to permanently turn off (or restore) the physical Touch Bar
# backlight on Intel T2 MacBooks running Linux / Omarchy.
#
# FlickerOff itself never runs this script and needs no administrator rights.
# Run it manually only if your physical Touch Bar flickers and you want to keep
# it dark across idle/wakeup, reboots, and suspend/resume.
#
# Usage:
#   scripts/touchbar-backlight.sh status      # inspect current state (no root needed)
#   scripts/touchbar-backlight.sh disable     # turn off persistently (run as root)
#   scripts/touchbar-backlight.sh enable      # revert all changes (run as root)
#   scripts/touchbar-backlight.sh temp-on     # light up temporarily for calibration (root)
#   scripts/touchbar-backlight.sh temp-off    # turn back off after calibration (root)

set -euo pipefail

MODPROBE_FILE="/etc/modprobe.d/appletb.conf"
UDEV_FILE="/etc/udev/rules.d/99-appletb-off.rules"
SLEEP_FILE="/etc/systemd/system-sleep/appletb-off"
BACKLIGHT_UNIT="systemd-backlight@backlight:appletb_backlight.service"

BL_DIR="/sys/class/backlight/appletb_backlight"
AUTODIM_PARAM="/sys/module/hid_appletb_kbd/parameters/autodim"
BRIGHTNESS_PARAM="/sys/module/hid_appletb_bl/parameters/brightness"

die() {
  echo "error: $*" >&2
  exit 1
}

require_root() {
  if [[ $(id -u) -ne 0 ]]; then
    die "this action modifies system hardware/boot config; run it as root."
  fi
}

require_touchbar() {
  if [[ ! -d $BL_DIR ]]; then
    die "Apple Touch Bar backlight ($BL_DIR) not found on this machine."
  fi
}

rebuild_initramfs() {
  if command -v limine-mkinitcpio >/dev/null 2>&1; then
    echo "Rebuilding initramfs and Limine UKI (limine-mkinitcpio)..."
    limine-mkinitcpio
  elif command -v mkinitcpio >/dev/null 2>&1; then
    echo "Rebuilding initramfs (mkinitcpio -P)..."
    mkinitcpio -P
  else
    echo "Warning: neither limine-mkinitcpio nor mkinitcpio found; rebuild your initramfs manually." >&2
  fi
}

reload_udev() {
  if command -v udevadm >/dev/null 2>&1; then
    udevadm control --reload-rules
  fi
}

cmd_status() {
  echo "=== Runtime state ==="
  if [[ -d $BL_DIR ]]; then
    printf "brightness:       %s\n" "$(cat "$BL_DIR/brightness" 2>/dev/null || echo unavailable)"
    printf "bl_power:         %s (0=on, 4=powerdown)\n" "$(cat "$BL_DIR/bl_power" 2>/dev/null || echo unavailable)"
  else
    echo "backlight device: not found ($BL_DIR)"
  fi
  printf "kbd autodim:      %s\n" "$(cat "$AUTODIM_PARAM" 2>/dev/null || echo unavailable)"
  printf "bl boot param:    %s\n" "$(cat "$BRIGHTNESS_PARAM" 2>/dev/null || echo unavailable)"

  echo ""
  echo "=== Persistent config ==="
  for f in "$MODPROBE_FILE" "$UDEV_FILE" "$SLEEP_FILE"; do
    if [[ -e $f ]]; then
      printf "present:          %s\n" "$f"
    else
      printf "absent:           %s\n" "$f"
    fi
  done
  if command -v systemctl >/dev/null 2>&1; then
    printf "backlight unit:   %s\n" "$(systemctl is-enabled "$BACKLIGHT_UNIT" 2>/dev/null || true)"
  fi
}

cmd_disable() {
  require_root
  require_touchbar

  echo "Writing $MODPROBE_FILE..."
  install -d -m 0755 /etc/modprobe.d
  cat <<'EOF' > "$MODPROBE_FILE"
options hid_appletb_bl brightness=0
options hid_appletb_kbd autodim=0
EOF

  echo "Writing $UDEV_FILE..."
  install -d -m 0755 /etc/udev/rules.d
  cat <<'EOF' > "$UDEV_FILE"
ACTION=="add", SUBSYSTEM=="backlight", KERNEL=="appletb_backlight", ATTR{bl_power}="4", ATTR{brightness}="0"
EOF
  reload_udev

  echo "Writing $SLEEP_FILE..."
  install -d -m 0755 /etc/systemd/system-sleep
  cat <<'EOF' > "$SLEEP_FILE"
#!/bin/sh
if [ "$1" = "post" ]; then
  sleep 0.5
  echo 0 > /sys/class/backlight/appletb_backlight/bl_power
  echo 1 > /sys/class/backlight/appletb_backlight/brightness
  sleep 0.1
  echo 0 > /sys/class/backlight/appletb_backlight/brightness
  echo 4 > /sys/class/backlight/appletb_backlight/bl_power
fi
EOF
  chmod 0755 "$SLEEP_FILE"

  echo "Masking $BACKLIGHT_UNIT..."
  systemctl mask "$BACKLIGHT_UNIT"

  echo "Applying runtime settings..."
  [[ -w $AUTODIM_PARAM ]] && echo 0 > "$AUTODIM_PARAM"
  echo 4 > "$BL_DIR/bl_power"
  echo 0 > "$BL_DIR/brightness"

  rebuild_initramfs

  echo "Done. The Touch Bar is off now and will stay off across idle, reboot, and resume."
}

cmd_enable() {
  require_root

  echo "Removing persistent config files..."
  rm -f "$MODPROBE_FILE" "$UDEV_FILE" "$SLEEP_FILE"
  reload_udev

  echo "Unmasking $BACKLIGHT_UNIT..."
  systemctl unmask "$BACKLIGHT_UNIT" || true

  if [[ -d $BL_DIR ]]; then
    echo "Restoring runtime settings..."
    [[ -w $AUTODIM_PARAM ]] && echo 1 > "$AUTODIM_PARAM"
    echo 0 > "$BL_DIR/bl_power"
    echo 2 > "$BL_DIR/brightness"
  fi

  rebuild_initramfs

  echo "Done. Default Touch Bar backlight behavior restored."
}

cmd_temp_on() {
  require_root
  require_touchbar
  echo 0 > "$BL_DIR/bl_power"
  echo 2 > "$BL_DIR/brightness"
  echo "Touch Bar temporarily turned on (persistent config unchanged)."
}

cmd_temp_off() {
  require_root
  require_touchbar
  echo 4 > "$BL_DIR/bl_power"
  echo 0 > "$BL_DIR/brightness"
  echo "Touch Bar turned back off."
}

usage() {
  cat <<'EOF'
Usage:
  scripts/touchbar-backlight.sh status      # inspect current state (no root needed)
  scripts/touchbar-backlight.sh disable     # turn off persistently (run as root)
  scripts/touchbar-backlight.sh enable      # revert all changes (run as root)
  scripts/touchbar-backlight.sh temp-on     # light up temporarily for calibration (root)
  scripts/touchbar-backlight.sh temp-off    # turn back off after calibration (root)
EOF
}

case "${1:-}" in
  status)   cmd_status ;;
  disable)  cmd_disable ;;
  enable)   cmd_enable ;;
  temp-on)  cmd_temp_on ;;
  temp-off) cmd_temp_off ;;
  -h|--help|help|"")
    usage
    ;;
  *)
    usage >&2
    exit 1
    ;;
esac
