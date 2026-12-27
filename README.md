# AegisNet 🛡️

[![Downloads](https://img.shields.io/github/downloads/vannt-dev/aegis-net/total)](https://github.com/vannt-dev/aegis-net/releases)
[![Official vannt-dev build](https://vannt-dev.github.io/badges/official.svg)](https://vannt-dev.github.io/official.html)

**AegisNet** is a high-performance, cross-platform system-wide DNS Privacy Guard & Ad-Blocking Mobile Application for **Android** (iOS in progress), built with **Flutter** and powered by a high-speed **Rust Core Engine**.

---

Official builds are listed at [vannt-dev.github.io/official.html](https://vannt-dev.github.io/official.html);
anything else is not published by vannt-dev.
The APK signing certificate fingerprints are listed there too.

## 📐 Architecture Overview

How a DNS query is handled on Android; see [Platform Status](#-platform-status) for iOS, desktop and web.

```mermaid
flowchart LR
  lists["Blocklists<br/>Hosts, EasyList,<br/>AdGuard"]
  yours["Your rules<br/>allow, block,<br/>custom hosts,<br/>quiet hours,<br/>SafeSearch"]
  apps["Apps on<br/>the device"]
  ui["Flutter app<br/>Dashboard, Rules,<br/>Logs, Analytics,<br/>Settings"]
  vpn["Local VPN<br/>on Android<br/>DNS traffic only"]
  upstream["Your DNS provider<br/>DoH, DoT or DoQ"]
  core["Rust Core Engine<br/>aegis-core<br/>(private)"]

  lists -->|"downloaded,<br/>kept in sync"| ui
  yours --> ui
  apps <-->|"DNS queries<br/>and answers"| vpn
  ui -->|"rules,<br/>settings"| core
  core -.->|"stats,<br/>query log"| ui
  vpn <-->|"answered<br/>or blocked"| core
  upstream <-->|"allowed<br/>queries"| core
```

---

## ⚡ Key Features

- **🚀 Sub-Millisecond DNS Filtering**: A Rust engine that reads Hosts files, EasyList DNS and AdGuard domain rules. A rule for a domain covers its subdomains too.
- **⚡ DNS Cache**: Answers already seen are served from memory until they expire, for low latency.
- **🗺️ Local DNS Mapping & Custom Hosts**: Define custom internal DNS host overrides (`domain` -> `IP`, e.g. `myrouter.local` -> `192.168.1.1`) with real-time UI control.
- **⏰ Scheduled Quiet Hours (Parental Controls)**: Automatic category filter activation during configured quiet hours (e.g. 22:00 - 06:00).
- **🚫 Block services**: Block TikTok, YouTube, Instagram and Threads, Snapchat, X, Discord, Reddit, Twitch, Netflix or Roblox as a whole, in the app and in the browser, and give each one a time of day when it is allowed (e.g. Roblox from 17:00 to 19:00). It follows the clock with the app closed too; allowing more than before asks for the PIN when the app lock is on. See [what it cannot do](#block-services-what-it-cannot-do).
- **🔒 Enforced SafeSearch**: Exact-host SafeSearch rewriting for Google, Bing & DuckDuckGo (unrelated subdomains such as `mail.google.com` are never touched).
- **📺 YouTube Restricted Mode (optional)**: Moderate or Strict, in the browser and the YouTube app, for everyone on the device. Off by default; lowering it asks for the PIN when the app lock is on.
- **🌐 DNS-over-HTTPS, DNS-over-TLS & DNS-over-QUIC**: Encrypted upstream over DoH (RFC 8484, `application/dns-message`), DoT (RFC 7858, port 853) or DoQ (RFC 9250, UDP port 853). The built-in providers (Cloudflare, Google, AdGuard, Quad9) use DoH with IP-literal endpoints to avoid resolver bootstrap loops; a custom resolver can be an `https://` URL, a `tls://host[:port][#name]` target or a `quic://host[:port][#name]` target, where `#name` is the certificate name to verify when the host is an address.
- **💻 Desktop (experimental)**: Windows, macOS and Linux builds include a local DNS resolver (`DesktopDnsProxy`) to point the operating system at. It needs an engine library built by hand; see the platform table.
- **🔌 Always-on VPN & Quick Settings tile (Android)**: Choose AegisNet as Android's Always-on VPN to protect from boot, or switch protection from the Quick Settings tile. A tunnel started this way, with the app closed, filters with your lists and settings.
- **🔐 App lock (PIN)**: An optional 4-6 digit PIN, asked when the app opens or comes back after 30 seconds away, and before anything that weakens protection: turning it off or pausing it, allowing a domain, switching off a filter, letting an app skip the VPN, or restoring a backup. Only a salted PBKDF2 hash of the PIN is stored, and wrong tries are slowed down. With the lock on, the Quick Settings tile opens the app instead of turning protection off. Android's own VPN settings can still disconnect any VPN.
- **⏸️ Pause protection**: Pause filtering for 5 minutes, 15 minutes or an hour. On Android it comes back on time even if the app has been closed, and the notification shows when. The notification also has a **Pause 5 min** button, counts down the time left and offers **Resume**.
- **📄 Import a blocklist file (Android)**: Add a hosts file or a one-domain-per-line list from the phone's storage. Lines are checked and repeats dropped; the list blocks at once and is kept on the phone next to the downloaded ones.
- **🤖 Automation apps (optional, Android)**: Let Tasker, MacroDroid, Automate or a similar app turn protection on or off, pause it for 1 to 60 minutes and read its status, through broadcast intents. Commands are taken only while **Allow automation apps** is on in Settings (off by default) and only from apps on your **Allowed apps** list (empty by default). Android tells AegisNet which app sent a command only from Android 14 and only when that app shares it; an app that merely names itself can only turn protection on. The settings card has a copyable intent reference; see the user guide. With the app lock on, automation can only turn protection on.
- **🧩 Home-screen widget (Android)**: Shows whether protection is on, paused or off, and how much was blocked today; tap it to switch protection like the Quick Settings tile.
- **⏱️ DNS Latency Benchmark**: Interactive built-in benchmark tool to test and automatically select the fastest upstream DNS provider.
- **📱 System-Wide Protection**: Intercepts OS-level DNS traffic via local split-tunnel VPN (`VpnService` on Android; the iOS `NEPacketTunnelProvider` is not finished) without routing web traffic to remote servers.
- **📊 Real-time Dashboard & Analytics**: Interactive traffic graphs, query counters, ad-block stats, bandwidth savings, and detailed category analytics, plus a history of queries, blocks and the most-blocked domains that survives restarts (Android). Keep it for 30 days, 7 days or today only, keep no domain names at all, or delete it at any time.
- **📲 New apps (optional, Android)**: Choose what happens to an app installed while protection is on: filter it as before (the default), leave it out of the VPN, or block its lookups (Android 10+). Leaving out and blocking always come with a notification whose buttons change the choice. Only apps with a launcher icon are seen.
- **🚫 Block an app (Android 10+)**: Refuse every DNS lookup a chosen app makes, from the Top apps list in Analytics. It stops name lookups, not connections to fixed IP addresses.
- **📱 Per-app statistics (Android 10+)**: See which apps make the most DNS queries and how many were blocked, and filter the live query log by app.
- **🛡️ Bypass protection**: DNS sent straight to public resolvers is filtered too, and their encrypted DNS is refused so apps fall back to the filter.
- **📶 Networks to protect (optional, Android)**: Filter only on Wi-Fi, only on mobile data, or on both, and leave chosen Wi-Fi networks out by name. Telling Wi-Fi from mobile data needs no permission; the Wi-Fi list asks for location access, which Android requires to read a Wi-Fi name. Off by default.
- **🔤 Look-alike domain protection (optional)**: Block every internationalized domain name (one with letters beyond plain a-z, accented ones included; `xn--` in its technical form), which phishing sites use to imitate real addresses with look-alike letters. Off by default; domains on your allow list still work.
- **📜 Live Query Log & CSV Export**: Real-time query monitoring with status filter chips (`ALL LOGS`, `BLOCKED`, `ALLOWED`), instant domain search and CSV export. Tap an entry to see why it was blocked and to allow or block that domain on the spot, or to **allow it for a while** (15 min, 1 hour or 1 day): it is blocked again on time, even if the app is closed. **Test a domain** tells whether a domain would be blocked, and why, before anything asks for it.
- **⚡ Custom Whitelist & Blacklist**: Flexible custom rule management with instant hot-reloading.
- **🔄 Background Auto-Sync**: Automatic blocklist updates and background rule synchronization.
- **🌍 4-Language i18n Support**: Full internationalization for English (EN), Vietnamese (VI), Korean (KO), and Japanese (JA).
- **🌙 Dynamic Dark/Light Theme**: Seamless theme switching with customizable app settings.

---

## 📋 Filter List Sources

The app downloads these lists when it syncs. None of them is bundled with the
app; each stays under its own licence and belongs to its maintainers. You can
switch any of them off, or add your own list by URL, on the Rules screen.

| List | Filter | On by default |
| --- | --- | --- |
| [AdGuard DNS filter](https://github.com/AdguardTeam/AdGuardSDNSFilter) | Ads | Yes |
| [StevenBlack Unified Hosts](https://github.com/StevenBlack/hosts) | Ads | Yes |
| [Peter Lowe's Ad and Tracking Server List](https://pgl.yoyo.org/adservers/) | Trackers | Yes |
| [OISD Small](https://oisd.nl/) | Ads | Yes |
| [HaGeZi Multi NORMAL](https://github.com/hagezi/dns-blocklists) | Ads | No, adds about 6 MB of memory |
| [URLhaus](https://urlhaus.abuse.ch/) by abuse.ch, via [malware-filter](https://gitlab.com/malware-filter/urlhaus-filter) | Malware | Yes |
| [StevenBlack Adult Hosts](https://github.com/StevenBlack/hosts) | Adult | No |

The HaGeZi lists are made by [HaGeZi](https://github.com/hagezi) and licensed
under [GPL-3.0](https://github.com/hagezi/dns-blocklists/blob/main/LICENSE).
The malware list is URLhaus data ([CC0](https://creativecommons.org/publicdomain/zero/1.0/))
as published by [malware-filter](https://gitlab.com/malware-filter/urlhaus-filter)
(CC0 and MIT).

The domains behind **Block services** do come with the app. They are a short
selection made by hand from
[v2fly/domain-list-community](https://github.com/v2fly/domain-list-community)
(MIT), checked against the names the services' own sites load or, for Reddit and
Roblox, the name servers behind each domain. The project's notice is in the app
under **Settings > Open source licences**.

---

## 🎯 What DNS Filtering Can and Cannot Block

AegisNet blocks by **domain name**. It sees which host a device asks for and
answers or refuses; it never looks inside the encrypted connection. That draws a
hard line around what it can do.

**Blocked effectively** — ads and trackers served from their own domains:
banners and interstitials in most free apps and games (AppLovin, Vungle, AdMob
and similar networks), analytics and telemetry endpoints, and web ads while
browsing.

**Not blocked** — ads served from the *same* domains as the content itself:

| App | Why |
|-----|-----|
| **YouTube** | Ads and video both come from `googlevideo.com`. Blocking it blocks the video too. The ad-only domains it also asks for (`googleads.g.doubleclick.net` and similar) are blocked, but they are not what plays the video ads. |
| **Facebook / Instagram** | In-feed ads arrive over the same hosts as the feed. |
| **Spotify, TikTok** | Same pattern: ad content shares the delivery infrastructure. |

This is a property of DNS filtering itself, not a gap in the rule list — no
blocklist can fix it. Removing YouTube ads specifically requires a different
approach: YouTube Premium (or Premium Lite), watching in a browser with a content
blocker such as Firefox with uBlock Origin, or an alternative client such as
NewPipe. Get any of these from their official site, F-Droid or GitHub only, and
note that YouTube's terms forbid blocking its ads.

### Block services: what it cannot do

- An app that uses its own encrypted DNS or fixed addresses can get around it,
  and so can apps and networks you left out and a Private DNS provider set in
  Android.
- A video, game or chat that is already open can go on for a while after the
  allowed time ends, and a change can take a few minutes to show.
- The times follow the device's clock, so changing the clock moves them.
- Names that other services need stay open, so signing in to Google works while
  YouTube is blocked. Facebook and Telegram are not offered: Facebook's names
  also serve "Log in with Facebook" in other apps, and Telegram connects to
  fixed addresses.
- Blocking YouTube also stops its videos inside other sites and apps. Signing
  in elsewhere with an account of a blocked service stops working too.
- During its allowed time, the filter lists do not apply to a service's own
  addresses. Your own allow list and block list always win.

---

## 📊 Platform Status

| Platform | Native DNS filtering | Notes |
|----------|:--------------------:|-------|
| **Android** | ✅ **Working (verified on emulator)** | TUN → Rust → device pipeline, DNS-only routing, DoH upstream. `libaegis_core.so` is built by a Gradle `cargo-ndk` task, or fetched already built when the engine's source is absent. |
| **iOS** | 🚧 **App shell builds in CI; filtering not wired up** | The Flutter shell compiles on a macOS runner when a PR changes the iOS project, the engine, the plugins or CI, and on every release PR into `main`. Extension provider, `NETunnelProviderManager` channel, entitlements, App Group state sharing and the Rust framework script are all in the repo, and the Rust core cross-compiles for iOS. Still missing: the `PacketTunnel` extension target is not checked into the Xcode project. `ios/add_packet_tunnel_target.rb` adds it on a Mac (and links the engine framework), and with it the app builds on a macOS runner with the extension embedded, but that build is not part of CI and nothing has been run on a device. Final assembly needs macOS/Xcode + a paid Apple Developer account — see [`ios/IOS_SETUP.md`](ios/IOS_SETUP.md). |
| **Desktop** | 🚧 **Local DNS proxy; engine not bundled (Windows/macOS/Linux)** | `DesktopDnsProxy` answers DNS on loopback (port 53, or 5300 without the rights for 53) through the engine, and the operating system has to be pointed at it by hand. The desktop builds do not build or bundle the engine library: put a hand-built `aegis_core.dll` / `libaegis_core.so` beside the app (on macOS, link it into the app). Without it the proxy cannot answer and the app runs the pure-Dart fallback. |
| **Web** | ➖ **Fallback Engine / WASM Ready** | Runs the pure-Dart fallback engine (simulation) with WASM target scaffolding for browser testing. |

> When the native engine is unavailable, the app **gracefully falls back** to a
> pure-Dart simulation engine instead of failing — useful for UI work without a
> native toolchain. See [CHANGELOG.md](CHANGELOG.md) for the full list of changes.

---

## 📂 Project Structure

```text
aegis-net/
├── android/                   # Native Android VpnService & MethodChannel
│   └── app/
│       ├── build.gradle.kts   # cargo-ndk preBuild task -> jniLibs
│       └── src/main/
│           ├── jniLibs/       # libaegis_core.so per ABI (built, git-ignored)
│           └── kotlin/com/aegisnet/app/
│               ├── AegisVpnService.kt
│               └── MainActivity.kt
├── ios/                       # Native iOS NEPacketTunnelProvider (WIP)
│   ├── PacketTunnel/           # Extension sources — not built or run on a device yet
│   │   └── PacketTunnelProvider.swift
│   ├── add_packet_tunnel_target.rb # Adds the PacketTunnel target to the Xcode project
│   └── Runner/
│       ├── AppDelegate.swift   # registers the channel from didInitializeImplicitFlutterEngine
│       ├── SceneDelegate.swift # UIScene lifecycle (Flutter 3.35+)
│       └── VpnManager.swift    # com.aegisnet/vpn MethodChannel <-> NETunnelProviderManager
├── rust/aegis_core/           # Rust engine — private submodule (vannt-dev/aegis-core)
├── lib/                       # Flutter Application (Dart)
│   ├── main.dart
│   └── src/
│       ├── bridge/            # Flutter-Rust FFI & Native VPN Channel
│       ├── i18n/              # 4-language string localization (EN, VI, KO, JA)
│       ├── providers/         # State management (VpnProvider, ThemeProvider)
│       ├── screens/           # Dashboard, Analytics, Rules, Logs, Settings
│       └── services/          # DNS Benchmark & Rule Downloader Services
├── .githooks/                 # Pre-commit & Pre-push Git hooks
├── .github/workflows/         # CI/CD workflows (Build & Test matrix)
├── pubspec.yaml
└── README.md
```

---

## 📚 Documentation & Guides

For detailed setup, building, testing, and deployment instructions, refer to the project documentation:

- 📖 **User Guide**: [USER_GUIDE.md](USER_GUIDE.md) | [USER_GUIDE_EN.md](USER_GUIDE_EN.md)
- 🛠️ **Build Guide**: [BUILD_GUIDE.md](BUILD_GUIDE.md) | [BUILD_GUIDE_EN.md](BUILD_GUIDE_EN.md)
- 🚀 **Google Play Store Deployment**: [GOOGLE_PLAY_DEPLOYMENT_GUIDE.md](GOOGLE_PLAY_DEPLOYMENT_GUIDE.md)
- 🍎 **Apple App Store Deployment**: [APP_STORE_DEPLOYMENT_GUIDE.md](APP_STORE_DEPLOYMENT_GUIDE.md)
- 🗺️ **Product Roadmap**: [ROADMAP.md](ROADMAP.md)
- 📓 **Changelog**: [CHANGELOG.md](CHANGELOG.md)
- 🍎 **iOS Packet Tunnel Setup**: [ios/IOS_SETUP.md](ios/IOS_SETUP.md)

---

## 🛠️ Getting Started (Local Development)

### Prerequisites

1. **Flutter SDK** (v3.0.0+ for Android/Web; **iOS needs 3.35+** — the iOS shell
   uses the UIScene lifecycle APIs `FlutterSceneDelegate` /
   `FlutterImplicitEngineDelegate`, which older SDKs do not have. CI builds on
   the latest stable release; the version is not pinned.)
2. **Rust Toolchain** (`rustup`, `cargo`)
3. **Google Chrome / MS Edge** (for Web local testing) or **Android Studio** / **Visual Studio 2022** (for platform native builds)

---

### 🚀 Quick Start Steps

#### Step 1: Install Flutter Dependencies
```bash
flutter pub get
```

#### Step 2: Build Rust Core Engine (Optional for Web)
> **Note**: If the native engine is not compiled, AegisNet automatically falls back to its built-in **Pure Dart Engine**, allowing UI testing without native compilation.

> **The engine's source is not in this repository.** `rust/aegis_core` is a git submodule of the private repository `vannt-dev/aegis-core`. With read access to it, fetch it with `git submodule update --init rust/aegis_core` (or clone with `--recurse-submodules`). Without access the directory stays empty, and the build uses the engine **already built**: see [Building without the engine's source](#building-without-the-engines-source) below. You can then skip the rest of this step.

```bash
cd rust/aegis_core
cargo build --release   # host build (desktop/tests)
cd ../..
```

**Android:** the native library is built automatically. The Gradle `preBuild`
task runs `cargo-ndk` and drops `libaegis_core.so` into `jniLibs` for every ABI,
so a normal `flutter build apk` / `flutter run` produces a filtering-capable
build. It requires the Rust Android targets and `cargo-ndk`:

```bash
rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android
cargo install cargo-ndk
```

If `cargo-ndk` is not on `PATH`, the task is skipped and the app runs in the
pure-Dart fallback (no crash).

> 💡 **Windows Troubleshooting (`os error 4551`)**:
> If Windows Smart App Control blocks `cargo.exe`, add an exclusion for `~/.cargo` and `~/.rustup` in **Windows Security > App & browser control**, or switch toolchain to GNU (`rustup default stable-x86_64-pc-windows-gnu`).

#### Building without the engine's source

A clone of this repository alone builds a working app. Every release from 1.6.0
on carries the engine as binaries, and the build fetches them when
`rust/aegis_core` is empty. No Rust toolchain is needed.

- **Android**: nothing to do. `flutter build apk` / `flutter run` fetches
  `aegis-engine-android.zip` (the three `libaegis_core.so` of that release's
  APK) into `android/app/src/main/jniLibs` and checks it against the published
  SHA-256. The release of this checkout's version is tried first, then the
  latest one. `-Paegis.prebuilt=false` builds without an engine instead;
  `-Paegis.engineUrl=<url>` takes the two files from another place.
- **iOS** (on a Mac): `./ios/fetch_prebuilt_engine.sh` puts
  `AegisCore.xcframework` into `ios/Frameworks`, where
  `./ios/build_rust_ios.sh` would have written it. The app shell builds
  without it too; see the platform table above for what iOS does today.
- **Desktop and Web** run the pure-Dart fallback engine, as they do with the
  source.

The binaries are the ones the release itself shipped, and they are what the
build falls back to whenever the source is missing. Without a network the build
still succeeds, in fallback mode: the app installs and runs but filters
nothing, and the build log says so.

#### Step 3: Run Locally

* **Run Web Debug Mode (Hot Reload)**:
  ```bash
  flutter run -d chrome
  ```
  *(or `flutter run -d edge`)*

* **Run Web Production Server**:
  ```bash
  flutter build web --release
  npx serve build/web -l 8080
  ```
  Then open [http://localhost:8080](http://localhost:8080) in your browser.

* **Run on iOS** (macOS + Xcode 15+ only):
  ```bash
  flutter build ios --no-codesign      # verify the shell compiles
  flutter run -d <simulator-id>        # flutter devices to list them
  ```
  **There is no CocoaPods in this project** — the only native plugin goes through
  Swift Package Manager, so `pod install` is not a step and will fail with *No
  Podfile found*. If you open Xcode, open **`ios/Runner.xcworkspace`**, not
  `Runner.xcodeproj`; opening the project directly leaves Xcode unable to resolve
  the generated package and it reports *Missing package product
  'FlutterGeneratedPluginSwiftPackage'*.

  DNS filtering does **not** work on iOS yet — the `PacketTunnel` target has to
  be added with `ruby ios/add_packet_tunnel_target.rb`, and the extension has
  not been built or run on a device yet. See [`ios/IOS_SETUP.md`](ios/IOS_SETUP.md).

---

## 🧪 Testing & Code Quality

### Run Tests

- **Flutter Unit Tests**:
  ```bash
  flutter test
  ```
- **Rust Core Tests**:
  ```bash
  cd rust/aegis_core
  cargo test
  ```

### Code Formatting & Quality Checks

```bash
# Flutter Analysis & Format
flutter analyze
dart format --output=none --set-exit-if-changed .

# Rust Format & Lints
cd rust/aegis_core
cargo fmt --check
cargo clippy -- -D warnings
```

---

## 🔄 CI/CD & Automation

AegisNet uses GitHub Actions for CI/CD with parallel job execution, Cargo & Gradle caching, and automated verification:

- **Git Hooks**: Pre-commit formatting & strict pre-push test gate (`.githooks/`).
- **Build & Test** ([`build.yml`](.github/workflows/build.yml)): Rust `cargo check`/`test`, Flutter analyze/test/web build, and Android debug APK build. Runs on every push to `develop`, every PR, and on a Monday/Thursday schedule that keeps the Gradle cache warm. A PR that only touches docs skips the jobs.
- **iOS Build Verification** ([`ios.yml`](.github/workflows/ios.yml)): cross-compiles the Rust core for iOS targets and builds the Flutter iOS shell (`flutter build ios --no-codesign`) on a macOS runner. Both jobs gate — a broken iOS shell fails the run. It runs only when `build.yml` calls it: when the iOS project, the engine, the plugins or CI change, and on every release PR into `main`.
- **Release** ([`release.yml`](.github/workflows/release.yml)): builds, signs and publishes the Android release APK (GitHub Release + Firebase App Distribution). Only runs on `main` — a PR into `main` builds a downloadable artifact without publishing, a push/merge to `main` publishes for real.

---

## 📜 License

The app in this repository is distributed under the MIT License. See [LICENSE](LICENSE).
The engine (`rust/aegis_core`) is a separate private repository and is not covered by it.

The open source libraries AegisNet is built with keep their own licences; the app lists them under
**Settings > Open source licences**. After the engine gains or loses a library, run
`python tool/engine_licences.py` to update that list.
