import 'daily_window.dart';

/// A service that can be blocked as a whole.
class BlockableService {
  /// Kept in preferences and backups, so it must not be renamed.
  final String id;

  /// The service's own name, the same in every language.
  final String name;

  /// Each stands for itself and everything under it.
  final List<String> domains;

  /// Names under [domains] that stay open because other services need them.
  final List<String> keepOpen;

  const BlockableService({
    required this.id,
    required this.name,
    required this.domains,
    this.keepOpen = const [],
  });
}

/// The services offered, each with the domains only it uses.
///
/// Chosen by hand from the MIT-licensed v2fly/domain-list-community project
/// (notice in assets/licenses/service_domains.txt) and checked in December
/// 2026 against the name servers behind each domain and the names the
/// services' own sites load (not Reddit and Roblox, whose sites could not be
/// reached). The sources of single choices are given below.
///
/// A domain that something else needs too is left out, even when the service
/// uses it: blocking a service must not break another one. That is why
/// Facebook is not offered ("Log in with Facebook" in other apps uses the same
/// names) and why shared hosting, such as Akamai or CloudFront names, is not
/// listed.
const List<BlockableService> blockableServices = [
  BlockableService(
    id: 'tiktok',
    name: 'TikTok',
    // Without the ByteDance names CapCut and Lemon8 use as well.
    domains: [
      'tiktok.com',
      'tiktokv.com',
      'tiktokv.us',
      'tiktokv.eu',
      'tiktokcdn.com',
      'tiktokcdn-us.com',
      'tiktokcdn-eu.com',
      'tiktokeu-cdn.com',
      'tiktok-row.net',
      'tiktokw.us',
      'tiktokw.eu',
      'ttwstatic.com',
      'ttlivecdn.com',
      'musical.ly',
      'muscdn.com',
    ],
  ),
  BlockableService(
    id: 'youtube',
    name: 'YouTube',
    // The names Google gives for managing YouTube on a network
    // (knowledge.workspace.google.com, "Control YouTube content available to
    // users"), the short links, YouTube Kids and the video servers.
    //
    // Left out: ytimg.com, which Google lists for Drive ("Drive and Sites
    // firewall and proxy settings"), ggpht.com, which it lists for Android
    // apps (support.google.com/chrome/a/answer/6334001), and
    // youtubeeducation.com, the player for schools.
    domains: [
      'youtube.com',
      'youtu.be',
      'youtube-nocookie.com',
      'youtubekids.com',
      'googlevideo.com',
      'youtubei.googleapis.com',
      'youtube.googleapis.com',
      'youtubeembeddedplayer.googleapis.com',
    ],
    // Signing in to any Google service passes through it.
    keepOpen: ['accounts.youtube.com'],
  ),
  BlockableService(
    id: 'instagram',
    name: 'Instagram / Threads',
    // Without fbcdn.net, which Facebook and its login use.
    domains: [
      'instagram.com',
      'cdninstagram.com',
      'ig.me',
      'threads.com',
      'threads.net',
    ],
  ),
  BlockableService(
    id: 'snapchat',
    name: 'Snapchat',
    domains: [
      'snapchat.com',
      'sc-cdn.net',
      'sc-gw.com',
      'sc-static.net',
    ],
  ),
  BlockableService(
    id: 'x',
    name: 'X (Twitter)',
    // Without t.co, the short links other sites and mails carry.
    domains: [
      'x.com',
      'twitter.com',
      'twimg.com',
      'pscp.tv',
      'periscope.tv',
    ],
  ),
  BlockableService(
    id: 'discord',
    name: 'Discord',
    domains: [
      'discord.com',
      'discord.gg',
      'discord.media',
      'discordapp.com',
      'discordapp.net',
    ],
  ),
  BlockableService(
    id: 'reddit',
    name: 'Reddit',
    domains: [
      'reddit.com',
      'redd.it',
      'redditmedia.com',
      'redditstatic.com',
    ],
  ),
  BlockableService(
    id: 'twitch',
    name: 'Twitch',
    // Without live-video.net, Amazon's streaming service for any site.
    domains: [
      'twitch.tv',
      'ttvnw.net',
      'jtvnw.net',
      'twitchcdn.net',
      'twitchsvc.net',
      'ext-twitch.tv',
    ],
  ),
  BlockableService(
    id: 'netflix',
    name: 'Netflix',
    // Without fast.com, the speed test.
    domains: [
      'netflix.com',
      'netflix.net',
      'nflxext.com',
      'nflximg.com',
      'nflximg.net',
      'nflxsearch.net',
      'nflxso.net',
      'nflxvideo.net',
    ],
  ),
  BlockableService(
    id: 'roblox',
    name: 'Roblox',
    domains: [
      'roblox.com',
      'rbxcdn.com',
      'rbxinfra.net',
      'rbxtrk.com',
      'rbx.com',
    ],
  ),
];

final Map<String, BlockableService> _byId = {
  for (final service in blockableServices) service.id: service,
};

final Map<String, BlockableService> _byDomain = {
  for (final service in blockableServices)
    for (final domain in service.domains) domain: service,
};

final Map<String, BlockableService> _byOpenName = {
  for (final service in blockableServices)
    for (final domain in service.keepOpen) domain: service,
};

BlockableService? serviceById(String id) => _byId[id];

T? _covering<T>(Map<String, T> byDomain, String domain) {
  var zone = domain.trim().toLowerCase();
  if (zone.endsWith('.')) zone = zone.substring(0, zone.length - 1);
  while (true) {
    final found = byDomain[zone];
    if (found != null) return found;
    final dot = zone.indexOf('.');
    if (dot < 0) return null;
    zone = zone.substring(dot + 1);
  }
}

/// The service that blocking [domain] belongs to, or null.
BlockableService? serviceOf(String domain) =>
    isKeptOpen(domain) ? null : _covering(_byDomain, domain);

/// Whether [domain] is a name of a service that stays open while the service
/// is blocked, because others need it.
bool isKeptOpen(String domain) => _covering(_byOpenName, domain) != null;

/// Whether going from one allowed time to another (null: blocked all day)
/// allows any minute that was not allowed before.
bool windowLoosens(DailyWindow? before, DailyWindow? after) {
  if (after == null) return false;
  for (var minute = 0; minute < DailyWindow.minutesPerDay; minute++) {
    if (after.containsMinute(minute) &&
        !(before?.containsMinute(minute) ?? false)) {
      return true;
    }
  }
  return false;
}

/// The blocked services: `tiktok=always,roblox=1020-1140`.
const String prefServiceRules = 'service_rules';

/// What the Android service watches the clock for while the app is closed, as
/// `1020-1140:0,...`: each daily time that matters, and whether it is applied.
/// 0 is no and 1 is yes; a larger number is yes until that Unix second. A
/// plain string under the "flutter." prefix, read by TimeWindows.kt.
const String prefTimeWindows = 'time_windows';

const String _allDay = 'always';

/// Longer than any list of the services above; more is not ours.
const int maxServiceRulesLength = 4096;

String encodeServiceRules(Map<String, DailyWindow?> rules) => [
      for (final MapEntry(key: id, value: window) in rules.entries)
        '$id=${window?.encode() ?? _allDay}',
    ].join(',');

/// Service id to allowed time (null: blocked all day). A service this version
/// does not know is skipped. A known one whose time cannot be read is blocked
/// all day, so a damaged value never opens what was blocked.
Map<String, DailyWindow?> decodeServiceRules(String? stored) {
  if (stored == null || stored.length > maxServiceRulesLength) return {};
  final rules = <String, DailyWindow?>{};
  for (final item in stored.split(',')) {
    final at = item.indexOf('=');
    if (at < 0) continue;
    final id = item.substring(0, at);
    if (!_byId.containsKey(id)) continue;
    final window = DailyWindow.parse(item.substring(at + 1));
    rules[id] = window == null || window.isEmpty ? null : window;
  }
  return rules;
}
