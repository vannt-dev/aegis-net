import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../providers/app_info.dart';
import '../providers/block_reason.dart';
import '../providers/daily_history.dart';
import '../providers/network_rule.dart';
import '../services/desktop_dns_proxy.dart';
import 'ffi_bindings.dart';

class AegisBridge {
  static const MethodChannel _vpnChannel = MethodChannel('com.aegisnet/vpn');
  static bool _useNativeFfi = false;
  static bool _engineInitialized = false;

  /// Whether [initEngine] has run; native calls made before it are lost.
  @visibleForTesting
  static bool get debugEngineInitialized => _engineInitialized;

  @visibleForTesting
  static void debugResetEngine() => _engineInitialized = false;

  /// App Group container shared with the iOS PacketTunnel extension. Null
  /// everywhere else, and on iOS until the native side hands it over.
  static String? _sharedContainerPath;

  /// Only iOS splits the engine across two processes, so only iOS needs the
  /// snapshot files. Android runs the tunnel in-process and Dart mutations
  /// already reach the filtering code directly.
  static bool get _usesSharedContainer =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Android and iOS are the only platforms that ship a real tunnel. Everywhere
  /// else (web, desktop) the app runs as a demo with no native side, so a
  /// missing channel there is expected rather than a failure.
  static bool get _expectsNativeTunnel =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  // Memory fallback state
  static final Set<String> _whitelistedDomains = {};
  static final Set<String> _blacklistedDomains = {};
  // Timed allows for when the native engine is not loaded: domain -> expiry.
  static final Map<String, DateTime> _temporaryAllows = {};
  static final Set<String> _loadedRules = {
    'doubleclick.net',
    'googleadservices.com',
    'ads.facebook.com',
    'aniview.com',
    'adnxs.com',
    'adcolony.com',
    'unityads.unity3d.com',
    'vungle.com',
    'applovin.com',
    'mopub.com'
  };

  static int _totalQueries = 1420;
  static int _blockedQueries = 385;

  /// Initialize Aegis Core Engine (Attempts native FFI load first)
  static Future<bool> initEngine() async {
    _useNativeFfi = AegisNativeBindings.initNativeLibrary();
    _engineInitialized = true;
    if (_usesSharedContainer) {
      await _resolveSharedContainer();
    }
    return true;
  }

  /// Ask the native side for the App Group container path — only Swift can
  /// resolve it — then seed it with the current settings so a tunnel started
  /// later has something to load.
  static Future<void> _resolveSharedContainer() async {
    try {
      _sharedContainerPath =
          await _vpnChannel.invokeMethod<String>('getSharedContainerPath');
    } on MissingPluginException {
      _sharedContainerPath = null;
    } catch (_) {
      _sharedContainerPath = null;
    }
    publishSettings();
  }

  static String? _sharedFile(String name) {
    final base = _sharedContainerPath;
    return base == null ? null : '$base/$name';
  }

  /// Where downloaded filter lists have to be written so the iOS tunnel
  /// extension can read them. Null when there is no shared container, which is
  /// every platform except iOS.
  static String? get sharedContainerPath => _sharedContainerPath;

  /// File name the extension expects for a category's filter list.
  static String rulesFileNameFor(int categoryId) => 'rules_$categoryId.txt';

  static Timer? _publishTimer;

  /// Write the engine's settings where the tunnel extension will find them, and
  /// nudge a running tunnel to reload. Without this the extension keeps
  /// filtering with whatever it loaded when it started.
  ///
  /// Mutations arrive in bursts — seeding the stored allow/deny lists calls this
  /// once per domain — so writes are coalesced rather than run per call.
  static void publishSettings() {
    if (!_useNativeFfi || !_usesSharedContainer) return;
    _publishTimer?.cancel();
    _publishTimer =
        Timer(const Duration(milliseconds: 250), _publishSettingsNow);
  }

  static void _publishSettingsNow() {
    _publishTimer = null;
    final path = _sharedFile('settings.json');
    if (path == null) return;

    if (AegisNativeBindings.exportSettings(path) == 0) {
      notifyTunnelReload();
    }
  }

  /// Ask a running tunnel to re-read everything in the shared container. Also
  /// used after downloaded filter lists are written, which do not go through
  /// the settings snapshot.
  static void notifyTunnelReload() {
    if (!_usesSharedContainer) return;
    unawaited(
      _vpnChannel.invokeMethod('reloadTunnelConfig').catchError((_) => null),
    );
  }

  /// Why the last [startVpn] failed, as reported by the native side, or null
  /// after a successful start. Vendor ROMs (MIUI in particular) refuse the
  /// tunnel in ways the app cannot work around, so the reason has to reach the
  /// user rather than being swallowed into a bare `false`.
  static String? lastVpnError;

  /// Start Local VPN Tunnel / Desktop DNS Proxy
  static Future<bool> startVpn({
    List<String> bypassApps = const [],
    bool interceptHardcodedDns = true,
  }) async {
    try {
      final bool success = await _vpnChannel.invokeMethod('startVpn', {
        'bypassApps': bypassApps,
        'interceptHardcodedDns': interceptHardcodedDns,
      });
      lastVpnError = success ? null : 'tunnel_refused';
      return success;
    } on MissingPluginException {
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.windows ||
              defaultTargetPlatform == TargetPlatform.macOS ||
              defaultTargetPlatform == TargetPlatform.linux)) {
        final started = await startDesktopDnsProxy();
        lastVpnError = started ? null : 'desktop_proxy_failed';
        return started;
      }
      lastVpnError = _expectsNativeTunnel ? 'no_native_handler' : null;
      return !_expectsNativeTunnel;
    } on PlatformException catch (e) {
      // The native side names the failure: consent_dialog_unavailable,
      // consent_denied, tunnel_not_established, tunnel_start_timeout, ...
      lastVpnError = e.code;
      return false;
    } catch (e) {
      lastVpnError = e.toString();
      return false;
    }
  }

  /// Tell the tunnel that the engine has the saved settings and lists. After
  /// a start in a new process it holds lookups back until then, instead of
  /// answering them with the built-in rules alone (Android only).
  static Future<void> engineFilled() async {
    try {
      await _vpnChannel.invokeMethod('engineFilled');
    } catch (_) {}
  }

  /// Opens the system's Private DNS settings. Buried several levels deep on
  /// most ROMs, so pointing the user at it beats describing the path.
  static Future<void> openPrivateDnsSettings() async {
    try {
      await _vpnChannel.invokeMethod('openPrivateDnsSettings');
    } catch (_) {}
  }

  /// Tell the running tunnel that the networks protection applies on
  /// changed, so it looks at the network in use again (Android only).
  static Future<void> applyNetworkRule() async {
    try {
      await _vpnChannel.invokeMethod('applyNetworkRule');
    } catch (_) {}
  }

  /// What the app may do with location, which reading the name of the Wi-Fi
  /// network takes. Empty where there is no native handler.
  static Future<LocationAccess> getLocationAccess() async {
    try {
      final raw = await _vpnChannel
          .invokeMapMethod<String, dynamic>('getLocationAccess');
      return LocationAccess.fromMap(raw ?? const {});
    } catch (_) {
      return LocationAccess.unknown;
    }
  }

  /// Ask for location access, while the app is in use or, with
  /// [background], all the time. Answers with the access the user left.
  static Future<LocationAccess> requestLocationAccess(
      {bool background = false}) async {
    try {
      final raw = await _vpnChannel.invokeMapMethod<String, dynamic>(
          'requestLocationAccess', {'background': background});
      return LocationAccess.fromMap(raw ?? const {});
    } catch (_) {
      return LocationAccess.unknown;
    }
  }

  /// The name of the Wi-Fi network in use, or null when there is none or it
  /// cannot be read.
  static Future<String?> currentWifiSsid() async {
    try {
      return await _vpnChannel.invokeMethod<String>('currentWifiSsid');
    } catch (_) {
      return null;
    }
  }

  /// Everything the native side can observe about why filtering may not be
  /// working on this device (consent state, tunnel state, engine presence,
  /// Private DNS mode). Empty where there is no native handler.
  static Future<Map<String, dynamic>> getVpnDiagnostics() async {
    try {
      final raw = await _vpnChannel
          .invokeMapMethod<String, dynamic>('getVpnDiagnostics');
      return raw ?? <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  /// Replaces the channel call in tests.
  @visibleForTesting
  static Future<Map<int, AppInfo>> Function(List<int> uids)?
      debugResolveAppsOverride;

  /// Names for the UIDs in the per-app statistics, or null when the call
  /// failed (no such call on desktop and iOS, or a channel error) so the
  /// caller can ask again later.
  static Future<Map<int, AppInfo>?> resolveApps(List<int> uids) async {
    if (uids.isEmpty) return {};
    try {
      final override = debugResolveAppsOverride;
      if (override != null) return await override(uids);
      final raw = await _vpnChannel.invokeListMethod<Map<dynamic, dynamic>>(
          'resolveApps', {'uids': uids});
      return {
        for (final map in raw ?? const <Map<dynamic, dynamic>>[])
          (map['uid'] as num?)?.toInt() ?? AppInfo.unknownUid:
              AppInfo.fromMap(map),
      };
    } catch (_) {
      return null;
    }
  }

  /// Replaces the channel call in tests.
  @visibleForTesting
  static Future<Map<String, String>> Function()? debugTakeNewAppChoicesOverride;

  /// Choices the tunnel service gave newly installed apps (package to
  /// "filter", "exclude" or "block"), handed over once. Empty off Android
  /// or when the call fails.
  static Future<Map<String, String>> takeNewAppChoices() async {
    try {
      final override = debugTakeNewAppChoicesOverride;
      if (override != null) return await override();
      if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
        return {};
      }
      final raw = await _vpnChannel
          .invokeMapMethod<String, dynamic>('takeNewAppChoices');
      return {
        for (final entry in (raw ?? const <String, dynamic>{}).entries)
          if (entry.value is String) entry.key: entry.value as String,
      };
    } catch (_) {
      return {};
    }
  }

  /// Replaces the channel call in tests.
  @visibleForTesting
  static Future<Map<String, int>> Function(List<String> packages)?
      debugResolvePackageUidsOverride;

  /// The UID each installed package runs under. A package that is not
  /// installed is left out; null means the call itself failed (no such call
  /// on desktop and iOS, or a channel error).
  static Future<Map<String, int>?> resolvePackageUids(
      List<String> packages) async {
    if (packages.isEmpty) return {};
    try {
      final override = debugResolvePackageUidsOverride;
      if (override != null) return await override(packages);
      final raw = await _vpnChannel.invokeMapMethod<String, dynamic>(
          'resolvePackageUids', {'packages': packages});
      return {
        for (final entry in (raw ?? const <String, dynamic>{}).entries)
          if (entry.value is num) entry.key: (entry.value as num).toInt(),
      };
    } catch (_) {
      return null;
    }
  }

  @visibleForTesting
  static void Function(List<int> uids)? debugSetBlockedUidsOverride;

  /// Refuse every lookup made by these apps (Android UIDs); replaces the
  /// previous list.
  static void setBlockedUids(List<int> uids) {
    final override = debugSetBlockedUidsOverride;
    if (override != null) {
      override(uids);
      return;
    }
    if (_useNativeFfi) {
      AegisNativeBindings.setBlockedUids(uids);
    }
  }

  /// Stop Local VPN Tunnel / Desktop DNS Proxy
  static Future<bool> stopVpn() async {
    try {
      final bool success = await _vpnChannel.invokeMethod('stopVpn');
      return success;
    } on MissingPluginException {
      stopDesktopDnsProxy();
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Ask the running tunnel to stop filtering until [until] and to filter
  /// again by itself then, even if the app has been closed meanwhile.
  ///
  /// False when the tunnel cannot: it is not up, or the platform has no such
  /// call (iOS, desktop). The caller then stops the tunnel instead.
  static Future<bool> pauseVpn(DateTime until) async {
    try {
      return await _vpnChannel.invokeMethod<bool>(
              'pauseVpn', {'until': until.millisecondsSinceEpoch}) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// End a pause started with [pauseVpn] now, with these settings. False
  /// when no tunnel is up to resume; the caller then starts one.
  static Future<bool> resumeVpn({
    List<String> bypassApps = const [],
    bool interceptHardcodedDns = true,
  }) async {
    try {
      return await _vpnChannel.invokeMethod<bool>('resumeVpn', {
            'bypassApps': bypassApps,
            'interceptHardcodedDns': interceptHardcodedDns,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Where the desktop resolver ended up, or null when it is not running.
  /// Desktop has no VpnService equivalent, so this never means the machine is
  /// protected — only that queries sent here are filtered.
  static DesktopProxyStatus? desktopProxyStatus;

  /// Starts the local DNS resolver used on desktop.
  static Future<bool> startDesktopDnsProxy() async {
    final status = await DesktopDnsProxy.start();
    desktopProxyStatus = status.running ? status : null;
    return status.running;
  }

  /// Stops the local desktop resolver.
  static void stopDesktopDnsProxy() {
    desktopProxyStatus = null;
    unawaited(DesktopDnsProxy.stop());
  }

  /// Load raw rules text into engine. [categoryId] follows the same mapping
  /// as [setCategory] (0: Ads, 1: Trackers, 2: Malware, 3: Adult); defaults to
  /// Ads since that's what every current caller loads. [listId] is the filter
  /// list's id, so the log can say which list blocked a domain.
  static final _hostsLine = RegExp(r'^(?:0\.0\.0\.0|127\.0\.0\.1)\s+(\S+)$');

  /// [loadRulesText] without holding up the screen: the native engine reads
  /// the list on a background isolate.
  static Future<int> loadRulesTextInBackground(String content,
      {int categoryId = 0, String? listId}) async {
    if (_useNativeFfi) {
      try {
        final count = await AegisNativeBindings.loadRulesInBackground(
            content, categoryId, listId);
        if (count != null) return count;
      } catch (e) {
        debugPrint('[AegisBridge] background list load failed: $e');
      }
    }
    return loadRulesText(content, categoryId: categoryId, listId: listId);
  }

  static int loadRulesText(String content,
      {int categoryId = 0, String? listId}) {
    if (_useNativeFfi) {
      if (listId != null) {
        final count =
            AegisNativeBindings.loadRulesFromList(content, categoryId, listId);
        if (count != null) return count;
      }
      return AegisNativeBindings.loadRules(content, categoryId);
    } else {
      int added = 0;
      for (final line in content.split('\n')) {
        var trimmed = line.trim();
        if (trimmed.isNotEmpty &&
            !trimmed.startsWith('#') &&
            !trimmed.startsWith('!')) {
          // A hosts line ("0.0.0.0 ads.example.com") blocks the name, as it
          // does in the native engine; imported lists are saved this way.
          final hosts = _hostsLine.firstMatch(trimmed);
          if (hosts != null) trimmed = hosts.group(1)!;
          _loadedRules.add(trimmed.toLowerCase());
          added++;
        }
      }
      return added;
    }
  }

  /// Put [lists] in the place of every filter list loaded before; with none,
  /// only the engine's built-in seeds are left. The user's allow/deny lists
  /// and host overrides survive. Returns the number of rules loaded.
  ///
  /// Names on the old lists stay blocked until the new ones are ready.
  /// Reading them takes seconds, and clearing the engine first let everything
  /// through for that long, at every start of the app and every sync.
  static Future<int> replaceDownloadedRules(
      List<({String content, int categoryId, String listId})> lists) async {
    if (_useNativeFfi) {
      try {
        final count =
            await AegisNativeBindings.replaceDownloadedRulesInBackground(lists);
        if (count != null) return count;
      } catch (e) {
        debugPrint('[AegisBridge] could not replace the lists at once: $e');
      }
      // An engine that predates the call: clear and load, with the gap.
    }
    clearDownloadedRules();
    var total = 0;
    for (final (:content, :categoryId, :listId) in lists) {
      total += _useNativeFfi
          ? await loadRulesTextInBackground(content,
              categoryId: categoryId, listId: listId)
          : loadRulesText(content, categoryId: categoryId, listId: listId);
    }
    return total;
  }

  /// Drop every rule that came from a downloaded filter list, restoring the
  /// engine's built-in seeds. The user's allow/deny lists and host overrides
  /// survive. To load lists again, use [replaceDownloadedRules].
  static void clearDownloadedRules() {
    if (_useNativeFfi) {
      AegisNativeBindings.clearDownloadedRules();
    } else {
      _loadedRules.clear();
    }
  }

  /// Check if a domain is blocked by current rule engine
  static bool isDomainBlocked(String domain) {
    final clean = domain.trim().toLowerCase();
    if (_useNativeFfi) {
      return AegisNativeBindings.isDomainBlocked(clean);
    } else {
      if (_matchesRuleSet(_whitelistedDomains, clean)) return false;
      if (_temporarilyAllowed(clean)) return false;
      if (_matchesRuleSet(_blacklistedDomains, clean)) return true;
      return _matchesRuleSet(_loadedRules, clean);
    }
  }

  /// Replaces the engine in widget tests.
  @visibleForTesting
  static DomainVerdict Function(String domain)? debugExplainDomainOverride;

  /// Whether a lookup of [domain] would be blocked right now, and why. Checks
  /// the current rules only; nothing is sent to the network.
  static DomainVerdict explainDomain(String domain) {
    final clean = domain.trim().toLowerCase();
    final override = debugExplainDomainOverride;
    if (override != null) return override(clean);

    if (_useNativeFfi) {
      final json = AegisNativeBindings.explainDomainJson(clean);
      if (json != null) {
        try {
          return DomainVerdict.fromJson(jsonDecode(json));
        } catch (_) {}
      }
      // An engine from before this call can still say yes or no.
      return DomainVerdict(
        domain: clean,
        blocked: AegisNativeBindings.isDomainBlocked(clean),
      );
    }

    if (_matchesRuleSet(_whitelistedDomains, clean)) {
      return DomainVerdict(domain: clean, blocked: false, reason: 'allowlist');
    }
    if (_temporarilyAllowed(clean)) {
      return DomainVerdict(domain: clean, blocked: false, reason: 'allowlist');
    }
    if (_matchesRuleSet(_blacklistedDomains, clean)) {
      return DomainVerdict(domain: clean, blocked: true, reason: 'custom_rule');
    }
    if (_matchesRuleSet(_loadedRules, clean)) {
      return DomainVerdict(domain: clean, blocked: true, reason: 'ads');
    }
    return DomainVerdict(domain: clean, blocked: false);
  }

  /// Returns true when [domain] equals a rule in [rules] or is a subdomain of
  /// one. Substring matching is deliberately avoided so that `myadnxs.com` is
  /// not caught by the rule `adnxs.com`.
  static bool _matchesRuleSet(Set<String> rules, String domain) {
    if (rules.contains(domain)) return true;
    return rules.any((rule) => domain.endsWith('.$rule'));
  }

  /// Add domain to Whitelist
  static void addWhitelist(String domain) {
    final clean = domain.trim().toLowerCase();
    if (_useNativeFfi) {
      AegisNativeBindings.addWhitelist(clean);
    }
    _whitelistedDomains.add(clean);
    _blacklistedDomains.remove(clean);
    publishSettings();
  }

  /// The clock timed allows run out by when the native engine is not loaded.
  @visibleForTesting
  static DateTime Function() debugNow = DateTime.now;

  /// Drop the allow and block lists kept for when the native engine is not
  /// loaded, which outlive one test.
  @visibleForTesting
  static void debugForgetRules() {
    _whitelistedDomains.clear();
    _blacklistedDomains.clear();
    _temporaryAllows.clear();
  }

  static bool _temporarilyAllowed(String domain) {
    final now = debugNow();
    _temporaryAllows.removeWhere((_, until) => !until.isAfter(now));
    return _matchesRuleSet(_temporaryAllows.keys.toSet(), domain);
  }

  /// Allow [domain] and its subdomains until [until]. The engine forgets it
  /// on its own once the time is up; [removeWhitelist] ends it early.
  static void addWhitelistUntil(String domain, DateTime until) {
    final clean = domain.trim().toLowerCase();
    if (_useNativeFfi) {
      AegisNativeBindings.addWhitelistUntil(
          clean, until.millisecondsSinceEpoch ~/ 1000);
    }
    _temporaryAllows[clean] = until;
    publishSettings();
  }

  /// Add domain to Blacklist
  static void addBlacklist(String domain) {
    final clean = domain.trim().toLowerCase();
    if (_useNativeFfi) {
      AegisNativeBindings.addBlacklist(clean);
    }
    _blacklistedDomains.add(clean);
    _whitelistedDomains.remove(clean);
    publishSettings();
  }

  /// Remove domain from Whitelist
  static void removeWhitelist(String domain) {
    final clean = domain.trim().toLowerCase();
    if (_useNativeFfi) {
      AegisNativeBindings.removeWhitelist(clean);
    }
    _whitelistedDomains.remove(clean);
    _temporaryAllows.remove(clean);
    publishSettings();
  }

  /// Remove domain from Blacklist
  static void removeBlacklist(String domain) {
    final clean = domain.trim().toLowerCase();
    if (_useNativeFfi) {
      AegisNativeBindings.removeBlacklist(clean);
    }
    _blacklistedDomains.remove(clean);
    publishSettings();
  }

  static final Map<String, String> _customHosts = {};

  /// Add custom DNS host mapping (Local DNS Override e.g. domain -> IP)
  static void addCustomHost(String domain, String ip) {
    final cleanDomain = domain.trim().toLowerCase();
    final cleanIp = ip.trim();
    if (_useNativeFfi) {
      AegisNativeBindings.addCustomHost(cleanDomain, cleanIp);
    }
    _customHosts[cleanDomain] = cleanIp;
    publishSettings();
  }

  /// Remove custom DNS host mapping
  static void removeCustomHost(String domain) {
    final cleanDomain = domain.trim().toLowerCase();
    if (_useNativeFfi) {
      AegisNativeBindings.removeCustomHost(cleanDomain);
    }
    _customHosts.remove(cleanDomain);
    publishSettings();
  }

  static Map<String, String> get customHosts => Map.unmodifiable(_customHosts);

  /// Enable/disable a rule category on the engine.
  /// (0: Ads, 1: Trackers, 2: Malware, 3: Adult)
  static void setCategory(int categoryId, bool enabled) {
    final override = debugSetCategoryOverride;
    if (override != null) {
      override(categoryId, enabled);
      return;
    }
    if (_useNativeFfi) {
      AegisNativeBindings.setCategory(categoryId, enabled);
    }
    publishSettings();
  }

  @visibleForTesting
  static void Function(bool enabled)? debugSetBlockDohHostsOverride;

  /// Block public DNS-over-HTTPS endpoint names in the engine.
  static void setBlockDohHosts(bool enabled) {
    final override = debugSetBlockDohHostsOverride;
    if (override != null) {
      override(enabled);
      return;
    }
    if (_useNativeFfi) {
      AegisNativeBindings.setBlockDohHosts(enabled);
    }
    publishSettings();
  }

  @visibleForTesting
  static void Function(bool enabled)? debugSetAliasBlockingOverride;

  /// Block a domain whose address is an alias of a blocked tracker.
  static void setAliasBlocking(bool enabled) {
    final override = debugSetAliasBlockingOverride;
    if (override != null) {
      override(enabled);
      return;
    }
    if (_useNativeFfi) {
      AegisNativeBindings.setCnameUncloaking(enabled);
    }
    publishSettings();
  }

  @visibleForTesting
  static void Function(bool enabled)? debugSetBlockIdnDomainsOverride;

  /// Block internationalized (look-alike) domain names unless allowed.
  static void setBlockIdnDomains(bool enabled) {
    final override = debugSetBlockIdnDomainsOverride;
    if (override != null) {
      override(enabled);
      return;
    }
    if (_useNativeFfi) {
      AegisNativeBindings.setBlockIdnDomains(enabled);
    }
    publishSettings();
  }

  @visibleForTesting
  static void Function(int level)? debugSetYoutubeRestrictionOverride;

  /// YouTube Restricted Mode: 0 off, 1 moderate, 2 strict.
  static void setYoutubeRestriction(int level) {
    final override = debugSetYoutubeRestrictionOverride;
    if (override != null) {
      override(level);
      return;
    }
    if (_useNativeFfi) {
      AegisNativeBindings.setYoutubeRestriction(level);
    }
    publishSettings();
  }

  @visibleForTesting
  static void Function(int categoryId, bool enabled)? debugSetCategoryOverride;

  @visibleForTesting
  static void Function(String upstream)? debugSetUpstreamDnsOverride;

  /// Point the engine's upstream DoH resolver at a new host/IP/URL.
  static void setUpstreamDns(String upstream) {
    final override = debugSetUpstreamDnsOverride;
    if (override != null) {
      override(upstream);
      return;
    }
    if (_useNativeFfi) {
      AegisNativeBindings.setUpstreamDns(upstream);
    }
    publishSettings();
  }

  /// Get live filtering statistics summary
  static Map<String, dynamic> getStats() {
    if (_useNativeFfi) {
      // On iOS the tunnel runs in another process, so the only real counters
      // are the ones it publishes; adopt them before reading our own.
      if (_usesSharedContainer) {
        final statsPath = _sharedFile('stats.json');
        if (statsPath != null) {
          AegisNativeBindings.importStats(statsPath);
        }
      }

      final jsonStr = AegisNativeBindings.getStatsJson();
      if (jsonStr != null && jsonStr.isNotEmpty) {
        try {
          return jsonDecode(jsonStr);
        } catch (_) {}
      }
    }

    final total = _totalQueries;
    final blocked = _blockedQueries;
    final allowed = total - blocked;
    final rate = total > 0 ? (blocked / total) * 100 : 0.0;
    final savedBytes = blocked * 150 * 1024;

    return {
      'total_queries': total,
      'blocked_queries': blocked,
      'allowed_queries': allowed,
      'block_rate_percentage': rate,
      'estimated_data_saved_bytes': savedBytes,
    };
  }

  /// Replaces the engine's history in tests.
  @visibleForTesting
  static List<DayStat> Function()? debugDailyHistoryOverride;

  static int get _utcOffsetSeconds => DateTime.now().timeZoneOffset.inSeconds;

  /// Point the engine at the file the per-day history lives in, so it shows
  /// even before the tunnel has run in this process. Android only: the VPN
  /// service writes that file, and the screen reads the same one. Elsewhere
  /// the history covers this session only.
  static void Function(Map<String, dynamic> diagnostics)? _tunnelListener;

  /// Have [listener] called with the tunnel's diagnostics whenever the
  /// tunnel comes up, goes down, or starts or ends a pause, including from
  /// the notification or the home-screen widget (Android only).
  static void listenForTunnelState(
      void Function(Map<String, dynamic> diagnostics) listener) {
    _tunnelListener = listener;
    _listenToService();
  }

  static Future<void> Function()? _newAppChoicesListener;

  /// Have [listener] called when the tunnel service gave a new app a choice
  /// (Android only); it then takes it with [takeNewAppChoices].
  static void listenForNewAppChoices(Future<void> Function() listener) {
    _newAppChoicesListener = listener;
    _listenToService();
  }

  /// Stop calling [listener]; a listener set after it stays.
  static void stopListeningForNewAppChoices(Future<void> Function() listener) {
    if (_newAppChoicesListener == listener) _newAppChoicesListener = null;
  }

  static void _listenToService() {
    _vpnChannel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'tunnelStateChanged':
          final raw = call.arguments;
          if (raw is Map) _tunnelListener?.call(raw.cast<String, dynamic>());
        case 'newAppChoicesChanged':
          await _newAppChoicesListener?.call();
      }
      return null;
    });
  }

  /// Stop calling [listener]; a listener set after it stays.
  static void stopListeningForTunnelState(
      void Function(Map<String, dynamic> diagnostics) listener) {
    if (_tunnelListener == listener) _tunnelListener = null;
  }

  /// Hand the home-screen widget today's blocked count. [day] counts local
  /// days since 1970-01-01, so the widget can tell a count from yesterday.
  static Future<void> updateWidget(
      {required int day, required int blocked}) async {
    try {
      await _vpnChannel
          .invokeMethod('updateWidget', {'day': day, 'blocked': blocked});
    } catch (_) {
      // No widget outside Android.
    }
  }

  /// Post the notification and the widget again after a change in the app
  /// that they show (the app lock).
  static Future<void> refreshNativeUi() async {
    try {
      await _vpnChannel.invokeMethod('refreshNativeUi');
    } catch (_) {}
  }

  /// Let the user choose a blocklist file with the system picker. Null when
  /// the picker was closed without a choice; a [PlatformException] whose code
  /// says why when the file could not be read.
  static Future<({String? name, String text})?> pickBlocklistFile() async {
    final raw =
        await _vpnChannel.invokeMapMethod<String, dynamic>('pickBlocklistFile');
    if (raw == null) return null;
    return (name: raw['name'] as String?, text: raw['text'] as String? ?? '');
  }

  /// The app's private files directory on Android, where downloaded filter
  /// lists are kept between runs. Null on other platforms and in tests.
  static Future<String?> filesDirPath() async {
    if (!_useNativeFfi ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      return null;
    }
    try {
      return await _vpnChannel.invokeMethod<String>('getFilesDir');
    } catch (_) {
      return null;
    }
  }

  static Future<void> openHistory() async {
    if (!_useNativeFfi ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    try {
      final path = await _vpnChannel.invokeMethod<String>('getHistoryPath');
      if (path != null) {
        AegisNativeBindings.historyOpen(path, _utcOffsetSeconds);
      }
    } catch (_) {}
  }

  /// Stand in for the engine in tests; both answer whether it worked.
  @visibleForTesting
  static bool Function(int days)? debugSetHistoryRetentionOverride;
  @visibleForTesting
  static bool Function()? debugClearHistoryOverride;

  /// Whether the choice of [setHistoryRetention] can be offered: on Android,
  /// the one platform that saves a history, with an engine that knows it. On
  /// iOS the tunnel is another process, which this one cannot tell to forget
  /// what it has seen.
  static bool get historyRetentionSupported =>
      debugSetHistoryRetentionOverride != null ||
      (_useNativeFfi &&
          defaultTargetPlatform == TargetPlatform.android &&
          AegisNativeBindings.hasHistoryRetention);

  /// Keep the history for [days] days, or with 0 no domain name anywhere, only
  /// counts. What falls outside is deleted at once. False when the saved file
  /// could not be changed.
  static bool setHistoryRetention(int days) {
    final override = debugSetHistoryRetentionOverride;
    if (override != null) return override(days);
    if (!historyRetentionSupported) return false;
    return AegisNativeBindings.historySetRetention(days) == 0;
  }

  /// Delete the query log, the counters, the top lists and the history. False
  /// when the saved file could not be changed.
  static bool clearHistory() {
    final override = debugClearHistoryOverride;
    if (override != null) return override();
    if (!historyRetentionSupported) return false;
    return AegisNativeBindings.historyClear() == 0;
  }

  /// Per-day totals, newest first. Empty without an engine that keeps them.
  static List<DayStat> getDailyHistory() {
    final override = debugDailyHistoryOverride;
    if (override != null) return override();
    if (!_useNativeFfi) return const [];
    final json = AegisNativeBindings.getHistoryJson();
    if (json == null || json.isEmpty) return const [];
    try {
      return DayStat.listFromEngine(jsonDecode(json));
    } catch (_) {
      return const [];
    }
  }

  /// Get recent DNS query log items from native engine
  static List<Map<String, dynamic>> getRecentLogs({int limit = 50}) {
    if (_useNativeFfi) {
      final jsonStr = AegisNativeBindings.getRecentLogsJson(limit);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        try {
          final List<dynamic> list = jsonDecode(jsonStr);
          return list.cast<Map<String, dynamic>>();
        } catch (_) {}
      }
    }
    return [];
  }

  /// Record simulated query
  static void recordQuery(String domain, bool isBlocked) {
    _totalQueries++;
    if (isBlocked) _blockedQueries++;
  }
}
