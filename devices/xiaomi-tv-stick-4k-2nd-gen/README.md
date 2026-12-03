# Xiaomi TV Stick 4K 2nd gen: what was changed and how to undo it

Stick: Xiaomi TV Stick 4K 2nd gen (MiTV-AFMU1, twilight, product adastra, Amlogic), Google TV 14 (SDK 34),
firmware UKG3.250826.001.V816.0.12.0.UZFAATK. Set up on 2026-12-03, first with
[CleanYourTV](https://github.com/Gathin23/cleanyourtv)'s launcher, then moved to this repo's launcher the same day.

> **Where the scripts run:** from this repo, any working directory. They use `tools/tv.py` (set up once:
> `python3 -m venv tools/venv && tools/venv/bin/pip install -r tools/requirements.txt`) and build with the
> JDK and SDK in `~/android-build/` (override with `JAVA_HOME` / `ANDROID_HOME`).

Everything was **disabled, not uninstalled**. A snapshot of the stick (package lists, settings, getprop, Wi-Fi
owners, Home candidates) taken before any change is in `backup-afmu1/` of the CleanYourTV checkout it was set
up from (`~/cleanyourtv/backup-afmu1/`, not committed: it holds the serial).

## What is on the stick now

- **Home screen:** CleanYourTV's launcher (`com.gathin.tvhome`) with its Google-TV-style cinematic layout: the
  focused dock app's name large across the top in its colour, position dots, a dock band; greeting, 24-hour
  clock and date top left. Dock: YouTube, Netflix, Vidio, Spotify. Its settings are in `cleanyourtv-theme/`.
  This repo's launcher (weather by the clock, photo of the day) is installed but disabled; `build-and-install.sh`
  and `theme/` here bring it back. To reinstall the cinematic one, from a CleanYourTV checkout: set
  `latitude` -6.9175 and `longitude` 107.6191 (Bandung, for the time-of-day sky, `sky_intensity` 60) in
  `launcher/app/src/main/res/values/config.xml`, then `tools/docker-build.sh && SKIP_BUILD=1 INPUT_KEY_SERVICE=1
  STOCK_LAUNCHER=com.majnioui.cleanxiaomitv launcher/build-and-install.sh` and
  `tools/theme.sh <this folder>/cleanyourtv-theme`.
- **Remote buttons** (key helper, `INPUT_KEY_SERVICE=1`): YouTube opens YouTube, Netflix opens Netflix,
  **Prime Video opens Vidio**, **TV (KEYCODE_BUTTON_5) opens Xiaomi TV+**, Apps opens Home. Set in
  `cleanyourtv-theme/config.json` (and `theme/config.json` for this repo's launcher) → `app_keys`.
- **Cards:** Weather from `modules/`. Channels, WeTV, Vision+ and Disney+ were uninstalled on 2026-12-03 (live TV
  is in TV Hub).
- **TV Hub** (`io.github.maxhayim.tvhub`, from CleanYourTV's `addons/tv-hub`) with dhanytv's HLS-only playlist
  `https://raw.githubusercontent.com/dhasap/dhanytv/main/dhanytv-ott.m3u`; its header names dhanytv's XMLTV
  guide, so the guide comes with it. TV Hub plays HLS only (no DASH, no DRM), hence the OTT variant. Many
  entries are unofficial restreams; only watch what you are allowed to.
- **CleanYourTV add-ons** (from CleanYourTV's `addons/`, installed 2026-12-03): Sleep Timer
  (`io.github.luyzfernando08.sleeptimer`), Quiet Hours (`io.github.maxhayim.quiethours`), Bluetooth Connect
  (`com.gathin.btconnect`), Ad Blocking (`io.github.maxhayim.adblocking`), Smart Home
  (`io.github.maxhayim.smarthome`) and Releases (`dev.mpauwels.releases`). Ad Blocking, Smart Home and Releases
  are installed unconfigured (no server on this network) and open their own setup screen. To set them up later:
  Ad Blocking: open the app, or `addons/ad-blocking/install.sh <json>` with
  `{"kind": "adguard"|"pihole", "url": ...}`; it needs a Pi-hole or AdGuard Home on the LAN and does not work
  with the public AdGuard DNS below. Smart Home: `addons/smart-home/install.sh <json>` with
  `{"url": ..., "token": ...}`. Releases: `addons/releases/setup.sh` with a `servers.json` made from
  `servers.example.json`. Keep those JSON files out of this repo.
- **Second accessibility service:** Sleep Timer adds `SleepService` next to the launcher's `InputKeyService`
  in `enabled_accessibility_services`; it only puts the stick to standby when the timer runs out.
- **Screensaver:** the launcher's clock (`ClockDream`); Google's ambient screensaver is disabled.
- **DNS:** AdGuard Private DNS (`dns.adguard-dns.com`), blocks ads and trackers in most apps, not YouTube ads.
- **Kept on purpose:** YouTube, Netflix and its sign-in helper (`com.netflix.tokenmanager`), Xiaomi TV+
  (`com.mitv.tvhome.mitvplus`, re-enabled 2026-12-03), Google Assistant, Chromecast, Miracast / Mi screen
  share / Mi Connect, the phone remote, firmware updates, Play Store and Play Services, and all apps you
  installed yourself.
- **Disabled:** 25 packages, listed with reasons in `debloat.txt` here.
- **ADB is left on** (USB debugging, port 5555), at the owner's request. `ro.adb.secure` is `1`, so a new
  computer still needs the on-screen "Allow" prompt, but switch debugging off when you don't need it.

## Rebuild or reinstall

```bash
TV_HOST=<stick ip> devices/xiaomi-tv-stick-4k-2nd-gen/build-and-install.sh            # launcher + theme + apps
TV_HOST=<stick ip> devices/xiaomi-tv-stick-4k-2nd-gen/build-and-install.sh launcher   # launcher + theme only
TV_HOST=<stick ip> tools/theme.sh devices/xiaomi-tv-stick-4k-2nd-gen/theme            # theme only, no rebuild
```

TV Hub lives in the CleanYourTV checkout. Build it with Docker (no JDK needed) and install:

```bash
cd ~/cleanyourtv && tools/docker-build.sh addons/tv-hub assembleDebug
TV_HOST=<stick ip> tools/venv/bin/python -I tools/b64push.py addons/tv-hub/app/build/outputs/apk/debug/app-debug.apk /data/local/tmp/addon.apk
TV_HOST=<stick ip> tools/venv/bin/python -I tools/tv.py 'pm install -r /data/local/tmp/addon.apk; rm -f /data/local/tmp/addon.apk'
```

The debug key differs between machines; an update built elsewhere needs `pm uninstall io.github.maxhayim.tvhub`
first, and its sources are then added again (Sources > Add a source > M3U playlist).

The add-ons also live in the CleanYourTV checkout and build natively with JDK 17 and SDK 34. Sleep Timer and
Releases need a `local.properties` with `sdk.dir=<sdk path>` first. As installed on 2026-12-03:

```bash
cd ~/cleanyourtv
export TV_HOST=<stick ip> JAVA_HOME=$HOME/android-build/jdk ANDROID_HOME=$HOME/android-build/sdk
export PATH=$JAVA_HOME/bin:$PATH
addons/sleep-timer/build-and-install.sh
addons/quiet-hours/install.sh
addons/bluetooth-connect/install.sh
addons/ad-blocking/install.sh          # add a config JSON to set the server
addons/smart-home/install.sh           # add a config JSON to set Home Assistant
(cd addons/releases && ./gradlew assembleRelease -q --console=plain)
tools/venv/bin/python -I tools/b64push.py addons/releases/app/build/outputs/apk/release/app-release.apk /data/local/tmp/addon.apk
tools/venv/bin/python -I tools/tv.py 'pm install -r /data/local/tmp/addon.apk; rm -f /data/local/tmp/addon.apk'
```

They are signed with this machine's debug key; an update built elsewhere needs `pm uninstall <package>` first.

## Undo everything

With ADB on:

```bash
TV_HOST=<stick ip> devices/xiaomi-tv-stick-4k-2nd-gen/restore.sh                # re-enable all, stock Home, DNS and screensaver back
TV_HOST=<stick ip> devices/xiaomi-tv-stick-4k-2nd-gen/restore.sh --remove-apps  # same, and uninstall the sideloaded launchers and apps
```

Then restart the stick.

## Re-enable a single app

Without a computer: Settings > Apps > See all apps > Show system apps > pick the app > **Enable**.
With ADB, one package per command:

```bash
TV_HOST=<stick ip> tools/venv/bin/python tools/tv.py 'pm enable com.amazon.amazonvideo.livingroom'
```

**Re-pairing the remote** needs the setup wizard. Order matters, one package per command:

1. `pm enable com.google.android.apps.tv.launcherx` (stock launcher first)
2. `pm enable com.google.android.tungsten.setupwraith`, then pair the remote
3. `pm disable-user --user 0 com.google.android.tungsten.setupwraith` (setup wizard first)
4. `pm disable-user --user 0 com.google.android.apps.tv.launcherx`, then
   `cmd package set-home-activity --user 0 com.majnioui.cleanxiaomitv/com.gathin.tvhome.MainActivity`

Never reboot with launcherx off and setupwraith on: its RecoveryActivity becomes Home, and on a MiTV-MOEU0 that
state ended in a factory reset (CleanYourTV #3578).

## Change the dock, the remote buttons or the switches

Edit `theme/config.json` here (`dock_apps` left to right, `app_keys` as `"KEYCODE_NAME:package"`,
`home_prayer` / `dream_prayer` / `dream_athkar`), then push it:
`TV_HOST=<stick ip> tools/theme.sh devices/xiaomi-tv-stick-4k-2nd-gen/theme`. Keys are in `themes/README.md`.
Find a button's keycode with `tools/tv.py 'getevent -lt'` and a press. Installed package names:
`tools/tv.py 'pm list packages -3'`.

## Change the city

`weather_latitude`, `weather_longitude`, `weather_place` in the launcher's `config.xml` (Bandung, picked by
geo-IP on 2026-12-03; one service said Cimahi next door), or the same keys in `theme/config.json` without a
rebuild. The Weather card's own city: `latitude`, `longitude`, `place` in
`modules/weather/src/main/res/values/config.xml`, or its **Change city** button on the TV.

## AdGuard DNS

Turn it off: `tools/tv.py 'settings put global private_dns_mode opportunistic'`, or Settings > Network &
Internet > Private DNS > Automatic.

## Notes from this stick

- **Nothing was disabled by the firmware** before the cleanup (`pm list packages -d` was empty), unlike the
  units in CleanYourTV's example list: Netflix, Prime Video, YouTube Music and TalkBack were all enabled.
- **The only saved Wi-Fi network belonged to the setup wizard** (`cname=com.google.android.tungsten.setupwraith`,
  network ID 0), so disabling setupwraith would have deleted it and taken ADB with it. It was forgotten and
  re-joined in Settings first; the new entry (network ID 1) belongs to `android.uid.system:1000`. Check before
  touching setupwraith: `tools/tv.py "dumpsys wifi" | grep -o 'cname=[^ ]*'`.
- **Order used for Home:** setupwraith disabled while launcherx still owned Home, then the new launcher
  installed (which disables launcherx and sets Home), so RecoveryActivity never had a turn.
- **Remote buttons** send KEYCODE_BUTTON_3 (YouTube), BUTTON_6 (Netflix) and BUTTON_7 (Prime Video)
  (`Vendor_2717_Product_32b9.kl`); with launcherx off they do nothing unless the key helper maps them.
- **Volume:** holding Volume Up did nothing on the stick even before the key helper; the volume buttons likely
  drive the TV over IR or HDMI-CEC, as on the Box S.
- **The stick dozes:** after a while idle, port 5555 answers "No route to host" until the stick wakes (a ping or
  a remote press brings it back).
- **Leave alone:** `com.xiaomi.android.tvsetup.partnercustomizer`, `mitv.service`, `com.droidlogic*`.
