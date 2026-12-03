#!/usr/bin/env bash
# Rebuild and reinstall this stick's apps from this repo (Xiaomi TV Stick 4K 2nd gen, MiTV-AFMU1):
#   launcher  the CleanXiaomiTV launcher as Home (Bandung weather by the clock), its key helper for the remote's
#             YouTube / Netflix / Prime Video (opens Vidio) / Apps buttons, this stick's theme overlay (dock,
#             prayer and athkar off) and the launcher's clock screensaver; Private DNS is left alone (this stick
#             uses AdGuard through its static Wi-Fi DNS and Private DNS Automatic, see README.md)
#   apps      the Weather app from modules/ (Prayer Times and Channels are not used on this stick; TV Hub covers live TV)
#   all       both (default)
# Needs ADB on (Developer options) and the "Allow USB debugging?" prompt accepted once.
#
# Usage, from anywhere:  TV_HOST=<stick ip> devices/xiaomi-tv-stick-4k-2nd-gen/build-and-install.sh [launcher|apps|all]
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE/../.."
: "${TV_HOST:?set TV_HOST to the stick IP, e.g. TV_HOST=<stick ip> $0}"
export TV_HOST
export JAVA_HOME="${JAVA_HOME:-$HOME/android-build/jdk}"
export ANDROID_HOME="${ANDROID_HOME:-$HOME/android-build/sdk}"
WHAT="${1:-all}"
PY=tools/venv/bin/python
[ -x "$PY" ] || { echo "Set up tools/venv first: python3 -m venv tools/venv && tools/venv/bin/pip install -r tools/requirements.txt" >&2; exit 1; }
T() { "$PY" -I tools/tv.py "$@"; }

install_apk() {   # install_apk <local apk> : push in verified chunks, then pm install over the shell
  "$PY" -I tools/b64push.py "$1" /data/local/tmp/module.apk
  T "pm install -r /data/local/tmp/module.apk; rm -f /data/local/tmp/module.apk"
}

if [ "$WHAT" = all ] || [ "$WHAT" = launcher ]; then
  # The launcher script disables whichever known launcher owns Home (CleanYourTV's com.gathin.tvhome on the first
  # run) and leaves everything alone once Home is already this launcher. INPUT_KEY_SERVICE=1 is needed on every
  # run: Android switches the key helper off on each reinstall.
  # This launcher was disabled when CleanYourTV's cinematic one took Home; an install alone leaves it disabled.
  T "pm enable com.majnioui.cleanxiaomitv" || true
  (cd launcher && INPUT_KEY_SERVICE=1 PRIVATE_DNS=off ./build-and-install.sh)
  tools/theme.sh "$HERE/theme"
  # Google's ambient screensaver (dreamx) is disabled on this stick, so the launcher's clock takes its place.
  T "settings put secure screensaver_components com.majnioui.cleanxiaomitv/com.gathin.tvhome.ClockDream; settings put secure screensaver_enabled 1"
fi

if [ "$WHAT" = all ] || [ "$WHAT" = apps ]; then
  (cd modules && ./gradlew --no-daemon -q :weather:assembleRelease)
  for m in weather; do
    install_apk "modules/$m/build/outputs/apk/release/$m-release.apk"
  done
fi

T "cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME | tail -n 1"
echo "Done. Press Home on the remote; a new app asks once whether to show its card."
