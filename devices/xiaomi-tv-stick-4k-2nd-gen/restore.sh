#!/usr/bin/env bash
# Put the Xiaomi TV Stick 4K 2nd gen back the way it was before the cleanup on 2026-12-03: every package in
# debloat.txt enabled again, Home back to the stock Google TV launcher, AdGuard DNS and the screensaver choice
# undone. Needs ADB on: Developer options > USB debugging.
#
# Usage, from anywhere:  TV_HOST=<stick ip> devices/xiaomi-tv-stick-4k-2nd-gen/restore.sh [--remove-apps]
#   --remove-apps  also uninstall the sideloaded launchers and apps (user apps, not system ones)
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE/../.."
: "${TV_HOST:?set TV_HOST to the stick IP, e.g. TV_HOST=<stick ip> $0}"
export TV_HOST
PY=tools/venv/bin/python
T() { "$PY" -I tools/tv.py "$@"; }
STOCK=com.google.android.apps.tv.launcherx

# The stock launcher FIRST: with it off, the setup wizard's RecoveryActivity takes Home, and a reboot in
# that state factory-reset a MiTV-MOEU0. One package per call: chained pm commands can stop silently.
T "pm enable $STOCK"
grep -vE '^\s*(#|$)' "$HERE/debloat.txt" | sed -E 's/\s+#.*$//' | while read -r p; do
  [ "$p" = com.majnioui.cleanxiaomitv ] && continue   # a sideloaded launcher, not part of the stock firmware
  T "pm enable $p" </dev/null
done
T "cmd package set-home-activity --user 0 \$(cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME $STOCK | tail -n 1)"

# AdGuard Private DNS off (the stick had no Private DNS set before; opportunistic is Android's default).
T "settings put global private_dns_mode opportunistic"
T "settings delete global private_dns_specifier"
# The AdGuard IPs sit in the Wi-Fi network's static IP settings, which only the Settings screen can change.
echo "Wi-Fi still uses a static IP with AdGuard DNS: Settings > Network & Internet > My Home > IP settings > DHCP."
# Screensaver back to the firmware default (screensaver_components was unset before, so dreamx drew it).
T "settings delete secure screensaver_components"

if [ "${1:-}" = --remove-apps ]; then
  # Sleep Timer's SleepService out of the accessibility list first, keeping the others (as its --uninstall does).
  # Android may store it in the full or the short form (the stick has the short one), so drop both.
  SVC=io.github.luyzfernando08.sleeptimer/io.github.luyzfernando08.sleeptimer.SleepService
  SVC_SHORT=io.github.luyzfernando08.sleeptimer/.SleepService
  T "s=\$(settings get secure enabled_accessibility_services); s=\$(echo \":\$s:\" | sed 's#:$SVC:#:#; s#:$SVC_SHORT:#:#; s#^:##; s#:\$##'); if [ -z \"\$s\" ]; then settings delete secure enabled_accessibility_services; else settings put secure enabled_accessibility_services \$s; fi"
  for p in com.majnioui.cleanxiaomitv com.majnioui.tv.weather com.majnioui.tv.channels \
           io.github.maxhayim.tvhub com.gathin.tvhome com.rampey.materialtv \
           io.github.luyzfernando08.sleeptimer io.github.maxhayim.quiethours com.gathin.btconnect \
           io.github.maxhayim.adblocking io.github.maxhayim.smarthome dev.mpauwels.releases; do
    T "pm uninstall $p" </dev/null || true
  done
fi
T "pm list packages -d"
T "cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME | tail -n 1"
echo "Done. Reboot the stick once (Settings > System > Restart)."
