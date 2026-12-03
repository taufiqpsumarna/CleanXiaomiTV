# The prompt

Paste this into Claude Code (or another coding assistant with shell access) on a computer that is
on the same Wi-Fi as the TV. Works on Android TV / Google TV sets (Xiaomi, TCL, Hisense, Sony,
OnePlus, Realme, Nvidia Shield and most others). It will not work on Samsung Tizen, LG webOS or
Fire TV. If you cloned this repo, mention that: the assistant can reuse `tools/` and `launcher/`
instead of writing them from scratch, and only needs to edit `launcher/.../values/config.xml`.

Before you start, on the TV: Settings → Device Preferences → About → press OK on "Build" 7 times,
then go back → Developer options → turn on USB debugging (and Network/ADB debugging if your TV
shows it). Keep the TV on. Some boxes cut power to their USB port while USB debugging is on, so a
USB speaker or drive plugged into it goes dead until you switch debugging off again.

---

I want to debloat my Android TV and replace its launcher with a clean Apple TV style home screen.
My TV model is: MiTV MOOR2. Work on the real device, step by step, and verify everything you
do with screenshots pulled from the TV. Ask me before anything that depends on my preferences.

Connect
- Find the TV on my network (hostname, ARP table, or ask me for the IP) and connect over ADB on port 5555.
- If the stock adb binary fails with "No route to host" on macOS even though the port is open, that is
  macOS Local Network privacy blocking adb. Don't debug it: use the Python `adb-shell` package in a venv
  as the ADB client instead. If its file push hangs on larger files, transfer files as base64 chunks
  through the shell and verify the md5.
- Tell me when the "Allow USB debugging?" prompt will appear on the TV so I can accept it.

Back up first
- Save the full package list, disabled-package list, getprop output and all settings to a backup folder
  before changing anything, and write a restore script that re-enables everything you disable.
- Ask me what is plugged into the TV's USB ports. Some devices cut their power while USB debugging
  is on, so warn me, and remind me to switch debugging off once you're done.

Debloat
- List installed packages and sort them into: manufacturer telemetry/analytics, manufacturer content
  and ad services (PatchWall, recommendation rows, content providers), background services I probably
  don't need (share/cast duplicates, cleaners), preloaded apps, and streaming apps.
- Disable the first categories with `pm disable-user --user 0`, never uninstall system packages.
- Never disable what the TV needs to work: the TV app and input services that play HDMI and the
  tuner, the input/source menu, remote control and Bluetooth pairing services, the on-screen
  keyboard, Google Play Store and Play Services. Manufacturer package names often don't say what a
  package does: check its activities and services with `dumpsys package` first, and ask me if it's
  still unclear.
- Before touching streaming apps, voice assistant, Chromecast, Miracast or the update service, ask me
  which ones I use with a checklist question and disable only what I don't tick.
- Never disable the setup wizard (`com.google.android.tungsten.setupwraith`) or a factory test app
  (`com.duokan.factorytest`) as part of the debloat, even though they answer HOME: with the stock launcher
  off they are the TV's fallback Home. Only if the new launcher can't take Home because of the setup
  wizard, explain that to me and ask first, and make sure the restore script re-enables it.
  Known case: on Google TV boxes such as the Xiaomi TV Box S 3rd gen (MiTV-AFMU0) the setup wizard's
  RecoveryActivity outranks a sideloaded launcher once the stock one is off, so it has to be disabled first.
  Before that, check `dumpsys wifi | grep -o 'cname=[^ ]*'`: a Wi-Fi network owned by the setup wizard is
  deleted with it, which drops ADB too. See `devices/xiaomi-tv-box-s-3rd-gen/README.md`.
- Run `pm` commands one per shell call, chained commands may silently stop after the first.

Launcher
- Don't install a third-party launcher that charges for basics like wallpapers. Build a small native
  Android TV launcher instead (Java, AndroidX RecyclerView, minSdk matching the TV, debug build is fine),
  install it over ADB, set it as the default home and disable the stock launcher. If several apps claim
  the HOME intent, set the default with `cmd package set-home-activity`.
- Design, Apple TV 4K style: pitch black background; a dock row at the bottom of the screen inside a
  slightly lighter rounded band holding the four apps I pick (ask me which, and the order); the rest of
  the apps in a 4-column grid below that scrolls up when I press Down; one translucent "glass" highlight
  that springs from tile to tile instead of per-tile borders; the focused tile scales up slightly and
  shows its name underneath; above the dock, the focused dock app's name in large light type with an
  ambient glow in a colour sampled from its banner; frosted pill buttons top right for Inputs, Wi-Fi
  (showing the network name) and Settings; a greeting, a large thin clock and the date top left in a
  downloaded open-licence typeface such as Outfit. Inputs opens a compact glass dropdown under the pill
  listing the HDMI ports, AV and Live TV, switching via the TV input framework.
- Make D-pad navigation deterministic: Up/Down move exactly one row, Up from the dock goes to the top
  bar, the ends of the top bar don't fall through to tiles. Remember the last focused tile.
- Keep it light: the TV has about 1 GB of RAM. No blur, no video, no network polling.

Performance
- Measure before and after at a similar uptime: `dumpsys meminfo` (Free/Used RAM, ZRAM), `dumpsys gfxinfo
  <launcher>` while moving along the dock (janky %, 90th percentile), and `top` with Home idle. Anything on
  Home above a few % CPU while nothing moves is a bug: an animation running every frame (a drifting backdrop,
  a 60 fps screensaver) keeps the launcher, surfaceflinger and the compositor busy. Make it still.
- Precompile: `dumpsys package dexopt` often shows every app at `status=verify`, because the TV is never idle
  long enough for Android's nightly compile. Run `pm bg-dexopt-job` detached (it outlasts a 2-minute shell
  call), then `cmd package compile -m speed -f <pkg>` for the launcher, its key helper and daily apps still at
  `verify`. Debuggable apps can't be compiled.
- Background: `cmd appops set <pkg> RUN_IN_BACKGROUND ignore` for video apps only. Never for music apps
  (playback stops when you leave them), YouTube (casting), the keyboard, accessibility services, or
  schedulers. Ask me before restricting the Play Store: it stops automatic updates.
- `settings put global wifi_scan_always_enabled 0` and `ble_scan_always_enabled 0` (location scans a TV
  doesn't use). System animation scales 0.5, or the launcher's own animations off.
- Leave memory to Android: no cached-process cap (`max_cached_processes`, Developer options' background
  process limit), no RAM cleaners or app killers; they only cause cold starts. Don't turn off captive-portal
  checks, the package verifier or wake locks for speed: they don't make a TV faster, and wake locks keep
  video playing with the screen on.

Verify
- After each change, inject remote key presses over ADB, take a screenshot from the TV and look at it.
  Fix what you see before moving on.
- When done, give me a restore script, a build-and-install script, and a README that explains how to
  re-enable any app and how to change the dock order or the wallpaper.

---

Expect to answer three or four checklist questions (which apps you use, which four go in the dock,
whether to keep the voice assistant, Chromecast and firmware updates). Everything is reversible.
