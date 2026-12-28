# 📓 Changelog

All notable engineering changes to **AegisNet**. This log records the work that
turned the app from a UI shell with mocked data into a working DNS filter with a
verified native pipeline on Android.

## [Unreleased]

## [1.18.1] — 2026-12-28

Blocked names stay blocked from the first second of protection, and the lists load faster.

### Changed

- **The filter lists load about four times as fast.** The five default lists
  took over six seconds on an emulator and now take less than two, at every
  start of the app and after every sync.

### Fixed

- **Names on the lists no longer get through right after protection starts
  (Android).** When the app's process was new (started from the Quick Settings
  tile or at boot, or the button pressed as soon as the app opened), the tunnel
  was up before the saved lists were back in the engine. Lookups made until then
  were answered with the built-in rules alone, and Android kept the answers.
  They now wait for the lists, ten seconds at most.

## [1.18.0] — 2026-12-27

Choose how long the query history is kept, or keep no domain names at all.

### Added

- **Choose how long the history is kept, or keep no domain names (Android).**
  Settings → Query history offers 30 days (as before), 7 days, today only, and
  Off. Off leaves the daily counts and keeps no domain name anywhere: not in
  the query log, not in the top lists, not in the saved history. It also holds
  when protection starts without the app being open. A shorter choice deletes
  the older days at once, and **Delete now** empties the log, the counters and
  the history. With the parental PIN set, deleting asks for it. The choice is
  part of the settings backup; restoring one that keeps less asks first.

### Changed

- **The history is no longer part of the phone's own backup (Android).** With
  Android's backup switched on, the saved history, with the most blocked
  domains of each day, went to the backup account along with the settings. It
  now stays on the device; the settings are backed up as before.

### Fixed

- The two time buttons of the scheduled parental controls were in English
  whatever the language of the app.

## [1.17.1] — 2026-12-26

Filtering no longer lapses while the lists are loaded again, and scheduled
parental controls say when they have nothing to block with.

### Fixed

- **Listed names got through for some seconds while the lists were loaded
  again.** That happened at every opening of the app, at the daily sync and on
  a tap on Sync: the old rules were dropped first, and the new ones took
  seconds to read. The filter now keeps the rules it has until the new ones
  are ready and changes over at once. Lookups no longer wait on the reading
  either. Not on iOS, whose filter runs in a separate extension without the
  memory for two copies of the rules.
- **Scheduled parental controls now say when they have nothing to block with.**
  They switch the Adult filter on, which works from a list that is off until
  someone switches it on and syncs. Settings said nothing about that, so the
  schedule looked set and blocked nothing. The card now names the list and
  switches it on and downloads it with one tap.

## [1.17.0] — 2026-12-25

Block a whole service, such as TikTok or YouTube, and allow it for one time of
day.

### Added

- **Block a whole service, with an allowed time.** In Settings, choose TikTok,
  YouTube, Instagram and Threads, Snapchat, X, Discord, Reddit, Twitch, Netflix
  or Roblox. Each is blocked all day, or allowed for a time of day you set and
  blocked the rest of it, also with the app closed. With the app lock on,
  unblocking a service or allowing it for longer asks for the PIN. The query
  log and **Test a domain** name the service. The README lists what it cannot
  do.

### Fixed

- **Quiet hours did not start or end with the app closed (Android).** They were
  followed only while AegisNet was open. They now start and end within about a
  minute while protection is on.

## [1.16.1] — 2026-12-21

Blocking one app no longer affects other apps.

### Fixed

- **Blocking one app made a site fail in other apps for a few seconds.** After
  an app you blocked tried to reach a site, other apps could not reach that
  site either for about ten seconds. Only the blocked app is refused now.

## [1.16.0] — 2026-12-20

Protection comes back by itself after an update, and the open source licences
are in the app.

### Added

- **Open source licences.** A link at the bottom of Settings opens the
  licences of the open source libraries AegisNet is built with.

### Fixed

- **Protection went off after an update (Android).** Updating AegisNet stopped
  protection until it was turned on again by hand. It now comes back by itself
  if it was on before the update, a running pause included. After the update
  to 1.16.0 itself, turn protection on once more by hand.

## [1.15.1] — 2026-12-20

Less battery use while protection is on, and two fixes around starting it.

### Fixed

- **Battery use while protection is on (Android).** The tunnel kept one
  processor core busy for as long as it ran, even with no lookups to answer.
  It now waits for the next lookup instead.
- **Apps installed again while protection was off.** A blocked app removed
  and installed again while protection was off could look addresses up
  freely once protection was turned back on, until AegisNet itself was
  restarted. It is now blocked again from the moment protection comes on.
- **"AegisNet isn't responding" when opening the app.** Touching the screen
  in the first seconds after opening AegisNet could freeze it until Android
  offered to close it, while the saved filter lists were read back. They are
  now read in the background, and a sync can no longer run into a reload.

## [1.15.0] — 2026-12-17

A choice for newly installed apps, and settings that apply to a running tunnel
without dropping protection.

### Added

- **New apps (Android).** A new card in Settings chooses what happens to an
  app installed while protection is on: filter it like every other app (the
  default, as before), leave it out of the VPN, for apps that refuse to run
  behind one, or block its DNS lookups like **Block an app** (Android 10 and
  later). An app left out or blocked always comes with a notification whose
  buttons change the choice; **Notify me about every new app** also announces
  the apps that are filtered. With the app lock on, the buttons can only
  tighten protection, and choosing a looser default asks for the PIN.
  Updates and apps that already have a choice, such as a blocked app
  installed again, are left as they are. Android tells AegisNet only about
  apps with a launcher icon, and only while protection is on. Backups carry
  the setting.

### Fixed

- **Split tunneling.** An app added to or removed from the list while
  protection was on kept its old routing until protection was turned off
  and on again. The change now applies at once, without dropping protection.
- **Stop apps from bypassing the filter.** Flipping the switch while
  protection was on could, now and then, turn protection off instead of
  rebuilding the tunnel. The running tunnel now rebuilds itself in place.
- **Apps installed again.** A blocked app that was removed and installed
  again while protection was on could look addresses up freely until
  AegisNet itself was restarted. Blocked and left-out apps now keep their
  setting from the moment they are installed again.

## [1.14.0] — 2026-12-13

YouTube Restricted Mode and SafeSearch on Bing.

### Added

- **YouTube Restricted Mode.** A new choice in Settings (Off, Moderate or
  Strict) hides videos and comments that may be inappropriate on YouTube, in
  the browser and in the YouTube app, for everyone using the device. Off by
  default; lowering it asks for the PIN when the app lock is on, and backups
  carry the setting.
- **SafeSearch on Bing.** Bing searches now use Bing's strict SafeSearch, like
  Google and DuckDuckGo already did.

### Changed

- A site you block with your own rules or a blocklist now stays blocked even
  when it has a SafeSearch or restricted version (Google, Bing, DuckDuckGo,
  YouTube); before, it was sent to that version instead.

## [1.13.0] — 2026-12-10

Let automation apps you choose control protection.

### Added

- **Automation apps (Android):** Tasker, MacroDroid, Automate or a similar app
  can turn protection on or off, pause it for 1 to 60 minutes and read its
  status through broadcast intents, and get an answer back. Commands are
  taken only while **Allow automation apps** is on in Settings (off by
  default; turning it on asks for the PIN when the app lock is on) and only
  from apps on the new **Allowed apps** list (empty by default). When Android
  does not identify the sending app (before Android 14, or an app that does
  not share it), an app that names itself in the `sender` extra may only
  turn protection on. With the app lock on, automation can only turn
  protection on. Settings shows a copyable intent reference. AegisNet has no
  profiles, so there is no profile command.

### Fixed

- **iOS (not usable yet):** `ios/add_packet_tunnel_target.rb` now produces a
  project that builds. It used to end in "Cycle inside Runner", left the app
  without the engine's functions, and gave the extension no version. Built on
  a macOS runner only; not signed and not run on a device.

## [1.12.1] — 2026-11-27

Maintenance release.

### Changed

- Updated the libraries the app is built with to their latest compatible
  versions (minor and patch releases only). No change in behaviour.

## [1.12.0] — 2026-11-26

Choose the networks protection applies on.

### Added

- **Networks to protect** (Android, Settings). Filter on all networks (the
  default), on Wi-Fi only, or on mobile data only. On a network left out the
  tunnel stays on but lets lookups through unfiltered, and filtering comes back
  by itself when the device moves to a network that is in; the dashboard and
  the notification say "Not filtering on this network". Telling Wi-Fi from
  mobile data needs no extra permission.
- **Skip these Wi-Fi networks** (optional). Protection does not apply on the
  Wi-Fi networks you list, for example a home network that already filters.
  Android shows Wi-Fi names only to apps with location access, so turning the
  list on asks for it; AegisNet uses it only to read the name of the Wi-Fi
  network you are on. With location allowed only while the app is in use, a
  network's name is read when you open AegisNet on it; "Allow all the time"
  lets the list work with the app closed. With an app PIN set, changes that
  weaken protection ask for it. Backups carry the settings.

## [1.11.0] — 2026-11-25

An optional switch that blocks look-alike international domain names.

### Added

- **Block look-alike international domains.** A new switch in Settings blocks
  every domain name with letters beyond plain a-z, accented ones included (in
  technical form, any name with a part starting `xn--`). Phishing sites use such
  names to imitate a real address, for example with a Cyrillic "а" in place of a
  Latin "a". Blocked names show up in the log and statistics like any other
  block, with their own reason. Domains on your allow list still work, including
  ones allowed for a while. Off by default, since it also blocks genuine sites
  whose addresses use such letters; backups carry the setting.

## [1.10.0] — 2026-11-24

An optional PIN lock, a pause button in the notification, blocklists imported
from a file and a home-screen widget.

### Added

- **App lock (PIN).** Settings > App lock lets you choose a 4-6 digit PIN. The
  app then asks for it when it starts, when it comes back after more than 30
  seconds in the background, and before anything that weakens protection:
  turning it off or pausing it, allowing a domain, switching off a filter list,
  unblocking an app, restoring a backup and similar. Actions that strengthen
  protection never ask. After five wrong tries each wrong try adds a wait, up to
  15 minutes. The PIN itself is never stored. If you forget it, clear the app's
  data (your rules and lists go with it). With the lock on, the Quick Settings
  tile opens the app instead of turning protection off.
- **Pause 5 minutes from the notification.** The protection notification has a
  *Pause 5 min* button. While paused it counts down the time left and offers
  *Resume*; the pause ends on time even if the app is closed. The button is
  hidden while the app lock is on.
- **Import a blocklist from a file.** Rules > *IMPORT FILE* reads a hosts file
  or a list with one domain per line from your phone. Comments, local
  addresses, wildcards and invalid lines are skipped and counted. The imported
  list blocks at once, is kept after a restart and can be removed. Android only.
- **Home-screen widget.** Shows whether protection is on, paused (until when)
  or off, and how many requests were blocked today. A tap turns protection off,
  resumes it or turns it on, and opens the app when it needs your permission or
  the PIN.

### Changed

- A pause, resume or switch made from the notification, the widget or the
  Quick Settings tile now shows in the open app straight away.

## [1.9.2] — 2026-11-13

A pause now ends on time, even when Android has closed the app.

### Fixed

- **A pause ends on time with the app closed.** Pausing protection for 5 minutes,
  15 minutes or an hour used to rely on the app to turn filtering back on. If
  Android closed the app in the background during the pause, protection stayed
  off until you switched it on by hand. On Android the protection service now
  keeps the pause itself, shows "Protection paused until <time>" in its
  notification and turns filtering back on at that time. Settings changed during
  a pause apply when it ends.

### Changed

- Builds with Gradle 9.3.1 and Android Gradle Plugin 9.1.1, the versions the
  current Flutter release requires; chart and build tool updates.

## [1.9.1] — 2026-11-04

Always-on VPN works, and a tunnel started without opening the app now filters
with your lists and settings.

### Fixed

- **Always-on VPN works.** With AegisNet chosen as the Always-on VPN in
  Android's settings, the phone started the service at boot but no tunnel came
  up, and with "Block connections without VPN" on the phone had no internet
  until AegisNet was opened. It now starts protecting right away.
- **Your settings apply when the tunnel starts without the app.** A start by
  Always-on VPN, by the Quick Settings tile with the app closed, or by Android
  bringing the service back after closing it, used to filter with a dozen
  built-in rules only: no filter lists, and none of your own allowed or blocked
  domains, categories, upstream DNS or blocked apps, until the app was opened.
  These now load in the background as the tunnel starts.
- **The Quick Settings tile keeps your app exclusions.** Starting from the tile
  cleared the list of apps that bypass the VPN, and the setting for catching
  apps with their own DNS went back to on.

## [1.9.0] — 2026-11-02

Filter lists now survive a restart of the app, the Malware filter works again,
and HaGeZi's list is available as an option.

### Added

- **HaGeZi Multi NORMAL filter list.** A large all-round list from
  [HaGeZi](https://github.com/hagezi/dns-blocklists) (GPL-3.0) that blocks
  many ad, tracking and other unwanted domains the other lists miss. It is off
  by default because it uses about 6 MB more memory; switch it on under
  Rules and sync.

### Fixed

- **Filter lists are kept after the app restarts.** The downloaded lists
  (AdGuard, StevenBlack, OISD and the others) were held in memory only, so
  every update, reboot or time Android closed the app left AegisNet blocking
  with a dozen built-in rules until you tapped Sync on the Rules screen. A
  fresh install did not download them on its own either. The lists are now
  saved on the phone and loaded again as soon as the app starts, without the
  network, and downloaded again in the background when they are a day old.
  A list whose server is down keeps the copy from the last sync instead of
  dropping out. Android only; iOS already reloaded its lists.
- **The Malware filter blocked nothing.** The URLhaus list it was built on
  was retired by abuse.ch, so every sync downloaded nothing for it and the
  filter stayed empty without saying so. It now takes the same URLhaus data
  from the [malware-filter](https://gitlab.com/malware-filter/urlhaus-filter)
  project (about 1,900 hosts, updated twice a day). If you switched the list
  off, it stays off.
- **Apps no longer ask about a blocked domain over and over.** Android and
  apps can now remember a "blocked" answer for a few seconds, so an app that
  keeps pinging a blocked address — YouTube does this with its viewing
  statistics — no longer floods the log with hundreds of identical entries a
  second or inflates the blocked count. Allowing a domain from the log still
  takes effect within seconds.

## [1.8.1] — 2026-11-01

### Changed

- Updated the libraries the app is built on, including the ones that draw
  the charts and the fonts. Nothing changes in how you use the app.

## [1.8.0] — 2026-10-28

### Added

- **Allow a domain for a while.** Tap a logged domain and pick 15 min, 1 hour
  or 1 day. It is blocked again on time, even if the app is closed, and the
  sheet shows until when, with a tap to block it again now. A timed allow
  never lands on your allow list.

## [1.7.0] — 2026-10-21

Verified on an Android 14 emulator with an APK built as the release workflow
builds it (obfuscated, signed): a blocked domain shows why and can be allowed,
Test a domain answers, the Settings switch is there, and the daily history
survives closing the app.

### Added

- **The log says why a domain was blocked.** Tap an entry to see what
  stopped it: the Ads, Trackers, Malware or Adult filter and the filter list
  behind it, your own block list, a blocked app, or the protection that stops
  apps getting around the filter. Allow it from the same sheet with one tap.
  Entries let through by your allow list, by an exception in a filter list,
  by a custom host or by SafeSearch say so too. Filter lists name themselves
  from the next sync on.
- **Test a domain.** The search icon on the log screen tells you whether a
  domain would be blocked right now and why, using the rules on the device and
  without looking the domain up. A blocked domain can be allowed from there.
- **Blocks trackers that hide behind a site's own subdomain.** Some sites
  serve a tracker from a name under their own domain that points to a
  tracking company. AegisNet now blocks those too, and the log shows
  "Blocked: alias of" the tracker. A domain you allow is never blocked this
  way. On by default; Settings has a switch to turn it off if a site breaks,
  and backups carry the setting.
- **Daily history.** Analytics now shows the last 30 days: how many queries
  each day had, how many were blocked, and the most-blocked domains. It is
  kept on the phone and survives closing the app, restarting protection and
  rebooting (Android).

### Changed

- **The README describes the project as it is.** The iOS extension target is
  added by a script rather than missing, the desktop builds are marked as
  needing an engine built by hand, and the private engine's internals are no
  longer listed.

## [1.6.1] — 2026-10-15

Nothing changes in the app itself: this release is about building it and
checking where it came from.

Verified on an Android 14 emulator with an APK built as the release workflow
builds it (obfuscated, signed): protection starts, ad domains are blocked and
others resolve.

- **The app builds from this repository alone.** The engine's source is a
  private submodule, and a checkout without it built an app that filtered
  nothing. Every release now carries the engine already built
  (`aegis-engine-android.zip`, `AegisCore.xcframework.zip`, each with its
  SHA-256): the Android build fetches the libraries when the source is
  missing, and `ios/fetch_prebuilt_engine.sh` fetches the framework. The
  release workflow attaches both archives itself from 1.6.1 on; 1.6.0 got
  them by hand. See "Building without the engine's source" in the README.
- **The README links the official channels page**
  (https://vannt-dev.github.io/official.html), which lists the SHA-256 of the
  certificate that signs the APK, so a download can be checked.

## [1.6.0] — 2026-10-10

Adds DNS-over-QUIC as a third encrypted way to reach a custom resolver, next to
DNS-over-HTTPS and DNS-over-TLS.

Verified on an Android 14 emulator, with a dead port as the control. Not yet
run on a physical device. **iOS is still not verified**, as with 1.5.0.

- **DNS-over-QUIC upstream (RFC 9250).** A custom resolver can now be written
  `quic://host[:port][#name]` (`doq://` works too), with the same parts as a
  `tls://` one. The engine opens one QUIC connection to the resolver, sends
  each query on a stream of its own with message id 0 and the same padding as
  DoT, and reconnects when the resolver closes it. An unreachable resolver
  answers SERVFAIL within the usual 2.5 s. QUIC needs UDP port 853; a network
  that blocks it makes every lookup fail, and the engine does not fall back to
  another protocol on its own. Built with `quinn` and a one-thread `tokio`
  runtime; the TLS is the `rustls` and `ring` already in the engine.

## [1.5.0] — 2026-10-07

Adds a way to cut one app off from DNS, pads DNS-over-TLS queries, and moves
the Rust engine to a private repository.

The engine built from the private repository was verified on an Android 14
emulator. The first obfuscated release build is this one. Not yet run on a
physical device. **iOS is still not verified**, as with 1.4.0.

### Changed

- **The Rust engine moved to a private repository.** `rust/aegis_core` is now
  a git submodule of `vannt-dev/aegis-core`; this repository keeps the Flutter
  app, the Android and iOS shells and the workflows. The engine as it was up
  to this change remains in this repository's history. Release builds of the
  APK are also built with Dart obfuscation.

### Added

- **Padded DNS-over-TLS queries.** Queries sent to a `tls://` resolver are
  padded to a multiple of 128 octets (EDNS(0) padding, RFC 7830, with the
  block size RFC 8467 recommends), so the length of a query no longer hints
  at the name inside the encrypted connection. A query without an OPT record
  gets one for the padding, and it is removed from the answer again.
  DNS-over-HTTPS queries are not padded.
- **Block an app.** Each app in Analytics → Top apps has a block button:
  every DNS lookup the app makes is then refused, whatever the name and
  whatever the allow list or custom hosts say, and the app is marked
  "Blocked" in the list. The same button allows it again. The choice is kept
  by package name and survives restarts and reinstalls of the blocked app.
  Android 10 and later only, like the per-app statistics it builds on, and
  only for installed apps: the OS's own UIDs cannot be blocked. It takes
  effect on the app's next lookup — addresses Android has already cached keep
  working until they expire — and an app that connects to fixed IP addresses
  without looking anything up is not affected.

## [1.4.0] — 2026-10-05

Adds per-app statistics and a switch that stops apps from slipping past the
filter with their own resolver, and fixes how the app behaves around restarts
and Android's Private DNS setting.

Verified on Android 7.0, 11 and 14 emulators. Not yet run on a physical
device. **iOS is still not verified**, as with 1.3.0.

### Added

- **Per-app statistics.** Analytics lists the apps that make the most DNS
  queries, with how many were blocked; tapping one opens the query log
  filtered to that app. Each log line names its app, the log can be filtered
  by app, and the CSV export has an App column. Android 10 and later only:
  older versions, iOS and desktop cannot say which app asked. Only queries
  that reach the tunnel are counted — answers from the system's DNS cache,
  apps excluded from the VPN and Private DNS traffic are not. On Android 11+
  an app with no launcher icon is shown by its UID, since the system hides its
  name from other apps.

- **Stop apps from bypassing the filter** (Settings, on by default). DNS sent
  straight to Google, Cloudflare, Quad9, OpenDNS, AdGuard or CleanBrowsing is
  now filtered like any other query, and their encrypted DNS (DoT, DoH, DoQ)
  is refused so apps fall back to the filtered resolver. Public DoH host
  names (`dns.google`, `cloudflare-dns.com`, Firefox's
  `use-application-dns.net` canary, …) are blocked on every platform; the
  address routing is Android only. With the switch on, pinging 8.8.8.8 or
  opening https://1.1.1.1 fails, and an app that only speaks DoH cannot
  resolve — turn the switch off for those.

### Fixed

- **Saved settings are applied when the app starts.** After a restart the
  engine ran on its defaults while Settings showed the saved choices: a custom
  upstream resolver was dropped, and the Ads, Trackers, Malware and Adult
  categories went back to their defaults.
- **Export Logs works.** The button did nothing; it now copies the query log
  as CSV to the clipboard.
- **The dashboard shows a tunnel that was already running.** Opened again
  after leaving with Back, the app said UNPROTECTED while the VPN was still
  filtering.
- **Reopening the app no longer kills protection.** After leaving with Back
  while the VPN was on, opening AegisNet again crashed the process and took
  the tunnel down with it: the native engine was initialised a second time
  and aborted on its logger.
- **Android, Private DNS set to a fixed provider:** turning protection on left
  the device unable to resolve anything. The tunnel now stands aside in that
  mode — lookups go to the Private DNS provider, unfiltered, as the dashboard
  warning says. Changing the Private DNS setting while protection is on now
  rebuilds the tunnel, so lookups keep working when a provider is set and
  filtering comes back when it is set to Automatic or Off.

## [1.3.0] — 2026-10-03

Adds DNS-over-TLS upstreams and one-tap allow/block from the query log, and
fixes two Android bugs: a resolver given by host name took DNS down for the
whole device, and on Android 7.0 no filter list ever downloaded.

Verified on Android 7.0, 9, 11 and 14 emulators — the tunnel starts, blocking
applies, and DoH and DoT upstreams resolve by address and by name. Not yet
run on a physical device. **iOS is still not verified**, as with 1.2.0.

### Added

- **Allow or block a domain from the query log.** Tapping an entry opens a
  sheet to always allow or always block that domain, to take it off a list it
  is already on, or to copy the name; until now the domain had to be retyped
  on the Rules screen. Allowing a blocked domain takes it off the block list,
  and the other way round, so a domain is never on both.

- **DNS-over-TLS upstream (RFC 7858).** The engine speaks DoT to an upstream
  written `tls://host[:port][#name]` (or `dot://`). The certificate is checked
  against the host, or against the name after `#` when the host is an address
  (`tls://94.140.14.14#dns.adguard-dns.com`). Connections are kept open and
  reused; a resolver that closed an idle one is reconnected to once. An
  unreachable or malformed DoT upstream answers SERVFAIL, like DoH.

### Fixed

- **A host-name upstream took DNS down for the whole device on Android.**
  `https://dns.google/dns-query`, `https://dns.nextdns.io/<id>` (the example
  the Settings field itself suggests) and `tls://dns.google` were all
  accepted, and then every lookup on the phone failed after about 20 seconds.
  The engine's sockets bypass the tunnel, but looking up the upstream's name
  did not: inside the VPN the app's own resolver is the engine, which needed
  that same upstream to answer. The app is now excluded from its own tunnel,
  so the name is looked up on the real network. Address-form upstreams were
  never affected. Verified on an Android 14 emulator: all three forms above
  resolve, and blocking still applies to every other app.

- **Filter lists never downloaded on Android 7.0.** Every list host the app
  ships with (GitHub, Peter Lowe, OISD) chains to Let's Encrypt's ISRG Root
  X1, which Android only trusts from 7.1.1 on, so each download failed with
  `CERTIFICATE_VERIFY_FAILED` and the app filtered with its seed rules alone.
  The two ISRG roots are now bundled and trusted for list downloads in
  addition to the system's own. Verified on Android 7.0, 9 and 11 emulators:
  every list downloads, and domains found only in those lists are blocked.

- **The custom resolver field in Settings did nothing.** It accepted text and
  never applied it. Submitting it now sets the upstream, after checking that
  it is an `https://` DoH URL or a DoT target; anything else is refused with a
  message, because a resolver the engine cannot reach takes DNS down for the
  whole device.
- The iOS DoH profile button no longer puts a `tls://` upstream into the
  profile as if it were a DoH URL; it falls back to the default DoH endpoint.

The DoT transport was exercised from a desktop build against Cloudflare, Google
and Quad9, and on an Android 14 emulator (x86_64) against Quad9 and Google, by
address and by name. Not yet run on a physical device.

## [1.2.0] — 2026-08-13

Fixes a bug that broke the YouTube app for everyone running 1.1.0, and stops
the rule parser storing entries that could never match.

Verified on an Android 14 emulator with the tunnel running — the same Android
version the bug was reported on. Every endpoint the YouTube app needs now
resolves, and filtering is untouched:

| domain | 1.2.0 |
|---|---|
| `youtubei.googleapis.com` | resolves (`172.217.115.4`) — was NXDOMAIN in 1.1.0 |
| `www.youtube.com`, `i.ytimg.com`, `yt3.ggpht.com` | resolve |
| `rr1---sn-*.googlevideo.com`, `jnn-pa.googleapis.com` | resolve |
| `graph.facebook.com` | resolves — was NXDOMAIN in 1.1.0 |
| `s.youtube.com` | blocked, as intended |
| `pagead2.googlesyndication.com` | blocked, as intended |

**iOS is still not verified** — no Swift in the PacketTunnel target has been
compiled on a Mac. Treat this release as Android-only, as with 1.1.0.

### 🐛 YouTube would not load with the tunnel on

- **`youtubei.googleapis.com` was blocked by default, which breaks the YouTube
  app outright.** It is not a tracker: it is YouTube's InnerTube API, the one
  the app fetches its home feed, its search results and the player config
  carrying the stream URLs from. Blocked, the app renders its skeleton and
  nothing ever fills it in — no thumbnails, no playback. Reported on Realme /
  Android 14, but nothing about it was device-specific.

  The rule came from `seed_default_rules()`, a built-in list that applies
  before any filter list is downloaded, in the Trackers category, which is on
  by default. So it hit every user from the first launch, and no setting on
  screen explained why.

- **`graph.facebook.com` removed for the same reason** — the Facebook Graph
  API, which every app offering Facebook login depends on.
- Genuine telemetry stays blocked: `s.youtube.com` and
  `video-stats.l.google.com` are playback statistics, and YouTube works fine
  without them.
- `test_seed_rules_never_block_an_app_s_own_api` now guards the seed list, and
  the comment above it says what the list is allowed to contain.

### 🎛️ Three of the four rule categories had nothing in them

Every downloaded list fed category 0 (Ads), so Trackers, Malware and Adult held
only the hardcoded seed rules — and Adult held nothing at all.

Two things had to be wrong for that. `FilterSource.categoryId` defaulted to `0`
and no default source overrode it — but fixing that alone changes nothing,
because `syncAllFilters()` called `loadRulesText(content)` without the category
and the engine then applied its own default of `0`. The field was only ever
reaching the per-category files written for the iOS extension.

| Category | Was | Now |
|---|---|---|
| Ads | ~251,000 domains | AdGuard DNS + StevenBlack + OISD Small |
| Trackers | 5 seed rules | Peter Lowe's list (3,526) |
| Malware | **3 invented domains** | URLhaus (370 real hosts, +0.0 MB) |
| Adult | **nothing at all** | StevenBlack adult hosts (76,751), opt-in |

- `crypto-miner.org`, `bad-malware-site.net` and `phishing-login.com` were not
  real. The Malware category protected against three names that do not exist,
  and counted them as rules loaded.
- The adult list is **not downloaded until it is switched on**: 76,751 hostnames
  cost 4.3 MB in the trie, and the Adult category is off by default, so paying
  that up front would be 4.3 MB of the iOS extension's budget spent on nothing.
- Honest caveat: DNS blocklists do not split cleanly into "ads" and "trackers".
  Nearly everything in the Trackers list is also in the ad lists, so disabling
  Trackers would still not unblock much.

**Known gap, not fixed here.** The categories have no switches on screen — the
only `Switch` in the app is Scheduled Parental Controls, and the only thing it
does is turn the Adult category on. Since that category was empty, **the
schedule filtered nothing whatsoever** before this release, and it still does
nothing until the adult list is switched on in Rules. Wiring the two together
is a change worth making carefully: the obvious version routes through
`syncAllFilters()`, which starts by clearing every downloaded rule and
re-fetching ~7 MB, so a flick of that switch on a bad connection would leave
the user with no filtering at all.

### 🧽 The user's own lists shipped pre-filled with invented entries

`_whitelist` came seeded with `mybank.com` and `workplace.com`, `_blacklist`
with `bad-tracker.net` and `crypto-miner.org`. A fresh install presented four
rules as though the user had written them. This is the same class of problem as
the fabricated statistics removed in 1.1.0, and worse in one way: whitelist
entries are pushed into the engine, so the app really was allowing two domains
nobody chose.

- **The split-tunnel bypass list was seeded too, and that one had teeth.** It
  shipped holding `com.zing.zalo` and `com.vietcombank.mobile`, and the list
  goes to `addDisallowedApplication()` when the tunnel is built. A messaging app
  and a banking app were carved out of the VPN on every fresh install, chosen by
  nobody, in an app whose entire promise is that traffic goes through it.
- **A source declared `isEnabled: false` could not stay off.** The preference
  stores only the ids that are *off*, and a missing key was read as an empty
  list, which switched everything on. Guarded by
  `a source declared off stays off before any toggle is saved`.

All three lists now start empty, and the declared defaults survive first launch.

### 🌏 The four languages now cover the whole app

The settings screen offers English, Tiếng Việt, 한국어 and 日本語, and all four
tables were complete — but only the dashboard and part of settings ever read
them. Rules, Analytics, Logs and the navigation bar were hardcoded English, so
switching language changed roughly a quarter of what is on screen.

- Every user-visible string in all six screens now goes through `AppStrings`:
  35 keys became 118, in each of the four languages. That includes the filter
  list names and descriptions under "Subscribe to Filter Lists", which are
  looked up as `src_<id>_name` — a list the user added themselves has no
  translation and keeps whatever they typed.
- **The screens never rebuilt on a language change.** `MainNavigationScreen`
  held its five screens in a `const` list in a field, so `IndexedStack` got the
  identical widget objects every build and Flutter skipped the whole subtree.
  Only the tab labels changed language; everything behind them stayed as it
  was. `const` on the individual constructors does the same thing, since a
  const constructor is canonicalised.
- `every language defines every string` fails if a translation is missing.
  `AppStrings.get` falls back to English, so a gap does not throw — the screen
  just quietly renders in the wrong language. The test compares raw lookups.
- Fixed `theme_title` in Japanese, which read `サイバーパンクネ온カラー` — a Korean
  syllable had found its way into the middle of a Japanese string.

### ⌨️ Text fields in Settings cleared themselves every two seconds

The DoH URL field and the split-tunnel package field created their
`TextEditingController` inside `build()`. The settings screen watches
`VpnProvider`, which notifies every two seconds while the tunnel is up, so both
fields were handed a brand new empty controller on every tick: **whatever you
typed disappeared mid-sentence, and neither controller was ever disposed.**
Setting a custom DoH resolver or excluding an app while protected was simply
not possible. Confirmed on device before and after the fix — the controllers
now belong to a `State` that disposes them.

### ⏱️ A category change no longer hides behind a cached answer

The engine caches replies for five minutes and nothing invalidated them when a
category was switched on, so a rule change silently did not apply to anything
already looked up. `aegis_set_category` now clears the cache, guarded by
`test_toggling_a_category_drops_cached_answers`.

**This does not make the change instant.** Android keeps its own resolver cache
outside the app, and that one cannot be flushed from here — measured on device,
a domain resolved two minutes before the Adult category was switched on kept
resolving afterwards, and only started returning NXDOMAIN once the tunnel was
stopped and started again. Domains never looked up before are blocked
immediately. Anyone turning on parental controls in a hurry should restart the
tunnel.

### 🧪 Guard against the next one

`test_seed_rules_never_block_an_app_s_own_api` now covers eleven endpoints an
app cannot start without — YouTube, Instagram, Telegram, Twitter, OpenAI, and
Firebase Cloud Messaging, where a block would silently kill push notifications.

### 🧹 Filter rule parsing

- **Rules that could never match are no longer stored.** The parser ended in a
  catch-all — any line with a dot and no space became a "domain" — so filter
  syntax the DNS matcher cannot express was kept verbatim. Measured against the
  lists actually shipped: **669 such entries in the AdGuard DNS filter**, and
  17,779 in EasyList. Each one occupied memory, inflated the "rules loaded"
  count shown to the user, and matched nothing.

  | | AdGuard DNS | StevenBlack | Peter Lowe |
  |---|---|---|---|
  | unusable entries before | 669 | 0 | 0 |
  | after | **0** | 0 | 0 |

- **`||domain` without a trailing `^` now loads.** 172 rules in the AdGuard DNS
  filter are written that way. They fell through to the catch-all and were
  stored with the `||` still attached, so those domains were **never actually
  blocked** while the UI counted them as active rules. The same fix applies to
  `@@||domain` exceptions.
- Wildcards (`||ads.livetv*.me^`), regex, path-scoped and resource-type rules
  are now dropped deliberately rather than stored as garbage. A DNS filter sees
  a hostname and nothing else; none of these can be honoured.
- **Added Peter Lowe's Ad and Tracking Server List** to the default sources.
  Hostname-only, so every line survives the DNS parser — 3,525 rules, zero
  unusable. It is one of the lists uBlock Origin Lite enables by default.
- **Added OISD Small** to the default sources, and deliberately not OISD Big.
  Measured against the lists already shipped, with memory as the deciding
  factor — the iOS PacketTunnel extension has a hard limit in the tens of MB,
  and the merged trie already costs 18.3 MB before either list is added.

  | | domains | already covered | newly blocked | trie cost |
  |---|---|---|---|---|
  | OISD Small | 56,747 | 93.5% | **3,673** | **+0.2 MB** |
  | OISD Big | 265,831 | 32.3% | 179,917 | +11.1 MB |

  OISD Big blocks a great deal more, but 11.1 MB on top of 18.3 MB is not a
  trade the extension can make, and every list in the defaults is enabled for
  every user. It can still be added by hand as a custom source.

## [1.1.0] — 2026-08-12

Android is verified on an Android 14 emulator: the tunnel establishes, a blocked
domain answers NXDOMAIN (`ping doubleclick.net` → unknown host), a normal domain
resolves through the DoH upstream (`ping example.com` → 172.66.147.243), and the
dashboard shows the engine's own counters. **iOS is not verified** — the
PacketTunnel target was only just added and none of its Swift has been compiled
on a Mac yet. Treat this release as Android-only.

### 🚨 Fixed — release blockers found by review

- **The Android tunnel could not start at all.** The IPv6 ULA was written
  `fd00:aegis::2`, which is not a valid IPv6 literal (`g`, `i` and `s` are not
  hex digits), so `VpnService.Builder.addAddress` threw before `establish()` was
  ever reached.
- **DNS failed outright with the default upstream.** Routing public resolver IPs
  (1.1.1.1, 8.8.8.8, 9.9.9.9, …) into the TUN to stop apps bypassing the filter
  also captured the engine's *own* DoH traffic to `https://1.1.1.1/dns-query`,
  where the DNS-only filter dropped it. Every lookup ended in SERVFAIL after a
  5s timeout. The routes are removed; doing this properly needs a protected
  upstream socket and is tracked in ROADMAP.md.
- **Quick Settings tile crashed on Android 14+.** `startActivityAndCollapse(Intent)`
  throws `UnsupportedOperationException` for apps targeting API 34, and the app
  targets 36.
- **Quick Settings tile crashed on Android 12+.** Tapping it with the app closed
  called `startForegroundService` from the background, which is not an exempt
  context for a tile click; the resulting `ForegroundServiceStartNotAllowedException`
  went uncaught. It now falls back to opening the app.
- **The service came back as a zombie after being killed.** `START_STICKY`
  redelivers a null intent, which matched no branch, leaving the process alive
  with no notification and no tunnel — the routine outcome on MIUI. It now
  rebuilds the tunnel, using a bypass list persisted to storage so a process
  kill does not silently route the user's excluded apps through the VPN.
- **The tile reported stale state.** It kept showing "ON" after the tunnel went
  down, including after MIUI revoked VPN consent.

### 🌲 Rust Core Engine — DomainTrie Optimization & Custom Hosts

- **DomainTrie prefix tree.** Replaced `HashSet<String>` domain matching with a
  `DomainTrie` that stores one node per label, so a blocked zone costs one
  terminal node instead of one entry per host. Note the behaviour change: the
  user denylist now covers subdomains, where it used to match exact hosts only.
- **DomainTrie memory fix.** The first version gave each node a
  `HashMap<String, TrieNode>`, which measured at **2.5x–7.7x the memory of the
  `HashSet` it replaced** — the opposite of the intended effect, because a
  domain trie is mostly single-child chains and every one of them paid for a
  hash table. Children are now a sorted `Vec<(Box<str>, TrieNode)>` searched by
  binary search. Measured over 300k rules with a counting allocator:

  | Rule shape | Before | After | `HashSet` baseline |
  |---|---|---|---|
  | 2-label, hosts-style | 44.4 MB | 17.6 MB | 17.5 MB |
  | 3-label, unique second level | 142.2 MB | 31.9 MB | 18.4 MB |
  | Many subdomains under 500 zones | 41.5 MB | 15.7 MB | 17.8 MB |

  This is what made it a correctness issue rather than a tuning one: the iOS
  PacketTunnel extension has a hard memory limit in the tens of MB, and the
  default blocklists are large enough that the old layout got it killed.
  Lookups are ~170 ns, so no speed claim is made either way — the trie's win is
  that one rule covers a whole zone.
- **Custom DNS Host Overrides (Local DNS Mapping).** Added local DNS mapping
  support (`domain` -> `IP`, e.g. `myrouter.local` -> `192.168.1.1`) directly in
  the Rust engine, with C-FFI exports `aegis_add_custom_host` and
  `aegis_remove_custom_host`. Overrides answer A and AAAA with a record of the
  matching family and NOERROR/empty otherwise, and travel in the settings
  snapshot so the iOS extension honours them too.
- **Bounded top-domain statistics.** The per-domain hit counters are capped at
  2,000 names per direction, evicting the coldest half when full, and the top-5
  is selected linearly instead of sorting and cloning the whole table on every
  UI poll.

### 🧹 Removed — numbers the UI invented

Several screens filled empty state with realistic-looking sample data, which is
indistinguishable from a measurement once it is rendered. All of it is gone; the
screens now say they have no data yet.

- Dashboard opened at 1,420 queries / 385 blocked / 27.1% / 55.1 MB on a fresh
  install, and the query log came pre-seeded with three fabricated entries.
- Analytics fell back to a hand-written top-blocked list (`doubleclick.net`
  ×142, `api.github.com` ×320, …) whenever the engine had counted nothing.
- "Hourly Query Distribution" drew seven hardcoded bars that never changed.
  There is no hourly bucketing to plot, so the chart now shows the query-rate
  history that does exist, retitled to match.
- The dashboard's "Traffic & Latency" curve was seeded with
  `[15, 28, 42, 35, 50, 48, 62]`, drawing convincing traffic on a device that
  had never resolved anything, next to a hardcoded "14 ms (Ultra Fast)" that
  was never measured — the engine does not time its lookups. The chart starts
  empty and the badge reports the sample count instead.
- Settings had an "Export / Import Configuration" button that built a JSON
  string, discarded it, and reported "Config exported successfully: N bytes".
  Removed — the Backup & Restore section does the real thing.

### 🔢 Versioning

- The settings footer hardcoded `v1.0.0` with nothing keeping it honest. It now
  reads `kAppVersion`, and a test asserts that constant matches `pubspec.yaml`
  — the release workflow runs the test before it builds.

### 💻 Desktop Scaffolding & Desktop DNS Proxy

- **Multi-Platform Desktop Shell.** Added native desktop scaffolding
  (`windows/`, `macos/`, `linux/`) so the app compiles and runs as a native
  desktop application.
- **Desktop DNS Resolver Integration.** Connected `DesktopDnsProxy` through
  `AegisBridge` and `VpnProvider` for desktop platforms.

### ⏰ Quiet Hours Schedule Blocking & Custom Subscriptions

- **Scheduled Parental Control.** Added `setSchedule` and quiet hours
  evaluation (default 22:00 - 06:00) to automatically enforce Adult category
  filters during quiet hours.
- **Custom Hosts UI Tab.** Added a dedicated **Local DNS Hosts** tab in
  `RulesScreen` for managing local DNS host overrides with real-time UI mapping.
- **Status Filter Chips in Logs.** Added `ALL LOGS`, `BLOCKED`, and `ALLOWED`
  filter chips in `LogsScreen` for fast real-time query log inspection.
- **Full Configuration Backup.** Extended `ConfigSyncService` JSON
  export/import to backup custom hosts, schedule settings, and custom filter
  sources.
- **Expanded Test Coverage.** Rust tests: **16 → 33**, Flutter unit & widget
  tests: **7 → 28**.

### 🔴 Android — Real DNS filtering (verified on device)

- **Native TUN → Rust → device pipeline wired end-to-end.** `AegisVpnService`
  now reads each IPv4 packet off the TUN, hands it to the Rust engine
  (`aegis_process_ip_packet` via a JNI bridge), and writes synthesized DNS
  replies back. Previously the read loop discarded every packet.
- **DNS-only tunnel routing.** Only the virtual DNS server (`10.0.0.3/32`) is
  routed into the TUN. Non-DNS traffic and the engine's own upstream lookups
  stay on the real network, so nothing loops and no `VpnService.protect()` is
  required.
- **Graceful native-absent fallback / crash fix.** `System.loadLibrary` ran in
  the service's static initializer and crashed the whole app on VPN start when
  `libaegis_core.so` was not bundled. It is now loaded defensively behind a
  `nativeAvailable` flag; the app falls back to simulation instead of crashing.
- **Reproducible native build.** A best-effort Gradle `preBuild` task compiles
  the Rust engine with `cargo-ndk` into `jniLibs` for all ABIs. It runs only
  when `cargo-ndk` is on `PATH`, so toolchain-less machines still build.

  > **Verified on an Android 34 emulator:** `doubleclick.net` and
  > `graph.facebook.com` resolve to a null address (blocked) while `github.com`
  > resolves to its real IP via DoH.

### 🟠 Rust core — Correctness fixes

- **DNS cache correctness.** The cache is now keyed by `(domain, qtype)` and
  stamps the current request's transaction id onto cached replies. Previously it
  returned a stale transaction id and ignored the record type, so clients
  rejected cached answers.
- **SafeSearch precision.** Rewrites now match an exact allow-list of search
  hostnames instead of a substring. `mail.google.com` / `drive.google.com` and
  look-alikes such as `google.com.attacker.net` are no longer hijacked.
- **Whitelist covers subdomains + removal wired.** Whitelisting `facebook.com`
  now also allows `graph.facebook.com`. New `aegis_remove_whitelist` /
  `aegis_remove_blacklist` FFI exports are wired through Dart and the provider,
  so removing an entry in the UI actually reaches the engine.
- **DNS-over-HTTPS upstream (RFC 8484).** Cleartext UDP:53 forwarding was
  replaced with a DoH `POST` (`application/dns-message`). The endpoint is an
  IP literal (`https://1.1.1.1/dns-query`) on purpose — resolving a hostname
  here would recurse into our own captured resolver and deadlock.
- **New `packet` module.** Minimal IPv4/UDP parsing, reply reassembly and RFC
  1071 checksum, fully unit-tested.
- **JNI bridge** (`nativeProcessPacket`) for the Android service.
- **Dependency cleanup.** Removed unused `tokio`, `aho-corasick`, `regex`,
  `parking_lot`.
- Rust tests: **6 → 16**, no compiler warnings.

### 🟡 Flutter / Dart

- **Fallback matching fixed.** The pure-Dart fallback matched domains by
  substring (`adnxs.com` blocked `myadnxs.com`). It now matches a domain or its
  subdomains only.
- **Removal wiring + single source of truth.** `removeWhitelist` /
  `removeBlacklist` added; the FFI stub kept in sync with the native bindings;
  seed allow/deny lists are pushed into the engine on startup so the UI and the
  engine agree.
- **Deprecation sweep.** `withOpacity` → `withValues`, `activeColor` →
  `activeThumbColor`. `flutter analyze`: **20 issues → 0**.
- Removed the unused `flutter_rust_bridge` dependency.
- Dart tests: **3 → 5**.

### 🍎 iOS — Partial (needs macOS/Xcode to finish)

- Fixed invalid `fn` keyword (Rust syntax) → `func`; the packet tunnel did not
  compile before.
- The `readPackets` loop now runs each packet through `aegis_process_ip_packet`
  and writes replies back instead of discarding them; the engine C ABI is
  declared in the bridging header.
- **Full integration code prepared** (assembled on a Mac — see
  [`ios/IOS_SETUP.md`](ios/IOS_SETUP.md)): the `PacketTunnelProvider` moved to a
  dedicated `ios/PacketTunnel/` extension folder with DNS-only routing that
  mirrors Android; `VpnManager.swift` wiring the `com.aegisnet/vpn` channel to
  `NETunnelProviderManager`; app + extension entitlements; the extension
  `Info.plist`; and `ios/build_rust_ios.sh` to produce `AegisCore.xcframework`.
- **Rust core verified to cross-compile for iOS** (device + simulator) on a
  macOS CI runner (`.github/workflows/ios.yml`).
- **Still requires macOS + a paid Apple Developer account:** creating the
  Network Extension target, capabilities/provisioning, and linking the
  framework. Runtime testing needs a real iPhone.

### 🧹 Housekeeping

- Confirmed the prebuilt `aegis_core.dll` is git-ignored and untracked.

### 🩹 iOS shell fixes (static review — not yet compiled on a Mac)

- **The VPN channel was never registered.** `AppDelegate` wired
  `com.aegisnet/vpn` from `didFinishLaunchingWithOptions:` via
  `window?.rootViewController`, but this project uses the UIScene lifecycle
  (`SceneDelegate` + `UIApplicationSceneManifest`), where no scene has connected
  at launch and `window` is still nil. Registration moved to
  `didInitializeImplicitFlutterEngine`, which runs before any scene connects.
- **The UI no longer claims protection it does not have.** `AegisBridge.startVpn`
  treated `MissingPluginException` as success, so the missing registration above
  surfaced as a green "protected" dashboard with no tunnel running. Missing
  handlers now count as failure on Android/iOS and remain a no-op only on
  web/desktop, where there is no native side by design. Covered by a regression
  test; Dart tests: **5 → 7**.
- **`ios/Runner.xcworkspace/` was gitignored, which broke every fresh iOS build.**
  The whole directory was excluded in `.gitignore`, so a clean checkout had no
  workspace: `flutter build ios` aborted with *"An error occurred when adding
  Swift Package Manager integration: Exception: Xcode workspace not found"*, and
  anyone cloning on a Mac had to open `Runner.xcodeproj` directly — where the
  generated Swift package cannot be resolved, producing *"Missing package product
  'FlutterGeneratedPluginSwiftPackage'"*. Both reported errors came from this one
  line. The workspace is part of the Flutter template and is now committed.
- **CI stops swallowing iOS build failures.** The `flutter build ios` step is no
  longer `continue-on-error` (the job stays non-blocking), the pointless
  `--no-enable-swift-package-manager` step is gone — `Runner.xcodeproj` is a
  Swift Package Manager project — and the generated
  `ios/Flutter/ephemeral/Packages` state is dumped before the build to diagnose
  "Missing package product 'FlutterGeneratedPluginSwiftPackage'".

## Known follow-ups

- iOS: complete the Network Extension target, entitlements and static-lib
  linkage listed above.
- **iOS: the extension gets its own copy of the engine.** Runner and PacketTunnel
  are separate processes and the Rust engine keeps state in process-local
  globals, so rules pushed from Dart never reach the code doing the filtering.
  Needs a shared-state design over the already-declared App Group — see
  [`ios/IOS_SETUP.md`](ios/IOS_SETUP.md).
- **iOS: link `AegisCore.xcframework` into Runner too**, not just PacketTunnel;
  `DynamicLibrary.process()` finds nothing otherwise and the app silently uses
  placeholder rules and statistics.
- Android: the upstream DoH call is synchronous on the tunnel thread; a
  thread-pool/async path would improve throughput under load.
