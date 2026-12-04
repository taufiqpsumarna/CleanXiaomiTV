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

## Device

| | |
|---|---|
| Model | Xiaomi TV Stick 4K 2nd gen, `MiTV-AFMU1` (device `twilight`) |
| SoC | Amlogic S905X5M (platform `s7d`), 4 × ARMv8 cores; apps run 32-bit (`armeabi-v7a`) |
| GPU | OpenGL ES 3.2 |
| RAM | 2 GB (1.9 GB usable) |
| Storage | 8 GB eMMC, about 4 GB for apps (`/data`) |
| OS | Google TV, Android 14 (SDK 34), firmware `UKG3.250826.001.V816.0.12.0.UZFAATK`, security patch 2026-09-01 |
| Output | HDMI, 1080p at 60 Hz on a 1080p monitor (up to 4K/60 on a 4K screen), UI density 320 dpi |

## Display settings

Display & Sound on the stick, checked 2026-12-03:

- **Resolution** 1080p (60 Hz), saved as the preferred mode; **Match content frame rate** Never, so it stays at
  60 Hz for video too.
- **Color format** RGB 12-bit (Dynamic range and color format).
- **AISR** (Amlogic AI super resolution, upscales lower-resolution video) **on**, turned on 2026-12-03. It is
  kept by the firmware's own service, not in Android settings; once it was found off again 20 minutes later, so
  check it after a firmware update or if video looks softer.
- **Picture color mode: Use sRGB** on (Developer options). This display reports only its native color mode to
  Android (`dumpsys SurfaceFlinger`: `ColorMode::NATIVE` is the only mode), so the switch has no visible effect
  on this monitor; it applies on a screen that offers an sRGB mode.

## Our stack

| Part | What it does |
|---|---|
| [Material TV Launcher](https://github.com/0xRampey/material-tv-launcher), patched (`patches/material-tv-launcher/`) | Home: clock in the system's 12/24-hour format, weather with air quality, UV and humidity, a fixed six-app dock, Now Playing with controls and synced lyrics, All apps, the screensaver |
| [Open-Meteo](https://open-meteo.com) + ipwho.is | Weather and air quality for the place found from the network's IP; no account or key |
| [LRCLIB](https://lrclib.net) | Synced lyrics on Home and in the screensaver; no account or key |
| [CleanYourTV](https://github.com/Gathin23/cleanyourtv)'s key helper (`InputKeyService`), patched (`patches/cleanyourtv/`) | Remote buttons: YouTube, Netflix, Prime Video → Vidio, Xiaomi TV+, APPS → All apps, hold Home → mute |
| Sleep Timer, Quiet Hours, Bluetooth Connect | CleanYourTV add-ons; Sleep Timer puts the stick to standby when its timer runs out |
| TV Hub | Live TV from an HLS playlist with its guide |
| AdGuard DNS | Ad and tracker blocking, encrypted when it can be |
| Debloat (`debloat.txt`) | 25 Xiaomi and Google packages disabled, not uninstalled |
| Performance | Daily apps precompiled, video apps limited in the background, still Home and screensaver backgrounds, location scans off; memory left to Android (see Performance benchmarks) |

## Performance benchmarks (stock vs. optimized)

Same stick, same evening (2026-12-03, 23:48 to 00:13), same protocol for both columns: send Home, settle 10
minutes at Home, then measure. **Stock** is the firmware's runtime state: Google TV launcher as Home, the 25
debloated Xiaomi/Google packages enabled again (not the setup wizard), app compilation reset, Wi-Fi/BLE
background scans on, no background limits. This setup's own apps stayed installed and its accessibility
services stayed on, so the stock column is close to, but not exactly, a fresh box. **Optimized** is this setup
as it is now. Uptime at the measurement: 4 h 30 min (stock), 4 h 43 min (optimized). Script `stockbench.sh`
(kept outside this repo), results in `~/cleanyourtv/backup-afmu1/bench-20261203-2347.txt`.

| Metric | Stock (out of the box) | Optimized (this setup) | Change |
|---|---|---|---|
| Free RAM at idle (`dumpsys meminfo`) | 573 MB | 570 MB | −3 MB (−0.6%), about equal |
| ZRAM used (physical / swapped) | 104 / 437 MB | 135 / 512 MB | +30% / +17% |
| Cached background processes | 7 | 12 | +5 |
| Home idle CPU: system idle of 400% (`top`) | 374% | 370% | −4 points |
| Home navigation, 3 right + 3 left (frames; p50 / p90; janky) | 93; 10 / 22 ms; 7.5% | 108; 13 / 20 ms; 3.7% | p50 +3 ms, p90 −2 ms; janky −3.8 points |
| Home return latency (`am start -W` TotalTime, median of 3) | 138 ms | 67 ms | −71 ms (−51%) |
| Cold start Netflix (run 1; run 2 in brackets) | 1,002 ms (638) | 913 ms (631) | −89 ms (−9%) |
| Cold start YouTube (run 1; run 2 in brackets) | 1,242 ms (688) | 872 ms (556) | −370 ms (−30%) |
| Cold start Spotify (run 1; run 2 in brackets) | 1,193 ms (658) | 1,069 ms (642) | −124 ms (−10%) |

Notes:

- **Free RAM did not go up.** Android counts cached processes in Free RAM, and the optimized stick kept more of
  them (12 vs 7) because nothing caps them; that is what "leave memory to Android" means. More cached
  processes also means more in ZRAM.
- **Idle CPU:** neither launcher nor surfaceflinger was among the 5 busiest processes in either phase (each
  under 1.5%). Before the launcher's still-backdrop change the same day, the animated Material backdrop
  cost about 32% CPU in the launcher plus 26% in surfaceflinger at idle (measured at 23:30, uptime 4:02);
  that is why the backgrounds are still now.
- **Frames:** `dumpsys gfxinfo` of each Home app while moving focus 3 right and 3 left. Janky is the
  deadline count; the legacy count was 24.7% (stock) and 7.4% (optimized).
- **Home return:** from Settings back to Home; in both phases Home's task was already running and was brought
  to the front. Individual runs: 241 / 138 / 111 ms (stock), 76 / 67 / 62 ms (optimized).
- **Cold start:** `am force-stop`, then `am start -W`. The table uses the first run; the second run right
  after it is faster in both phases (shared libraries already in the page cache), so it says less about
  compilation.

## What is on the stick now

- **Home screen:** [Material TV Launcher](https://github.com/0xRampey/material-tv-launcher) v0.1.5
  (`com.rampey.materialtv`, since 2026-12-03): a dock of six apps, colours from the focused app, Now Playing,
  an All apps page. Built from `~/material-tv-launcher`, branch `afmu1-apps-key`, with local patches:
  - the action `com.rampey.materialtv.action.SHOW_APPS` opens All apps (for the remote's APPS button);
  - the **Ask** tab opens Google Assistant (`ACTION_ASSIST`) while no Gemini key is set; Gemini voice is off and
    the remote's Assistant button stays Google Assistant (`voice_interaction_service` is katniss);
  - **fixed dock order** from `dock.txt` in the app's files folder, one package per line (apps not listed fill
    the rest by use): Netflix, YouTube, Vidio, Xiaomi TV+, TV Hub, Spotify. Change it with
    `tools/tv.py 'printf "%s\n" com.netflix.ninja ... > /sdcard/Android/data/com.rampey.materialtv/files/dock.txt'`,
    then press Home;
  - **Now Playing** appears while a music app (Spotify, YouTube Music, ...) plays, stays one minute after a
    pause, then fades away (at once when the app ends its session). Previous, Play/Pause, Next (Up from the dock lands on Play/Pause,
    Back returns to the dock);
  - **synced lyrics** under the song in the Now Playing card, from [LRCLIB](https://lrclib.net) (free, no key):
    only the title, artist, album and length are sent, once per song; a song LRCLIB doesn't know shows none;
  - **clock** in the system's 12/24-hour choice (Settings > System > Date & time), changing on the minute with
    a short cross-slide;
  - **weather under the date** from [Open-Meteo](https://open-meteo.com) (free, no key), refreshed every 30
    minutes: temperature, air quality (US AQI, icon in the EPA colour) with UV index (WHO colour) and humidity
    under it, then place, condition and the next rain within 12 hours. The place is **detected automatically**
    from the network's public IP (ipwho.is, once per launcher start; it shows Bandung here). To pin a place, put
    `latitude,longitude,name` (e.g. `-6.9175,107.6191,Bandung`) in `weather.txt` in the app's files folder;
  - **dock** tiles show only their artwork: no names under them and no playing equaliser;
  - **All apps** leaves out other home screens' own entries, so CleanYourTV's "Home" is not listed;
  - sizes and focus from Google's [TV design guide](https://developer.android.com/design/ui/tv): TV type scale
    (title 18, body 14), icon buttons 40/56dp scaling 1.1× on focus with one bright fill at a time, the card 7
    of the 12 grid columns (484dp), 48dp side margins.
  Signed with this machine's debug key, so an official release needs `pm uninstall com.rampey.materialtv` first.
  A theme push (`tools/theme.sh`) brings the cinematic launcher to the front once; press Home to get back.
  Installed without its `HomeKeyService` (CleanYourTV's key helper owns the Home button, see below); set as Home
  with `cmd package set-home-activity --user 0 com.rampey.materialtv/.HomeActivity`, plus notification access
  (`cmd notification allow_listener com.rampey.materialtv/com.rampey.materialtv.MediaListener`) and usage access
  (`cmd appops set com.rampey.materialtv GET_USAGE_STATS allow`). Rebuild:
  `cd ~/material-tv-launcher && ANDROID_HOME=~/android-build/sdk JAVA_HOME=~/android-build/jdk ./build.sh`,
  push `build/material-tv-launcher.apk` with `tools/b64push.py` and `pm install -r`.
  CleanYourTV's cinematic launcher (`com.gathin.tvhome`) stays installed, not as Home: its key helper does the
  remote buttons. It can't be taken off the Home list over ADB ("Shell cannot change component state"), and
  uninstalling it would lose the remote buttons, so Material only hides it from All apps. Back to it:
  `cmd package set-home-activity --user 0 com.gathin.tvhome/.MainActivity`. To
  reinstall it, from a CleanYourTV checkout: set `latitude` -6.9175 and `longitude` 107.6191 in
  `launcher/app/src/main/res/values/config.xml`, then `tools/docker-build.sh && SKIP_BUILD=1 INPUT_KEY_SERVICE=1
  STOCK_LAUNCHER=com.majnioui.cleanxiaomitv launcher/build-and-install.sh` (it makes itself Home again) and
  `tools/theme.sh <this folder>/cleanyourtv-theme`. This repo's launcher is installed but disabled.
- **Remote buttons** (CleanYourTV's key helper, `com.gathin.tvhome/.InputKeyService`): YouTube opens YouTube,
  Netflix opens Netflix, **Prime Video opens Vidio**, **Xiaomi TV+ opens Xiaomi TV+** (KEYCODE_BUTTON_5),
  **APPS opens Material's All apps** (KEYCODE_ALL_APPS, scancode 216: the firmware itself only sends ALL_APPS to
  its Settings app, which ignores it), a Home tap goes Home, and **holding Home for half a second mutes /
  unmutes**. Set in `cleanyourtv-theme/config.json` → `app_keys` (`"hold:KEYCODE_HOME:mute"`). A hold can be
  longer with `@<ms>` (`"...:mute@3000"`): a CleanYourTV patch, commit `6789c3b8` in `~/cleanyourtv`, not
  upstream. **Power can't be remapped:** the system handles it before any accessibility service sees it
  (holding it puts the stick to sleep), so a Power-hold shortcut to Sleep Timer is not possible without root.
- **Refresh rate stays at 60 Hz:** Display & Sound > Match content frame rate is **Never**
  (`settings put secure match_content_frame_rate 0`, was 2 "Always"), so video no longer switches the output to
  24/25/50 Hz. The resolution choice (1080p60 now) is untouched.
- **Cards:** Weather from `modules/`. Channels, WeTV, Vision+ and Disney+ were uninstalled on 2026-12-03 (live TV
  is in TV Hub).
- **TV Hub** (`io.github.maxhayim.tvhub`, from CleanYourTV's `addons/tv-hub`) with dhanytv's HLS-only playlist
  `https://raw.githubusercontent.com/dhasap/dhanytv/main/dhanytv-ott.m3u`; its header names dhanytv's XMLTV
  guide, so the guide comes with it. TV Hub plays HLS only (no DASH, no DRM), hence the OTT variant. Many
  entries are unofficial restreams; only watch what you are allowed to.
- **CleanYourTV add-ons** (from CleanYourTV's `addons/`, installed 2026-12-03): Sleep Timer
  (`io.github.luyzfernando08.sleeptimer`), Quiet Hours (`io.github.maxhayim.quiethours`) and Bluetooth Connect
  (`com.gathin.btconnect`). Ad Blocking (`io.github.maxhayim.adblocking`), Smart Home
  (`io.github.maxhayim.smarthome`) and Releases (`dev.mpauwels.releases`) were uninstalled on 2026-12-03: they
  were never configured (no server on this network). To add them back: Ad Blocking:
  `addons/ad-blocking/install.sh <json>` with `{"kind": "adguard"|"pihole", "url": ...}`; it needs a Pi-hole or
  AdGuard Home on the LAN and does not work with the public AdGuard DNS below. Smart Home:
  `addons/smart-home/install.sh <json>` with `{"url": ..., "token": ...}`. Releases: the build, push and
  `pm install` lines under "Rebuild or reinstall", then `addons/releases/setup.sh` with a `servers.json` made
  from `servers.example.json`. Keep those JSON files out of this repo.
- **Second accessibility service:** Sleep Timer adds `SleepService` next to the launcher's `InputKeyService`
  in `enabled_accessibility_services`; it only puts the stick to standby when the timer runs out.
- **Screensaver:** Material's (`settings put secure screensaver_components com.rampey.materialtv/.Screensaver`,
  since 2026-12-03): with nothing playing, the clock, date and weather centred; while music plays, the clock
  (bold while lyrics show), date and weather move top left and the song and its synced lyrics show large. The
  generated wallpaper is still (not animated) and sits under a dark veil. CleanYourTV's `ClockDream` is no
  longer used; Google's ambient screensaver is disabled.
- **DNS:** AdGuard DNS, encrypted (DNS-over-TLS) when it can be, plain AdGuard DNS when it can't. "My Home" uses
  a static IP (192.168.1.13/24, gateway 192.168.1.1) with DNS 1 `94.140.14.14` and DNS 2 `94.140.15.15`, and
  Private DNS is **Automatic**, so Android encrypts to those two servers and falls back to plain DNS on them.
  It blocks ads and trackers in most apps, not YouTube ads. Set 2026-12-03, replacing Private DNS hostname
  mode (`dns.adguard-dns.com`), which has no fallback: when AdGuard can't be reached, nothing resolves.
  Cloudflare (1.1.1.1) or Google (8.8.8.8) can't be a fallback behind AdGuard: with encrypted DNS, Android
  14 sends queries to whichever server already has a connection open, not in DNS 1 / DNS 2 order. With
  `94.140.14.14` + `1.1.1.1` set, `doubleclick.net` came back unblocked from Cloudflare.
- **Performance** (2026-12-03):
  - Apps were precompiled with `pm bg-dexopt-job`. Before that every app ran in `verify` mode (no AOT code):
    the stick is never idle long enough for Android's nightly compile job. Afterwards Home, YouTube, Netflix,
    Vidio, Spotify and Xiaomi TV+ were all `speed-profile`, so none needed `pm compile -m speed -f`. Re-run it
    after many app updates or a firmware update. It outlasts `tv.py`'s 120 s limit, so start it detached and
    wait for `__DEXOPT_DONE__` in the log (about 3 minutes here):
    `tools/tv.py 'setsid nohup sh -c "pm bg-dexopt-job > /data/local/tmp/dexopt.log 2>&1; echo __DEXOPT_DONE__ >> /data/local/tmp/dexopt.log" >/dev/null 2>&1 &'`,
    then `tools/tv.py 'tail -n 3 /data/local/tmp/dexopt.log'` and remove the log.
  - Launcher animations are off in `cleanyourtv-theme/config.json` (`"animations": false`). It also sets
    `"dock_opacity": 50`, because a theme push resets that on-TV choice.
  - Memory is left to Android: no RAM cleaners, app killers or process limits. Background processes: Android
    default (32 cached); a lower limit only causes cold starts.
  - Measured numbers: [Performance benchmarks](#performance-benchmarks-stock-vs-optimized) above. An earlier
    before/after table from 2026-12-03 was taken with CleanYourTV's launcher and no longer describes the stick.
- **Kept on purpose:** YouTube, Netflix and its sign-in helper (`com.netflix.tokenmanager`), Xiaomi TV+
  (`com.mitv.tvhome.mitvplus`, re-enabled 2026-12-03), Google Assistant, Chromecast, Miracast / Mi screen
  share / Mi Connect, the phone remote, firmware updates, Play Store and Play Services, and all apps you
  installed yourself.
- **Disabled:** 25 packages, listed with reasons in `debloat.txt` here.
- **ADB is left on** (USB debugging, port 5555), at the owner's request. `ro.adb.secure` is `1`, so a new
  computer still needs the on-screen "Allow" prompt, but switch debugging off when you don't need it.

## Screenshots

Home while Spotify plays: clock, date and weather (air quality over UV and humidity), the Now Playing card with
controls and synced lyrics, and the dock with Netflix selected; the still background takes its colour from the
selected app:

![Home screen](docs/home.png)

A selected dock tile: 1.1× zoom and an outline; no name or playing mark under the tiles:

![Selected dock tile](docs/focus.png)

The Apps page (the remote's APPS button), without CleanYourTV's "Home":

![Apps page](docs/apps.png)

The screensaver with nothing playing: the clock, date and weather centred over the dimmed still wallpaper:

![Screensaver](docs/screensaver.png)

The screensaver while music plays: bold clock, date and weather top left, the song and its lyrics large:

![Screensaver with lyrics](docs/screensaver-lyrics.png)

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

Ad Blocking, Smart Home and Releases are not on the stick now; run their lines only to bring them back.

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

## Patches to upstream apps

`patches/` holds this stick's changes as `git format-patch` files:

- `material-tv-launcher/`: the APPS button, Ask fallback, Now Playing lyrics and controls, pinned dock order,
  security fixes, clean tile focus, still backgrounds and the centred screensaver clock. Apply on
  0xRampey/material-tv-launcher `9d61f6f` with `git am`.
- `cleanyourtv/`: the `@<ms>` hold length for `hold:` remote keys. Apply on Gathin23/cleanyourtv `b3ba652`.

## AdGuard DNS

Check it: `tools/tv.py 'ping -c1 doubleclick.net'` answers `127.0.0.1` (AdGuard's block) while it is on.
Turn it off: Settings > Network & Internet > My Home > IP settings > **DHCP** (the router's DNS again).
Private DNS stays Automatic. `devices/xiaomi-tv-stick-4k-2nd-gen/build-and-install.sh` leaves DNS alone
(`PRIVATE_DNS=off`), so a rebuild does not put hostname mode back.

## Offline voice typing

Checked 2026-12-04. Voice typing in a text field goes through Google's speech service
(`com.google.android.tts`, `GoogleTTSRecognitionService`), the system's speech recognizer; Gboard TV's mic uses
it (hold the remote's mic key while a text field has focus). The remote's **Assistant** button is something
else: it opens Google Assistant (`katniss`), which works online only.

**Download an offline language pack:**
`tools/tv.py 'am start -a com.google.recognition.action.DOWNLOAD_LANGUAGE --es android.speech.extra.LANGUAGE en-US'`
(or `id-ID`). A "Download ... update" dialog opens: press D-pad **Right** twice to focus **Download**, then **OK**.
The dialog shows up even when the pack is already there; `logcat` then has `LPRequestClient` saying "already
installed". The language-pack settings screen (`SettingsActivity`) is not exported, so ADB cannot open it.
Installed now: **en-US** v3072 (about 62 MB) and **id-ID** v3059 (about 38 MB).

- **English works offline.** With the internet cut, the online request failed (`GRPC_ERROR 14`, `onFallback`)
  and the offline en-US pack (SODA) produced the text.
- **Indonesian works online only.** Gboard has Indonesian added (Gboard Settings > Languages; turn off **Use
  system languages** first). The globe key, 4th on the bottom row, switches languages; in Indonesian the hint
  reads "Tekan lama 🎤 untuk berbicara". Gboard asks for the old locale code `in`, the speech service logs
  "Returning no LP, as MDD does not support locale: id" and falls back to online recognition, so the installed
  id-ID pack is never used. No ADB fix is known. Offline Indonesian would need a different recognizer (for
  example Whisper through sherpa-onnx); that has not been done.
- **`android.speech.action.RECOGNIZE_SPEECH` can't be tested with `am start`**: the caller has to use
  `startActivityForResult`.
- **Testing without internet:** point Private DNS at a name that doesn't exist, which keeps ADB on the local
  network:
  `tools/tv.py 'settings put global private_dns_specifier offline.invalid; settings put global private_dns_mode hostname'`.
  Connections that are already open stay up, so a result can still come from online; check `logcat` for the
  fallback. Undo with `settings put global private_dns_mode opportunistic` and put the previous
  `private_dns_specifier` back (read it first with `settings get global private_dns_specifier`).
- **Current state:** Private DNS is back to Automatic; the speech recognizer was not changed.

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
- **Volume:** the stick drives an AOC monitor (no IR receiver, no HDMI-CEC volume) whose audio jack feeds the
  speakers, so the stick's own HDMI volume is the only one there is. The remote's Volume buttons failed because
  an infrared code was saved in the remote: Volume then goes out as infrared and never reaches the stick.
  Fixed 2026-12-03 in Settings > Remotes & Accessories > Set up remote buttons > **Reset** > **Clear**; since
  then Volume arrives as `KEY_VOLUMEUP` / `KEY_VOLUMEDOWN` over Bluetooth and changes the stick's volume.
  **Don't run "Set up remote buttons" again**: it reads "AOC" from the monitor's EDID and loads AOC's
  infrared code into the remote with no confirmation, which breaks Volume again (clear it the same way).
- **The stick dozes:** after a while idle, port 5555 answers "No route to host" until the stick wakes (a ping or
  a remote press brings it back).
- **Leave alone:** `com.xiaomi.android.tvsetup.partnercustomizer`, `mitv.service`, `com.droidlogic*`.
