import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../bridge/aegis_bridge.dart';
import 'app_info.dart';
import 'block_reason.dart';
import 'daily_history.dart';
import 'daily_window.dart';
import 'network_rule.dart';
import 'new_app_policy.dart';
import 'service_block.dart';
import '../services/rule_downloader_service.dart';

/// Saved YouTube Restricted Mode level, and its values (the engine's).
const String prefYoutubeRestriction = 'youtube_restriction';
const int youtubeRestrictionOff = 0;
const int youtubeRestrictionModerate = 1;
const int youtubeRestrictionStrict = 2;

class DnsLogItem {
  final String id;
  final String domain;
  final bool isBlocked;
  final DateTime timestamp;

  /// The app that made the query, or [AppInfo.unknownUid].
  final int uid;

  /// Why it was blocked, rewritten or let through, as the engine names it;
  /// null when nothing in particular decided it. See [describeReason].
  final String? reason;

  /// The filter list behind [reason], by id; null for the built-in rules and
  /// the user's own lists.
  final String? list;

  /// For a domain blocked as an alias: the blocked domain it pointed to.
  final String? aliasOf;

  DnsLogItem({
    required this.id,
    required this.domain,
    required this.isBlocked,
    required this.timestamp,
    this.uid = AppInfo.unknownUid,
    this.reason,
    this.list,
    this.aliasOf,
  });

  /// One entry of the engine's log JSON. Fields an older engine does not
  /// send are left at their defaults.
  factory DnsLogItem.fromEngine(Map<String, dynamic> item) {
    final tsSec = (item['timestamp'] as num?)?.toInt() ?? 0;
    return DnsLogItem(
      id: (item['id'] ?? DateTime.now().millisecondsSinceEpoch).toString(),
      domain: (item['domain'] ?? '').toString(),
      isBlocked: item['blocked'] == true,
      timestamp: tsSec > 0
          ? DateTime.fromMillisecondsSinceEpoch(tsSec * 1000)
          : DateTime.now(),
      uid: (item['uid'] as num?)?.toInt() ?? AppInfo.unknownUid,
      reason: item['reason'] as String?,
      list: item['list'] as String?,
      aliasOf: item['alias_of'] as String?,
    );
  }

  /// The sentence saying why this query was answered as it was.
  String get reasonText => describeReason(
      blocked: isBlocked, reason: reason, list: list, aliasOf: aliasOf);
}

class VpnProvider extends ChangeNotifier {
  bool _isVpnActive = false;
  bool _isConnecting = false;
  final int _activeRulesCount = 128450;
  String _upstreamDns = 'Cloudflare DoH (https://1.1.1.1/dns-query)';

  DateTime? _pausedUntil;
  Timer? _pauseTimer;

  /// True while the running tunnel holds the pause and ends it by itself
  /// (Android). False for the fallback that stops the tunnel for a pause.
  bool _pauseHeldByTunnel = false;
  Timer? _autoSyncTimer;

  bool _blockAds = true;
  bool _blockTrackers = true;
  bool _blockMalware = true;
  bool _blockAdult = false;

  /// Scheduled parental controls. Bounds are minutes since midnight so a
  /// schedule can start at 22:30, which whole hours could not express.
  bool _scheduleEnabled = false;
  int _quietHoursStart = 22 * 60;
  int _quietHoursEnd = 6 * 60;

  /// What the Adult toggle was set to before the schedule forced it on, or
  /// null when the schedule is not currently enforcing.
  ///
  /// Without this the schedule is one-way: it switches Adult filtering on at
  /// 22:00 and nothing ever switches it back, so one night leaves the category
  /// on permanently. Persisted, because the app can be killed inside the
  /// window and reopened outside it.
  bool? _blockAdultBeforeSchedule;

  Timer? _scheduleTimer;

  final Map<String, String> _customHosts = {};

  /// Packages excluded from the tunnel. Empty until the user excludes one.
  ///
  /// This shipped containing `com.zing.zalo` and `com.vietcombank.mobile`, and
  /// the list is handed to `addDisallowedApplication()` when the tunnel is
  /// built. A banking app and a messaging app were therefore carved out of the
  /// VPN on every fresh install, by a default nobody chose, in an app whose
  /// whole promise is that traffic goes through it.
  final List<String> _bypassApps = [];

  /// Counters, zeroed until the engine reports its own.
  ///
  /// These were seeded with 1420 queries / 385 blocked / 27.1% / 55.1 MB, which
  /// is what the dashboard showed on a fresh install before the tunnel had ever
  /// run — invented numbers, indistinguishable on screen from a measurement.
  Map<String, dynamic> _stats = {
    'total_queries': 0,
    'blocked_queries': 0,
    'allowed_queries': 0,
    'block_rate_percentage': 0.0,
    'estimated_data_saved_bytes': 0,
  };

  /// Query log, empty until the engine records something. Previously seeded
  /// with three fabricated entries for the same reason as [_stats].
  final List<DnsLogItem> _logs = [];

  /// The user's own lists, empty until the user puts something in them.
  ///
  /// These shipped seeded with `mybank.com` / `workplace.com` and
  /// `bad-tracker.net` / `crypto-miner.org` — invented domains that a fresh
  /// install presented as rules the user had written. Worse than the fabricated
  /// statistics cleaned up in 1.1.0: an entry here is pushed into the engine,
  /// so the app really was whitelisting two names nobody chose.
  final List<String> _whitelist = [];
  final List<String> _blacklist = [];

  /// Allows that run out on their own: domain -> when. Saved under their own
  /// key, never in the allow list, so a lapsed one cannot outlive its time.
  final Map<String, DateTime> _temporaryAllows = {};
  Timer? _temporaryAllowTimer;
  static const _prefTemporaryAllows = 'temporary_allows';

  Timer? _simulationTimer;
  final bool enableSimulation;

  /// True for a run by the tunnel service, without the app's screen, that only
  /// brings the time-based rules up to date in an engine already filled.
  final bool timeRulesOnly;

  /// Queries-per-sample history driving the traffic chart. Starts empty; it was
  /// seeded with `[15, 28, 42, 35, 50, 48, 62]`, which drew a convincing
  /// traffic curve on a device that had never resolved anything.
  final List<double> _qpsHistory = [];
  double _lastTotalQueries = 0;

  bool get isVpnActive => _isVpnActive && !isPaused;
  bool get isConnecting => _isConnecting;

  bool get scheduleEnabled => _scheduleEnabled;

  /// Quiet-hours bounds as minutes since midnight.
  int get quietHoursStart => _quietHoursStart;
  int get quietHoursEnd => _quietHoursEnd;

  /// True while the schedule is actively forcing the Adult category on.
  bool get scheduleEnforcing => _blockAdultBeforeSchedule != null;

  Map<String, String> get customHosts => Map.unmodifiable(_customHosts);

  /// Reason the tunnel refused to start, or null when it is up / has never
  /// been asked. Cleared on the next successful start.
  String? get lastError => _lastError;
  String? _lastError;

  /// Consumed by the UI after it has shown the failure once, so the message
  /// does not reappear on every rebuild.
  void clearLastError() {
    if (_lastError == null) return;
    _lastError = null;
    notifyListeners();
  }

  /// True when the device is on strict Private DNS ("hostname" mode). Android's
  /// resolver then speaks DoT directly to that provider and ignores the DNS
  /// server the tunnel advertises, so the tunnel is up and filtering nothing —
  /// the user sees ads with a green shield and no error anywhere.
  ///
  /// Only strict mode bypasses us. "opportunistic" probes DoT against our own
  /// virtual resolver, gets no answer on 853, and falls back to cleartext.
  bool get privateDnsBypass => _privateDnsBypass;
  bool _privateDnsBypass = false;

  Future<void> _refreshPrivateDnsState() async {
    final diagnostics = await AegisBridge.getVpnDiagnostics();
    final sdk = (diagnostics['sdkInt'] as num?)?.toInt() ?? 0;
    if (sdk != _androidSdkInt) {
      _androidSdkInt = sdk;
      notifyListeners();
    }
    _followNetworkIdle(diagnostics);
    final mode = diagnostics['privateDnsMode'] as String?;
    final bypassed = mode == 'hostname';
    if (bypassed == _privateDnsBypass) return;
    _privateDnsBypass = bypassed;
    notifyListeners();
  }

  bool get isPaused =>
      _pausedUntil != null && DateTime.now().isBefore(_pausedUntil!);
  Duration get pauseRemaining =>
      isPaused ? _pausedUntil!.difference(DateTime.now()) : Duration.zero;

  int get activeRulesCount => _activeRulesCount;
  String get upstreamDns => _upstreamDns;
  Map<String, dynamic> get stats => _stats;

  /// Most-blocked domains the engine has seen, highest first.
  ///
  /// Empty until the engine has counted something. It used to fall back to a
  /// hand-written list — plausible domains with plausible counts — which is
  /// indistinguishable from real data on screen; an analytics view that
  /// invents numbers is worse than one that admits it has none.
  List<Map<String, dynamic>> get topBlockedDomains =>
      _domainCounts(_stats['top_blocked']);

  /// Most-resolved allowed domains, highest first. Empty until counted.
  List<Map<String, dynamic>> get topAllowedDomains =>
      _domainCounts(_stats['top_allowed']);

  /// Android SDK level from the diagnostics call; 0 off Android.
  int _androidSdkInt = 0;

  /// Per-app statistics exist only on Android.
  bool get showsPerAppUi => _androidSdkInt > 0;

  /// The platform names the app behind a query from Android 10 (API 29).
  bool get perAppSupported => _androidSdkInt >= 29;

  /// Apps with the most queries, highest first. Empty until counted.
  List<AppStat> get topApps {
    final raw = _stats['top_apps'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => AppStat(
              uid: (e['uid'] as num?)?.toInt() ?? AppInfo.unknownUid,
              total: (e['total'] as num?)?.toInt() ?? 0,
              blocked: (e['blocked'] as num?)?.toInt() ?? 0,
            ))
        .toList();
  }

  final Map<int, AppInfo> _appInfo = {};
  bool _resolvingApps = false;

  AppInfo appInfo(int uid) => _appInfo[uid] ?? AppInfo(uid: uid);

  /// Asks the platform for the names of UIDs seen for the first time.
  /// When each UID the platform could not name was last asked about.
  final Map<int, DateTime> _unnamedAskedAt = {};

  /// How long a UID the platform could not name waits before it is asked
  /// again; a package being replaced is unnamed only for a moment.
  static const Duration _unnamedRetry = Duration(minutes: 1);

  @visibleForTesting
  DateTime Function() debugNow;

  Future<void> _resolveNewApps() async {
    if (_resolvingApps) return;
    final now = debugNow();
    final wanted = <int>{
      for (final app in topApps) app.uid,
      for (final log in _logs) log.uid,
    }..removeWhere((uid) {
        if (uid < 0 || _appInfo.containsKey(uid)) return true;
        final askedAt = _unnamedAskedAt[uid];
        return askedAt != null && now.difference(askedAt) < _unnamedRetry;
      });
    if (wanted.isEmpty) return;
    _resolvingApps = true;
    try {
      final names = await AegisBridge.resolveApps(wanted.toList()..sort());
      // A failed call says nothing about the apps; ask again next refresh.
      if (names == null) return;
      for (final uid in wanted) {
        final info = names[uid];
        if (info != null && (info.label != null || info.packageName != null)) {
          _appInfo[uid] = info;
          _unnamedAskedAt.remove(uid);
        } else {
          _unnamedAskedAt[uid] = now;
        }
      }
      notifyListeners();
    } finally {
      _resolvingApps = false;
    }
  }

  int? _logAppFilter;

  /// The app the query log is narrowed to, or null for every app.
  int? get logAppFilter => _logAppFilter;

  void setLogAppFilter(int? uid) {
    if (uid == _logAppFilter) return;
    _logAppFilter = uid;
    notifyListeners();
  }

  @visibleForTesting
  void debugSetStats(Map<String, dynamic> stats) {
    _stats = stats;
    notifyListeners();
  }

  @visibleForTesting
  void debugSetAppInfo(Map<int, AppInfo> apps) {
    _appInfo
      ..clear()
      ..addAll(apps);
    notifyListeners();
  }

  @visibleForTesting
  void debugSetAndroidSdk(int sdk) {
    _androidSdkInt = sdk;
    notifyListeners();
  }

  @visibleForTesting
  Future<void> debugResolveApps() => _resolveNewApps();

  List<Map<String, dynamic>> _domainCounts(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => {
              'domain': e['domain']?.toString() ?? 'unknown',
              'count': (e['count'] as num?)?.toInt() ?? 0,
            })
        .toList();
  }

  List<double> get qpsHistory => List.unmodifiable(_qpsHistory);
  List<DnsLogItem> get logs => List.unmodifiable(_logs);
  List<String> get whitelist => List.unmodifiable(_whitelist);
  List<String> get blacklist => List.unmodifiable(_blacklist);
  List<String> get bypassApps => List.unmodifiable(_bypassApps);

  bool get blockAds => _blockAds;
  bool get blockTrackers => _blockTrackers;
  bool get blockMalware => _blockMalware;
  bool get blockAdult => _blockAdult;

  /// Rule category ids, matching the Rust engine's `RuleCategory` ordering.
  static const int _adultCategoryId = 3;

  static const String _prefScheduleEnabled = 'schedule_enabled';
  static const String _prefQuietStart = 'quiet_hours_start_minutes';
  static const String _prefQuietEnd = 'quiet_hours_end_minutes';
  static const String _prefScheduleRestore = 'schedule_prior_block_adult';

  late final Future<void> _ready;

  /// Completes once persisted settings have been loaded into this object.
  ///
  /// Loading is asynchronous but the constructor is not, so anything that
  /// writes state has to wait for it — a setting changed while the load is
  /// still in flight would otherwise be overwritten by the stored value a
  /// moment later.
  Future<void> get ready => _ready;

  Future<void>? _pendingListSync;

  /// Completes when the list download started at start-up has finished, or
  /// at once when none was needed.
  Future<void> get pendingListSync => _pendingListSync ?? Future.value();

  VpnProvider({
    this.enableSimulation = true,
    this.timeRulesOnly = false,
    DateTime Function() clock = DateTime.now,
  }) : debugNow = clock {
    if (timeRulesOnly) {
      _ready = _initializeTimeRules();
      return;
    }
    AegisBridge.listenForTunnelState(onTunnelState);
    AegisBridge.listenForNewAppChoices(takeNewAppChoices);
    _ready = _initialize();
    _startAutoSyncScheduler();
    _startScheduleWatcher();
  }

  /// No lists, no downloads and no settings that do not depend on the time:
  /// the engine has those, and this runs at every start and end of a window.
  Future<void> _initializeTimeRules() async {
    await _initPreferences();
    if (!_settingsRead) return;
    await AegisBridge.initEngine();
    _applyAllServices();
    await followClock();
  }

  Future<void> _initialize() async {
    try {
      await _initPreferences();
      // Before the engine is filled, so a new app blocked while the app was
      // closed is blocked from the first lookup.
      await _mergeNewAppChoices();
      await _saveAppChoices();
      await _bootstrapEngine();
      await _restoreFilterLists();
      // Last, so a window that ended while the app was closed hands the Adult
      // toggle back instead of leaving it forced on.
      await followClock();
    } finally {
      // Whatever went wrong above: the tunnel holds lookups back for this.
      await AegisBridge.engineFilled();
    }
    await _adoptRunningTunnel();
    await AegisBridge.openHistory();
    refreshHistory();
  }

  /// The tunnel changed state. When that was not this screen's doing (the
  /// notification's Pause and Resume buttons, the home-screen widget, the
  /// Quick Settings tile), follow it instead of showing what the screen last
  /// did itself. The screen's own changes arrive here too, after it has
  /// already recorded them, and leave nothing to do.
  @visibleForTesting
  Future<void> onTunnelState(Map<String, dynamic> diagnostics) async {
    if (_disposed || _isConnecting) return;
    final up = diagnostics['tunnelUp'] == true;
    final untilMs = (diagnostics['pausedUntil'] as num?)?.toInt() ?? 0;
    final pausedThere = up && untilMs > DateTime.now().millisecondsSinceEpoch;

    if (!up) {
      // A pause that stopped the tunnel on purpose is not a tunnel lost.
      if (!_isVpnActive || (isPaused && !_pauseHeldByTunnel)) return;
      _isVpnActive = false;
      _networkIdle = false;
      _pausedUntil = null;
      _pauseHeldByTunnel = false;
      _pauseTimer?.cancel();
      _privateDnsBypass = false;
      _stopSimulation();
      notifyListeners();
      return;
    }

    final cameUp = !_isVpnActive;
    if (cameUp) {
      _isVpnActive = true;
      _lastError = null;
      if (enableSimulation) _startSimulation();
      unawaited(_refreshPrivateDnsState());
    }
    _followNetworkIdle(diagnostics);
    if (pausedThere) {
      final until = DateTime.fromMillisecondsSinceEpoch(untilMs);
      if (_pausedUntil != until) {
        _pausedUntil = until;
        _pauseHeldByTunnel = true;
        _startPauseTimer();
      }
    } else if (isPaused) {
      // Resumed from the notification or the widget, with the settings the
      // tunnel already had. Hand it any changed during the pause.
      _pauseTimer?.cancel();
      await _restoreTunnelAfterPause();
      _pausedUntil = null;
      _pauseHeldByTunnel = false;
    }
    notifyListeners();
    // Started from the tile or by Always-on while this screen was alive.
    if (cameUp) await _applyBlockedApps();
  }

  List<DayStat> _dailyHistory = const [];

  /// Per-day totals kept across restarts, newest first.
  List<DayStat> get dailyHistory => _dailyHistory;

  /// Set by [dispose]; the start-up load can finish after it.
  bool _disposed = false;

  /// Re-read the per-day history from the engine.
  void refreshHistory() {
    if (_disposed) return;
    _dailyHistory = AegisBridge.getDailyHistory();
    _publishBlockedToday();
    notifyListeners();
  }

  int? _publishedDay;
  int? _publishedBlocked;

  /// Local days since 1970-01-01, the way the history and the widget count.
  @visibleForTesting
  static int localDayNumber(DateTime now) =>
      DateTime.utc(now.year, now.month, now.day)
          .difference(DateTime.utc(1970, 1, 1))
          .inDays;

  /// Hand the home-screen widget today's blocked count when it changed. The
  /// widget cannot ask the engine itself, so it shows what the app last saw.
  void _publishBlockedToday() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var blocked = 0;
    for (final day in _dailyHistory) {
      if (day.date == today) blocked = day.blocked;
    }
    final dayNumber = localDayNumber(now);
    if (dayNumber == _publishedDay && blocked == _publishedBlocked) return;
    _publishedDay = dayNumber;
    _publishedBlocked = blocked;
    unawaited(AegisBridge.updateWidget(day: dayNumber, blocked: blocked));
  }

  /// Ticks of the stats poll between history reads; the history moves
  /// slowly and the analytics screen re-reads it when opened.
  static const int _historyEveryTicks = 15;
  int _ticksSinceHistory = 0;

  /// The tunnel can outlive the screen: leaving with Back ends the activity
  /// while the VPN service keeps running, and the provider built on return
  /// starts from "off". Take the service's word for it instead.
  Future<void> _adoptRunningTunnel() async {
    final diagnostics = await AegisBridge.getVpnDiagnostics();
    // A toggle made while this was loading has already settled the state.
    if (_isVpnActive || _isConnecting || diagnostics['tunnelUp'] != true) {
      return;
    }
    _isVpnActive = true;
    // The tunnel may be holding a pause started before the app was closed.
    final pausedUntil = (diagnostics['pausedUntil'] as num?)?.toInt() ?? 0;
    if (pausedUntil > DateTime.now().millisecondsSinceEpoch) {
      _pausedUntil = DateTime.fromMillisecondsSinceEpoch(pausedUntil);
      _pauseHeldByTunnel = true;
      _startPauseTimer();
    }
    await _refreshPrivateDnsState();
    if (enableSimulation) {
      _startSimulation();
    }
    notifyListeners();
  }

  /// Initialize the core engine, then push the persisted allow/deny lists into
  /// it so the UI and the rule engine agree on state from the first query.
  Future<void> _bootstrapEngine() async {
    await AegisBridge.initEngine();
    // After initEngine: a native call made before it never reaches the engine,
    // which would then run on its defaults whatever the user had saved.
    AegisBridge.setBlockDohHosts(_interceptHardcodedDns);
    AegisBridge.setAliasBlocking(_blockAliasTrackers);
    AegisBridge.setBlockIdnDomains(_blockIdnDomains);
    AegisBridge.setYoutubeRestriction(_youtubeRestriction);
    // Only a choice the user made: when the settings cannot be read, the
    // default must not bring names back that were switched off.
    final retention = _historyRetention;
    if (retention != null) AegisBridge.setHistoryRetention(retention);
    await _applyBlockedApps();
    AegisBridge.setUpstreamDns(_dohTargetFrom(_upstreamDns));
    AegisBridge.setCategory(0, _blockAds);
    AegisBridge.setCategory(1, _blockTrackers);
    AegisBridge.setCategory(2, _blockMalware);
    AegisBridge.setCategory(_adultCategoryId, _blockAdult);
    for (final domain in _whitelist) {
      AegisBridge.addWhitelist(domain);
    }
    for (final domain in _blacklist) {
      AegisBridge.addBlacklist(domain);
    }
    _dropLapsedAllows();
    for (final entry in _temporaryAllows.entries) {
      AegisBridge.addWhitelistUntil(entry.key, entry.value);
    }
    _scheduleAllowExpiry();
    _applyAllServices();
    for (final entry in _customHosts.entries) {
      AegisBridge.addCustomHost(entry.key, entry.value);
    }
  }

  /// Re-read everything from storage and push it back into the engine.
  ///
  /// Restoring a config backup writes SharedPreferences behind this object's
  /// back; without this the restore only takes effect on the next launch while
  /// the UI still shows the previous lists.
  Future<void> reloadFromPreferences() async {
    await _initPreferences();
    await _saveAppChoices();
    await _bootstrapEngine();
    await followClock();
    // The networks protection applies on may have changed with it.
    await AegisBridge.applyNetworkRule();
    // A restored choice can keep less than this device did.
    _rereadHistory();
  }

  /// Whether the saved settings could be read. Defaults in their place must
  /// not be taken for "no service is blocked".
  bool _settingsRead = false;

  Future<void> _initPreferences() async {
    _settingsRead = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      _upstreamDns = prefs.getString('upstream_dns') ??
          'Cloudflare DoH (https://1.1.1.1/dns-query)';
      _blockAds = prefs.getBool('block_ads') ?? true;
      _blockTrackers = prefs.getBool('block_trackers') ?? true;
      _blockMalware = prefs.getBool('block_malware') ?? true;
      _blockAdult = prefs.getBool('block_adult') ?? false;
      _interceptHardcodedDns = prefs.getBool('intercept_hardcoded_dns') ?? true;
      _blockAliasTrackers = prefs.getBool(_prefBlockAliasTrackers) ?? true;
      _blockIdnDomains = prefs.getBool(_prefBlockIdnDomains) ?? false;
      _youtubeRestriction =
          (prefs.getInt(prefYoutubeRestriction) ?? youtubeRestrictionOff)
              .clamp(youtubeRestrictionOff, youtubeRestrictionStrict);
      final retention = prefs.getInt(prefHistoryRetention);
      _historyRetention =
          historyRetentionChoices.contains(retention) ? retention : null;
      _serviceRules
        ..clear()
        ..addAll(decodeServiceRules(prefs.getString(prefServiceRules)));
      _newAppPolicy = parseNewAppPolicy(prefs.getString(prefNewAppPolicy));
      _newAppNotify = prefs.getBool(prefNewAppNotify) ?? false;
      _networkScope =
          NetworkScope.fromStored(prefs.getString(prefNetworkScope));
      _ssidExceptionsOn = prefs.getBool(prefSsidExceptionsOn) ?? false;
      _ssidExceptions
        ..clear()
        ..addAll(decodeSsids(prefs.getString(prefSsidExceptions)));

      _scheduleEnabled = prefs.getBool(_prefScheduleEnabled) ?? false;
      // The bounds were whole hours before; migrate them once so an existing
      // 22:00 -> 06:00 schedule does not come back as 00:22 -> 00:06.
      _quietHoursStart = prefs.getInt(_prefQuietStart) ??
          (prefs.getInt('quiet_hours_start') ?? 22) * 60;
      _quietHoursEnd = prefs.getInt(_prefQuietEnd) ??
          (prefs.getInt('quiet_hours_end') ?? 6) * 60;
      _blockAdultBeforeSchedule = prefs.getBool(_prefScheduleRestore);

      final savedWhitelist = prefs.getStringList('whitelist');
      if (savedWhitelist != null) {
        _whitelist.clear();
        _whitelist.addAll(savedWhitelist);
      }

      _temporaryAllows.clear();
      for (final item in prefs.getStringList(_prefTemporaryAllows) ?? []) {
        final at = item.lastIndexOf('=');
        final secs = at > 0 ? int.tryParse(item.substring(at + 1)) : null;
        if (secs == null) continue;
        _temporaryAllows[item.substring(0, at)] =
            DateTime.fromMillisecondsSinceEpoch(secs * 1000);
      }

      final savedBlacklist = prefs.getStringList('blacklist');
      if (savedBlacklist != null) {
        _blacklist.clear();
        _blacklist.addAll(savedBlacklist);
      }

      final savedBypass = prefs.getStringList('bypass_apps');
      if (savedBypass != null) {
        _bypassApps.clear();
        _bypassApps.addAll(savedBypass);
      }

      final savedBlocked = prefs.getStringList('blocked_apps');
      if (savedBlocked != null) {
        _blockedApps.clear();
        _blockedApps.addAll(savedBlocked);
      }

      final savedHosts = prefs.getStringList('custom_hosts');
      if (savedHosts != null) {
        _customHosts.clear();
        for (final item in savedHosts) {
          final parts = item.split('=');
          if (parts.length == 2) {
            _customHosts[parts[0]] = parts[1];
          }
        }
      }

      _settingsRead = true;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveListPref(String key, List<String> list) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(key, list);
    } catch (_) {}
  }

  static final RegExp _dotUpstream = RegExp(
      r'^(?:tls|dot|quic|doq)://(?:\[[0-9A-Fa-f:.]+\]|[A-Za-z0-9.\-]+|[0-9A-Fa-f:]+)'
      r'(?::\d{1,5})?(?:#[A-Za-z0-9.\-]+)?/?$');

  /// Checks a resolver typed by the user and returns it trimmed, or null when
  /// it is not one the engine can use.
  ///
  /// Accepted: an `https://` DoH URL, a DNS-over-TLS target written
  /// `tls://host[:port][#name]` (`dot://` works too), or a DNS-over-QUIC
  /// target written the same way under `quic://` (or `doq://`). A bad value must be
  /// refused here: the engine answers every query SERVFAIL for an upstream it
  /// cannot reach, so saving a typo would take DNS down for the whole device.
  static String? normalizeCustomUpstream(String input) {
    final value = input.trim();
    if (value.isEmpty || value.contains(RegExp(r'\s'))) return null;
    if (value.startsWith('https://')) {
      final uri = Uri.tryParse(value);
      return uri != null && uri.host.isNotEmpty ? value : null;
    }
    return _dotUpstream.hasMatch(value) ? value : null;
  }

  /// Pulls the raw host/IP/URL out of a display label like
  /// "Cloudflare (1.1.1.1)" or "Cloudflare DoH (https://1.1.1.1/dns-query)",
  /// which is what the engine's DoH client actually needs.
  String _dohTargetFrom(String provider) {
    final match = RegExp(r'\(([^)]+)\)').firstMatch(provider);
    return match?.group(1) ?? provider;
  }

  /// The engine keeps downloaded lists in memory only, so a fresh process
  /// starts with the built-in seed rules. Put back the copies saved by the
  /// last sync at once, without the network, then download again in the
  /// background when a list is missing or a day old. Protection never waits
  /// for the download.
  Future<void> _restoreFilterLists() async {
    try {
      await RuleDownloaderService.initCache();
      if (!RuleDownloaderService.keepsLists) return;
      await RuleDownloaderService.loadCachedFilters();
      if (await RuleDownloaderService.needsSync()) {
        final sync = _syncFiltersInBackground();
        _pendingListSync = sync;
        unawaited(sync);
      }
    } catch (e) {
      debugPrint('[AegisVPN] could not restore filter lists: $e');
    }
  }

  Future<void> _syncFiltersInBackground() async {
    try {
      await RuleDownloaderService.syncAllFilters();
    } catch (e) {
      debugPrint('[AegisVPN] background list sync failed: $e');
    }
  }

  void _startAutoSyncScheduler() {
    _autoSyncTimer?.cancel();
    _autoSyncTimer = Timer.periodic(const Duration(hours: 24), (timer) async {
      if (_isVpnActive) {
        await RuleDownloaderService.syncAllFilters();
      }
    });
  }

  Future<void> toggleVpn() async {
    _isConnecting = true;
    _pausedUntil = null;
    _pauseHeldByTunnel = false;
    _pauseTimer?.cancel();
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 100));

    // Only move the flag if the tunnel actually changed state. startVpn resolves
    // false when the user declines the system VPN consent dialog, and claiming
    // protection there would be a lie.
    if (_isVpnActive) {
      if (await AegisBridge.stopVpn()) {
        _isVpnActive = false;
        _privateDnsBypass = false;
        _networkIdle = false;
        _stopSimulation();
      }
    } else {
      if (await AegisBridge.startVpn(
          bypassApps: _bypassApps,
          interceptHardcodedDns: _interceptHardcodedDns)) {
        _isVpnActive = true;
        _lastError = null;
        await _applyBlockedApps();
        // A tunnel that came up is not the same as a tunnel that sees traffic;
        // strict Private DNS routes around it entirely.
        await _refreshPrivateDnsState();
        if (enableSimulation) {
          _startSimulation();
        }
      } else {
        // Keep the native reason so the UI can explain the failure — a silent
        // no-op toggle is what made the MIUI breakage impossible to diagnose.
        _lastError = AegisBridge.lastVpnError ?? 'tunnel_refused';
      }
    }

    _isConnecting = false;
    notifyListeners();
  }

  Future<void> pauseProtection(Duration duration) async {
    _pauseTimer?.cancel();
    final until = DateTime.now().add(duration);

    // The tunnel stays up without filtering and turns filtering back on by
    // itself at [until]. A pause kept only in this object was lost when
    // Android closed the app, and protection then stayed off for good.
    //
    // Where the tunnel cannot do that, stop it, and only claim "paused" if it
    // really stopped — otherwise the UI would report paused while DNS is
    // still being filtered.
    var heldByTunnel = _isVpnActive;
    if (_isVpnActive && !await AegisBridge.pauseVpn(until)) {
      heldByTunnel = false;
      final stopped = await AegisBridge.stopVpn();
      if (!stopped) {
        notifyListeners();
        return;
      }
    }

    _pausedUntil = until;
    _pauseHeldByTunnel = heldByTunnel;
    _startPauseTimer();
    notifyListeners();
  }

  /// Counts the pause down on screen and ends it on time while the app runs.
  void _startPauseTimer() {
    _pauseTimer?.cancel();
    _pauseTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (isPaused) {
        notifyListeners();
        return;
      }
      timer.cancel();
      // Bring the tunnel up BEFORE clearing the pause, so the UI never shows
      // "protected" during the gap where the tunnel is still down.
      await _restoreTunnelAfterPause();
      _pausedUntil = null;
      _pauseHeldByTunnel = false;
      notifyListeners();
    });
  }

  Future<void> resumeProtection() async {
    final wasPaused = isPaused;
    _pauseTimer?.cancel();
    // Turn filtering back on before dropping the paused flag — same reason
    // as above.
    if (wasPaused) {
      await _restoreTunnelAfterPause();
    }
    _pausedUntil = null;
    _pauseHeldByTunnel = false;
    notifyListeners();
  }

  /// Bring filtering back after a pause: tell a tunnel that is holding the
  /// pause to filter again, or start the one the pause stopped. If it refuses
  /// to start, drop the active flag so the UI stops claiming protection the
  /// engine isn't giving.
  Future<void> _restoreTunnelAfterPause() async {
    if (!_isVpnActive) return;
    // Settings changed during the pause were held back (see _rebuildTunnel),
    // so the tunnel gets the current ones now.
    if (await AegisBridge.resumeVpn(
        bypassApps: _bypassApps,
        interceptHardcodedDns: _interceptHardcodedDns)) {
      return;
    }
    final started = await AegisBridge.startVpn(
        bypassApps: _bypassApps, interceptHardcodedDns: _interceptHardcodedDns);
    if (started) {
      // Stopped for the pause, so nothing heard apps installed meanwhile.
      await _applyBlockedApps();
    } else {
      _isVpnActive = false;
      _stopSimulation();
    }
  }

  void toggleCategory(int categoryId, bool value) async {
    await _applyCategory(categoryId, value);
    notifyListeners();
  }

  /// Push a category toggle to the engine and to storage.
  ///
  /// Split out from [toggleCategory] so the schedule can flip a category
  /// without the notify — it batches its own — while still going through one
  /// path that keeps the UI, the native engine, and prefs in agreement.
  Future<void> _applyCategory(int categoryId, bool value) async {
    if (categoryId == 0) _blockAds = value;
    if (categoryId == 1) _blockTrackers = value;
    if (categoryId == 2) _blockMalware = value;
    if (categoryId == _adultCategoryId) _blockAdult = value;

    // Apply the change to the native rule engine, not just the UI.
    AegisBridge.setCategory(categoryId, value);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('block_ads', _blockAds);
      await prefs.setBool('block_trackers', _blockTrackers);
      await prefs.setBool('block_malware', _blockMalware);
      await prefs.setBool('block_adult', _blockAdult);
    } catch (_) {}
  }

  void setUpstreamDns(String provider) async {
    _upstreamDns = provider;
    AegisBridge.setUpstreamDns(_dohTargetFrom(provider));
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('upstream_dns', provider);
    } catch (_) {}
    notifyListeners();
  }

  void addWhitelistDomain(String domain) {
    if (domain.trim().isEmpty) return;
    final clean = domain.trim().toLowerCase();
    if (!_whitelist.contains(clean)) {
      _whitelist.add(clean);
      AegisBridge.addWhitelist(clean);
      _applyChosenServices();
      _saveListPref('whitelist', _whitelist);
      notifyListeners();
    }
  }

  void removeWhitelistDomain(String domain) {
    _whitelist.remove(domain);
    AegisBridge.removeWhitelist(domain);
    _saveListPref('whitelist', _whitelist);
    // The engine ends a timed allow along with the permanent one.
    if (_temporaryAllows.remove(domain) != null) _saveTemporaryAllows();
    _applyChosenServices();
    notifyListeners();
  }

  /// When the timed allow on [domain] ends, or null when there is none.
  DateTime? temporaryAllowUntil(String domain) {
    final until = _temporaryAllows[domain.trim().toLowerCase()];
    return until != null && until.isAfter(debugNow()) ? until : null;
  }

  /// Let [domain] resolve for [duration], then block it again as before. The
  /// engine ends it on its own, even if the app is closed by then.
  void allowDomainFor(String domain, Duration duration) {
    final clean = domain.trim().toLowerCase();
    if (clean.isEmpty || duration <= Duration.zero) return;
    // Whole seconds: the engine counts in seconds, and the saved value must
    // match what the engine was told.
    final until = DateTime.fromMillisecondsSinceEpoch(
        (debugNow().add(duration).millisecondsSinceEpoch ~/ 1000) * 1000);
    _temporaryAllows[clean] = until;
    AegisBridge.addWhitelistUntil(clean, until);
    _applyChosenServices();
    _saveTemporaryAllows();
    _scheduleAllowExpiry();
    notifyListeners();
  }

  /// End the timed allow on [domain] now. A permanent allow stays.
  void stopTemporaryAllow(String domain) {
    final clean = domain.trim().toLowerCase();
    if (_temporaryAllows.remove(clean) == null) return;
    // The engine has one call that ends both kinds; put back the permanent one.
    AegisBridge.removeWhitelist(clean);
    if (_whitelist.contains(clean)) AegisBridge.addWhitelist(clean);
    _applyChosenServices();
    _saveTemporaryAllows();
    _scheduleAllowExpiry();
    notifyListeners();
  }

  void _dropLapsedAllows() {
    final now = debugNow();
    _temporaryAllows.removeWhere((_, until) => !until.isAfter(now));
  }

  /// Refresh the screens when the next timed allow ends. The engine needs no
  /// help: it stops allowing at that moment by itself.
  void _scheduleAllowExpiry() {
    _temporaryAllowTimer?.cancel();
    _temporaryAllowTimer = null;
    if (_temporaryAllows.isEmpty) return;
    final next =
        _temporaryAllows.values.reduce((a, b) => a.isBefore(b) ? a : b);
    var wait = next.difference(debugNow());
    if (wait.isNegative) wait = Duration.zero;
    _temporaryAllowTimer = Timer(wait + const Duration(seconds: 1), () {
      if (_disposed) return;
      _dropLapsedAllows();
      _saveTemporaryAllows();
      _scheduleAllowExpiry();
      notifyListeners();
    });
  }

  Future<void> _saveTemporaryAllows() => _saveListPref(
        _prefTemporaryAllows,
        [
          for (final e in _temporaryAllows.entries)
            '${e.key}=${e.value.millisecondsSinceEpoch ~/ 1000}',
        ],
      );

  void addBlacklistDomain(String domain) {
    if (domain.trim().isEmpty) return;
    final clean = domain.trim().toLowerCase();
    if (!_blacklist.contains(clean)) {
      _blacklist.add(clean);
      AegisBridge.addBlacklist(clean);
      _applyChosenServices();
      _saveListPref('blacklist', _blacklist);
      notifyListeners();
    }
  }

  void removeBlacklistDomain(String domain) {
    _blacklist.remove(domain);
    AegisBridge.removeBlacklist(domain);
    _applyChosenServices();
    _saveListPref('blacklist', _blacklist);
    notifyListeners();
  }

  /// Always resolve [domain]: put it on the allow list and take it off the
  /// block list, so the two lists never disagree about one name.
  void allowDomain(String domain) {
    final clean = domain.trim().toLowerCase();
    if (clean.isEmpty) return;
    if (_blacklist.contains(clean)) removeBlacklistDomain(clean);
    addWhitelistDomain(clean);
  }

  /// Whether a lookup of [domain] would be blocked right now, and why. Uses
  /// the current rules only; no lookup is made.
  DomainVerdict testDomain(String domain) {
    final verdict = AegisBridge.explainDomain(domain);
    return DomainVerdict(
      domain: verdict.domain,
      blocked: verdict.blocked,
      reason: _serviceReason(verdict.domain, verdict.reason),
      list: verdict.list,
    );
  }

  /// [DnsLogItem.reasonText], naming a blocked service as such. The engine
  /// knows only that some rule of the user's decided it.
  String logReasonText(DnsLogItem item) => describeReason(
        blocked: item.isBlocked,
        reason: _serviceReason(item.domain, item.reason),
        list: item.list,
        aliasOf: item.aliasOf,
        domain: item.domain,
      );

  String? _serviceReason(String domain, String? reason) {
    bool covered(Iterable<String> rules) =>
        rules.any((rule) => _isUnder(domain.trim().toLowerCase(), rule));
    if (reason == 'custom_rule') {
      return serviceOf(domain) == null || covered(_blacklist)
          ? reason
          : 'service';
    }
    if (reason == 'allowlist' &&
        !covered(_whitelist) &&
        !covered(_temporaryAllows.keys)) {
      if (isKeptOpen(domain)) return 'service_kept';
      if (serviceWindow(serviceOf(domain)?.id ?? '') != null) {
        return 'service_open';
      }
    }
    return reason;
  }

  /// Always block [domain]: the mirror image of [allowDomain].
  void blockDomain(String domain) {
    final clean = domain.trim().toLowerCase();
    if (clean.isEmpty) return;
    if (_whitelist.contains(clean)) removeWhitelistDomain(clean);
    stopTemporaryAllow(clean);
    addBlacklistDomain(clean);
  }

  /// Replaces the query log. The log normally comes from the native engine,
  /// which a widget test does not have.
  @visibleForTesting
  void debugSetLogs(List<DnsLogItem> logs) {
    _logs
      ..clear()
      ..addAll(logs);
    notifyListeners();
  }

  bool _interceptHardcodedDns = true;

  /// The "stop apps from bypassing the filter" switch.
  bool get interceptHardcodedDns => _interceptHardcodedDns;

  /// The "stop apps from bypassing the filter" switch. Host-name blocking
  /// applies at once; the resolver routes are fixed when the tunnel is
  /// built, so a running tunnel is rebuilt.
  Future<void> setInterceptHardcodedDns(bool enabled) async {
    if (enabled == _interceptHardcodedDns) return;
    _interceptHardcodedDns = enabled;
    AegisBridge.setBlockDohHosts(enabled);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('intercept_hardcoded_dns', enabled);
    } catch (_) {}

    await _queueTunnelRebuild();
  }

  static const String _prefBlockAliasTrackers = 'block_cname_trackers';

  bool _blockAliasTrackers = true;

  /// Block a domain whose address is an alias of a blocked tracker, which is
  /// how some sites serve trackers under their own name. On by default.
  bool get blockAliasTrackers => _blockAliasTrackers;

  Future<void> setBlockAliasTrackers(bool enabled) async {
    await _ready;
    if (enabled == _blockAliasTrackers) return;
    _blockAliasTrackers = enabled;
    AegisBridge.setAliasBlocking(enabled);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefBlockAliasTrackers, enabled);
    } catch (_) {}
  }

  static const String _prefBlockIdnDomains = 'block_idn_domains';

  bool _blockIdnDomains = false;

  /// Block internationalized domain names (the `xn--` form of names written
  /// with non-Latin letters), which look-alike phishing domains use. A domain
  /// on the allow list still works. Off by default.
  bool get blockIdnDomains => _blockIdnDomains;

  Future<void> setBlockIdnDomains(bool enabled) async {
    await _ready;
    if (enabled == _blockIdnDomains) return;
    _blockIdnDomains = enabled;
    AegisBridge.setBlockIdnDomains(enabled);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefBlockIdnDomains, enabled);
    } catch (_) {}
  }

  /// What the user chose; null until then.
  int? _historyRetention;

  /// How many days of history are kept, today included, or [historyNamesOff].
  /// A saved choice, from a backup for one, counts only where it is followed.
  int get historyRetention => historyRetentionOffered
      ? _historyRetention ?? historyRetentionDefault
      : historyRetentionDefault;

  /// False while only counts are kept: no query log, no top lists.
  bool get keepsDomainNames => historyRetention != historyNamesOff;

  bool get historyRetentionOffered => AegisBridge.historyRetentionSupported;

  /// Keep the history for [days] days from now on and delete what is older.
  /// False when the saved history could not be changed; it is tried again.
  Future<bool> setHistoryRetention(int days) async {
    await _ready;
    if (days == historyRetention) return true;
    _historyRetention = days;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(prefHistoryRetention, days);
    } catch (_) {}
    final done = AegisBridge.setHistoryRetention(days);
    _rereadHistory();
    return done;
  }

  /// Delete the query log, the counters, the top lists and the history.
  Future<bool> clearHistory() async {
    await _ready;
    final done = AegisBridge.clearHistory();
    _logs.clear();
    _rereadHistory();
    return done;
  }

  /// Show what the engine still has after some of it was deleted.
  void _rereadHistory() {
    if (!keepsDomainNames) _logs.clear();
    _stats = AegisBridge.getStats();
    refreshHistory();
  }

  NetworkScope _networkScope = NetworkScope.all;
  bool _ssidExceptionsOn = false;
  final List<String> _ssidExceptions = [];
  bool _networkIdle = false;

  /// Which networks protection applies on (Android). Every network unless
  /// the user chose otherwise.
  NetworkScope get networkScope => _networkScope;

  /// Whether the Wi-Fi networks in [ssidExceptions] are left out.
  bool get ssidExceptionsOn => _ssidExceptionsOn;

  /// Wi-Fi networks, by name, where protection does not apply.
  List<String> get ssidExceptions => List.unmodifiable(_ssidExceptions);

  /// True while the tunnel is up but does not filter, because the network in
  /// use is one the user left out.
  bool get networkIdle => _isVpnActive && _networkIdle;

  void _followNetworkIdle(Map<String, dynamic> diagnostics) {
    final idle = diagnostics['networkIdle'] == true;
    if (idle == _networkIdle) return;
    _networkIdle = idle;
    notifyListeners();
  }

  Future<void> setNetworkScope(NetworkScope scope) async {
    await _ready;
    if (scope == _networkScope) return;
    _networkScope = scope;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefNetworkScope, scope.stored);
    } catch (_) {}
    await AegisBridge.applyNetworkRule();
  }

  /// Turn the Wi-Fi network list on or off. Turning it on asks for location
  /// access, which reading a Wi-Fi name takes; the list stays on when it is
  /// refused, and is simply not used until access is given.
  Future<LocationAccess> setSsidExceptionsOn(bool enabled) async {
    await _ready;
    var access = _locationAccess;
    if (enabled) {
      access = await AegisBridge.getLocationAccess();
      if (!access.granted) access = await AegisBridge.requestLocationAccess();
      _locationAccess = access;
    }
    if (enabled != _ssidExceptionsOn) {
      _ssidExceptionsOn = enabled;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(prefSsidExceptionsOn, enabled);
      } catch (_) {}
      await AegisBridge.applyNetworkRule();
    }
    notifyListeners();
    return access;
  }

  /// Add a Wi-Fi network to the list. [exact] keeps a name read from the
  /// device as it is; a typed one is trimmed. False when it is not a name a
  /// Wi-Fi network can have, or is already listed.
  Future<bool> addSsidException(String name, {bool exact = false}) async {
    await _ready;
    final clean = cleanSsid(name, exact: exact);
    if (clean == null || _ssidExceptions.contains(clean)) return false;
    _ssidExceptions.add(clean);
    await _saveSsidExceptions();
    return true;
  }

  Future<void> removeSsidException(String name) async {
    await _ready;
    if (!_ssidExceptions.remove(name)) return;
    await _saveSsidExceptions();
  }

  Future<void> _saveSsidExceptions() async {
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefSsidExceptions, encodeSsids(_ssidExceptions));
    } catch (_) {}
    await AegisBridge.applyNetworkRule();
  }

  LocationAccess _locationAccess = LocationAccess.unknown;

  /// The location access last seen; see [refreshLocationAccess].
  LocationAccess get locationAccess => _locationAccess;

  Future<LocationAccess> refreshLocationAccess() async {
    final access = await AegisBridge.getLocationAccess();
    _locationAccess = access;
    if (!_disposed) notifyListeners();
    return access;
  }

  /// Ask for "Allow all the time", so a Wi-Fi name can be read while the
  /// app is closed (Android 10+).
  Future<LocationAccess> requestBackgroundLocation() async {
    final access = await AegisBridge.requestLocationAccess(background: true);
    _locationAccess = access;
    if (!_disposed) notifyListeners();
    return access;
  }

  /// Ask for location access again, after it was refused.
  Future<LocationAccess> requestLocationAccess() async {
    final access = await AegisBridge.requestLocationAccess();
    _locationAccess = access;
    if (!_disposed) notifyListeners();
    return access;
  }

  /// The name of the Wi-Fi network in use, or null when it cannot be read.
  Future<String?> currentWifiSsid() => AegisBridge.currentWifiSsid();

  int _youtubeRestriction = youtubeRestrictionOff;

  /// YouTube Restricted Mode: [youtubeRestrictionOff] (the default),
  /// [youtubeRestrictionModerate] or [youtubeRestrictionStrict]. It hides
  /// videos and comments for everyone on the device, so it is off by default.
  int get youtubeRestriction => _youtubeRestriction;

  Future<void> setYoutubeRestriction(int level) async {
    await _ready;
    level = level.clamp(youtubeRestrictionOff, youtubeRestrictionStrict);
    if (level == _youtubeRestriction) return;
    _youtubeRestriction = level;
    AegisBridge.setYoutubeRestriction(level);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(prefYoutubeRestriction, level);
    } catch (_) {}
  }

  /// The blocked services by id, each with the time of day it is allowed, or
  /// null when it is blocked all day.
  final Map<String, DailyWindow?> _serviceRules = {};

  /// Until when each service with an allowed time is open now, as applied.
  final Map<String, DateTime> _openServices = {};

  /// Open services with a name the user blocked inside them. Those are opened
  /// without an allow, which would win over the user's rule, and so do not
  /// close by themselves.
  final Set<String> _openWithoutEnd = {};

  /// The blocked services, in the order they are offered.
  List<BlockableService> get chosenServices => [
        for (final service in blockableServices)
          if (_serviceRules.containsKey(service.id)) service,
      ];

  bool isServiceChosen(String id) => _serviceRules.containsKey(id);

  /// When a blocked service is allowed, or null when it never is.
  DailyWindow? serviceWindow(String id) => _serviceRules[id];

  /// Whether a blocked service is inside its allowed time now.
  bool isServiceOpenNow(String id) => _openServices.containsKey(id);

  /// Block a service, always or outside [allowed], or stop blocking it. The
  /// user's own allow and block lists are left alone, and an allow there wins.
  Future<void> setServiceRule(String id,
      {required bool blocked, DailyWindow? allowed}) async {
    await _ready;
    final service = serviceById(id);
    if (service == null) return;
    if (blocked) {
      _serviceRules[id] = allowed == null || allowed.isEmpty ? null : allowed;
    } else {
      _serviceRules.remove(id);
    }
    _applyService(service);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          prefServiceRules, encodeServiceRules(_serviceRules));
    } catch (_) {}
    await _saveTimeWindows();
  }

  /// Bring the rules that depend on the time of day up to date. Runs every
  /// minute, and from the tunnel service while the app is closed.
  Future<void> followClock() async {
    await _evaluateSchedule();
    var changed = false;
    for (final service in chosenServices) {
      if (_openUntil(service) == _openServices[service.id]) continue;
      _applyService(service);
      changed = true;
    }
    await _saveTimeWindows();
    if (changed && !_disposed) notifyListeners();
  }

  DateTime? _openUntil(BlockableService service) {
    final window = _serviceRules[service.id];
    final now = debugNow();
    return window != null && window.contains(now) ? window.endAfter(now) : null;
  }

  /// Every service, blocked or not: the engine may hold the rules of an
  /// earlier run of the app, or of the settings a backup has just replaced.
  void _applyAllServices() {
    if (_settingsRead) blockableServices.forEach(_applyService);
  }

  /// After a change to the user's own lists, which may share a name with a
  /// blocked service. That can change how an open service closes, which the
  /// tunnel service has to know at once: the app may be closed next.
  void _applyChosenServices() {
    chosenServices.forEach(_applyService);
    unawaited(_saveTimeWindows());
  }

  /// Make the engine hold what it should for one service, whatever it held.
  /// The service stays blocked in its allowed time too, with an allow on top
  /// that runs out by itself, so it closes on time whatever happens to the
  /// app.
  void _applyService(BlockableService service) {
    final blocked = _serviceRules.containsKey(service.id);
    final until = _openUntil(service);
    _openWithoutEnd.remove(service.id);
    if (until == null) {
      _openServices.remove(service.id);
    } else {
      _openServices[service.id] = until;
    }

    for (final domain in service.domains) {
      final hasOwnBlock = _blacklist
          .any((rule) => _isUnder(rule, domain) || _isUnder(domain, rule));
      final openWithoutEnd = until != null && hasOwnBlock;
      if (openWithoutEnd) _openWithoutEnd.add(service.id);
      if (blocked && !openWithoutEnd) {
        AegisBridge.addBlacklist(domain);
      } else if (!_blacklist.contains(domain)) {
        AegisBridge.removeBlacklist(domain);
      }
      _applyAllow(domain, serviceUntil: openWithoutEnd ? null : until);
    }

    for (final domain in service.keepOpen) {
      if (blocked && !_blacklist.any((rule) => _isUnder(domain, rule))) {
        AegisBridge.addWhitelist(domain);
      } else {
        _applyAllow(domain);
      }
    }
  }

  /// Allow [domain] as the user's lists and a service's allowed time say, and
  /// not otherwise.
  void _applyAllow(String domain, {DateTime? serviceUntil}) {
    if (_whitelist.contains(domain)) {
      AegisBridge.addWhitelist(domain);
      return;
    }
    final own = temporaryAllowUntil(domain);
    final until = own == null || (serviceUntil?.isAfter(own) ?? false)
        ? serviceUntil
        : own;
    AegisBridge.removeWhitelist(domain);
    if (until != null) AegisBridge.addWhitelistUntil(domain, until);
  }

  static bool _isUnder(String domain, String zone) =>
      domain == zone || domain.endsWith('.$zone');

  /// See [prefTimeWindows].
  Future<void> _saveTimeWindows() async {
    final windows = {
      if (_scheduleEnabled && !_quietHours.isEmpty)
        '${_quietHours.encode()}:${scheduleEnforcing ? 1 : 0}',
      for (final MapEntry(key: id, value: window) in _serviceRules.entries)
        if (window != null) '${window.encode()}:${_appliedState(id)}',
    }.join(',');
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(prefTimeWindows) == windows) return;
      await prefs.setString(prefTimeWindows, windows);
    } catch (_) {}
  }

  int _appliedState(String serviceId) {
    if (_openWithoutEnd.contains(serviceId)) return 1;
    final until = _openServices[serviceId];
    return until == null ? 0 : until.millisecondsSinceEpoch ~/ 1000;
  }

  Future<void> _tunnelRebuild = Future.value();

  /// One rebuild at a time, each with the settings as they are when it runs.
  Future<void> _queueTunnelRebuild() {
    final rebuild = _tunnelRebuild.then((_) => _rebuildTunnel());
    _tunnelRebuild = rebuild;
    return rebuild;
  }

  /// The service builds the tunnel with the settings it was started with and
  /// keeps them for new apps and restarts, so a running tunnel is sent the
  /// current ones and rebuilds itself in place. A stop followed by a start
  /// could see the start lost to the service's own shutdown, leaving
  /// protection off.
  Future<void> _rebuildTunnel() async {
    // A paused tunnel picks the settings up when the pause ends.
    if (!_isVpnActive || isPaused) return;
    if (await AegisBridge.resumeVpn(
        bypassApps: List.of(_bypassApps),
        interceptHardcodedDns: _interceptHardcodedDns)) {
      notifyListeners();
      return;
    }
    // No tunnel up to rebuild: start one with the current settings.
    final started = await AegisBridge.startVpn(
        bypassApps: _bypassApps, interceptHardcodedDns: _interceptHardcodedDns);
    if (started) {
      await _applyBlockedApps();
    } else {
      _isVpnActive = false;
      _stopSimulation();
      _lastError = AegisBridge.lastVpnError ?? 'tunnel_refused';
    }
    notifyListeners();
  }

  void addBypassApp(String packageName) {
    if (packageName.trim().isEmpty) return;
    final clean = packageName.trim();
    if (!_bypassApps.contains(clean)) {
      _bypassApps.add(clean);
      _saveListPref('bypass_apps', _bypassApps);
      _saveAppChoices();
      notifyListeners();
      _queueTunnelRebuild();
    }
  }

  void removeBypassApp(String packageName) {
    if (!_bypassApps.remove(packageName)) return;
    _saveListPref('bypass_apps', _bypassApps);
    _saveAppChoices();
    notifyListeners();
    _queueTunnelRebuild();
  }

  String _newAppPolicy = newAppFilter;
  bool _newAppNotify = false;

  /// What happens to an app installed while protection is on:
  /// [newAppFilter] (the default), [newAppExclude] or [newAppBlock].
  String get newAppPolicy => _newAppPolicy;

  /// Whether every new app is announced, not only those left out or blocked.
  bool get newAppNotify => _newAppNotify;

  /// Blocking new apps needs Android 10, like blocking one app. The version
  /// is known only once the tunnel has run; until then blocking is offered,
  /// and the Android side filters instead on an older version.
  bool get newAppBlockOffered =>
      _androidSdkInt == 0 || perAppSupported || _newAppPolicy == newAppBlock;

  Future<void> setNewAppPolicy(String policy) async {
    await _ready;
    if (!newAppPolicies.contains(policy)) return;
    if (policy == newAppBlock && !newAppBlockOffered) return;
    if (policy == _newAppPolicy) return;
    _newAppPolicy = policy;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefNewAppPolicy, policy);
    } catch (_) {}
    await saveNewAppNoticeTexts();
  }

  Future<void> setNewAppNotify(bool on) async {
    await _ready;
    if (on == _newAppNotify) return;
    _newAppNotify = on;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefNewAppNotify, on);
    } catch (_) {}
    await saveNewAppNoticeTexts();
  }

  /// Take the choices the tunnel service gave new apps into the lists of
  /// left-out and blocked apps. Called when the service says it made one.
  Future<void> takeNewAppChoices() async {
    // Before the saved lists are loaded, a merge would save over them.
    await _ready;
    if (_disposed) return;
    if (await _mergeNewAppChoices()) {
      await _saveAppChoices();
      await _applyBlockedApps();
      notifyListeners();
    } else {
      // Nothing new, but Android also says so when an app that keeps a
      // choice was installed again: a blocked one then runs under a new UID.
      await _applyBlockedApps();
    }
  }

  /// Fold the waiting choices into the lists and save them. True when a list
  /// changed. The service has already rebuilt the tunnel for a left-out app.
  Future<bool> _mergeNewAppChoices() async {
    final choices = await AegisBridge.takeNewAppChoices();
    var bypassChanged = false;
    var blockedChanged = false;
    for (final MapEntry(key: package, value: choice) in choices.entries) {
      if (!newAppPolicies.contains(choice)) continue;
      final exclude = choice == newAppExclude;
      final block = choice == newAppBlock;
      if (exclude != _bypassApps.contains(package)) {
        exclude ? _bypassApps.add(package) : _bypassApps.remove(package);
        bypassChanged = true;
      }
      if (block != _blockedApps.contains(package)) {
        block ? _blockedApps.add(package) : _blockedApps.remove(package);
        blockedChanged = true;
      }
    }
    if (bypassChanged) await _saveListPref('bypass_apps', _bypassApps);
    if (blockedChanged) await _saveListPref('blocked_apps', _blockedApps);
    return bypassChanged || blockedChanged;
  }

  /// Tell the Android side which apps already have a choice, so that a new
  /// install of one (a blocked app installed again) keeps it.
  Future<void> _saveAppChoices() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          prefAppChoices,
          encodeAppChoices({
            for (final package in _bypassApps) package: newAppExclude,
            for (final package in _blockedApps) package: newAppBlock,
          }));
    } catch (_) {}
  }

  /// Packages the user has cut off: every lookup they make is refused.
  final List<String> _blockedApps = [];

  /// The UIDs those packages run under now, which is what the engine is
  /// given. A UID lasts only while its app stays installed, so the choice is
  /// kept by package name and looked up again at every start, of the app and
  /// of the tunnel: with protection off nothing hears an app installed again.
  Set<int> _blockedUids = {};

  List<String> get blockedApps => List.unmodifiable(_blockedApps);

  /// Whether the app behind [uid] is cut off.
  bool isUidBlocked(int uid) => _blockedUids.contains(uid);

  /// Whether [info] can be cut off: an installed app the platform names.
  /// The OS's own UIDs are left out — refusing their lookups breaks the
  /// device rather than an app.
  bool canBlockApp(AppInfo info) =>
      perAppSupported &&
      info.uid >= AppInfo.firstAppUid &&
      info.packageName != null;

  /// Refuse, or allow again, every lookup made by [info]'s app. It applies
  /// to the next lookup; addresses Android already holds for the app keep
  /// working until they expire.
  Future<void> setAppBlocked(AppInfo info, bool blocked) async {
    final package = info.packageName;
    if (package == null || !canBlockApp(info)) return;
    if (blocked == _blockedApps.contains(package)) return;
    if (blocked) {
      _blockedApps.add(package);
      _blockedUids = {..._blockedUids, info.uid};
    } else {
      _blockedApps.remove(package);
      _blockedUids = {..._blockedUids}..remove(info.uid);
    }
    // At once, from what is already known; the look-up below then settles
    // the cases this cannot see, such as two blocked packages sharing a UID.
    AegisBridge.setBlockedUids(_blockedUids.toList()..sort());
    notifyListeners();
    await _saveListPref('blocked_apps', _blockedApps);
    await _saveAppChoices();
    await _applyBlockedApps();
  }

  /// Looks the blocked packages' UIDs up and hands them to the engine. A
  /// failed look-up leaves what is in force alone; a package that is no
  /// longer installed stays in the list and takes effect if it comes back.
  Future<void> _applyBlockedApps() async {
    Map<String, int>? uids;
    while (true) {
      final asked = List<String>.of(_blockedApps);
      uids = await AegisBridge.resolvePackageUids(asked);
      // The list changed while the platform was answering: that answer is
      // about a list nobody holds any more, and applying it would undo the
      // change. Ask again about the list as it is now.
      if (listEquals(asked, _blockedApps)) break;
    }
    if (uids == null) return;
    final next = {
      for (final uid in uids.values)
        if (uid >= AppInfo.firstAppUid) uid,
    };
    final changed =
        next.length != _blockedUids.length || !next.containsAll(_blockedUids);
    _blockedUids = next;
    AegisBridge.setBlockedUids(next.toList()..sort());
    if (changed) notifyListeners();
  }

  /// Update the schedule. Bounds are minutes since midnight; pass null to
  /// leave one unchanged.
  Future<void> setSchedule({
    required bool enabled,
    int? startMinutes,
    int? endMinutes,
  }) async {
    await _ready;
    _scheduleEnabled = enabled;
    if (startMinutes != null) _quietHoursStart = startMinutes % (24 * 60);
    if (endMinutes != null) _quietHoursEnd = endMinutes % (24 * 60);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefScheduleEnabled, _scheduleEnabled);
      await prefs.setInt(_prefQuietStart, _quietHoursStart);
      await prefs.setInt(_prefQuietEnd, _quietHoursEnd);
    } catch (_) {}

    await _evaluateSchedule();
    await _saveTimeWindows();
    notifyListeners();
  }

  /// True when `now` falls inside the quiet-hours window.
  bool isWithinQuietHours(DateTime now) => _quietHours.contains(now);

  DailyWindow get _quietHours => DailyWindow(_quietHoursStart, _quietHoursEnd);

  /// Force the Adult category on inside the window and hand the user's own
  /// setting back when the window ends.
  Future<void> _evaluateSchedule() async {
    final shouldEnforce = _scheduleEnabled && isWithinQuietHours(debugNow());

    if (shouldEnforce && _blockAdultBeforeSchedule == null) {
      _blockAdultBeforeSchedule = _blockAdult;
      await _persistScheduleRestorePoint();
      if (!_blockAdult) {
        await _applyCategory(_adultCategoryId, true);
      }
      notifyListeners();
      return;
    }

    if (!shouldEnforce && _blockAdultBeforeSchedule != null) {
      final restoreTo = _blockAdultBeforeSchedule!;
      _blockAdultBeforeSchedule = null;
      await _persistScheduleRestorePoint();
      if (_blockAdult != restoreTo) {
        await _applyCategory(_adultCategoryId, restoreTo);
      }
      notifyListeners();
    }
  }

  Future<void> _persistScheduleRestorePoint() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_blockAdultBeforeSchedule == null) {
        await prefs.remove(_prefScheduleRestore);
      } else {
        await prefs.setBool(_prefScheduleRestore, _blockAdultBeforeSchedule!);
      }
    } catch (_) {}
  }

  /// Re-check the window on a timer. The schedule has to advance whether or
  /// not the tunnel is up, so this does not ride along on the stats poll.
  void _startScheduleWatcher() {
    _scheduleTimer?.cancel();
    _scheduleTimer = Timer.periodic(const Duration(minutes: 1), (_) async {
      await _ready;
      await followClock();
    });
  }

  /// True if `value` is an IPv4 or IPv6 literal the engine can answer with.
  ///
  /// Kept here rather than using `InternetAddress.tryParse` so the check works
  /// on web too, where `dart:io` is unavailable.
  static bool isValidIpAddress(String value) {
    final ip = value.trim();
    if (ip.isEmpty) return false;

    if (ip.contains(':')) {
      // IPv6: hex groups, at most one `::` run, up to 8 groups.
      if (RegExp(r'[^0-9a-fA-F:]').hasMatch(ip)) return false;
      if (ip.split('::').length > 2) return false;
      final groups = ip.split(':').where((g) => g.isNotEmpty);
      if (groups.length > 8) return false;
      return groups.every((g) => g.length <= 4);
    }

    final octets = ip.split('.');
    if (octets.length != 4) return false;
    return octets.every((o) {
      if (o.isEmpty || o.length > 3) return false;
      final n = int.tryParse(o);
      return n != null && n >= 0 && n <= 255;
    });
  }

  /// Pin a domain to a fixed address. Returns false for input the engine
  /// would silently ignore, so the caller can say so instead of showing a
  /// mapping that never takes effect.
  bool addCustomHost(String domain, String ip) {
    final cleanDomain = domain.trim().toLowerCase();
    final cleanIp = ip.trim();
    if (cleanDomain.isEmpty || !isValidIpAddress(cleanIp)) return false;

    _customHosts[cleanDomain] = cleanIp;
    AegisBridge.addCustomHost(cleanDomain, cleanIp);
    _saveCustomHostsPref();
    notifyListeners();
    return true;
  }

  void removeCustomHost(String domain) {
    final cleanDomain = domain.trim().toLowerCase();
    _customHosts.remove(cleanDomain);
    AegisBridge.removeCustomHost(cleanDomain);
    _saveCustomHostsPref();
    notifyListeners();
  }

  Future<void> _saveCustomHostsPref() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list =
          _customHosts.entries.map((e) => '${e.key}=${e.value}').toList();
      await prefs.setStringList('custom_hosts', list);
    } catch (_) {}
  }

  void _startSimulation() {
    _simulationTimer?.cancel();

    _simulationTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!isVpnActive) return;

      // Read real DNS query logs from Rust native FFI
      final realLogs = AegisBridge.getRecentLogs(limit: 50);
      if (realLogs.isNotEmpty) {
        _logs
          ..clear()
          ..addAll(realLogs.map(DnsLogItem.fromEngine));
      }

      _stats = AegisBridge.getStats();
      if (++_ticksSinceHistory >= _historyEveryTicks) {
        _ticksSinceHistory = 0;
        _dailyHistory = AegisBridge.getDailyHistory();
        _publishBlockedToday();
      }
      unawaited(_resolveNewApps());
      _updateQpsHistory();
      notifyListeners();
    });
  }

  void _updateQpsHistory() {
    final current = (_stats['total_queries'] as num?)?.toDouble() ?? 0.0;
    if (_lastTotalQueries > 0) {
      double delta = current - _lastTotalQueries;
      if (delta < 0) delta = 0;
      _qpsHistory.add(delta);
      if (_qpsHistory.length > 7) {
        _qpsHistory.removeAt(0);
      }
    }
    _lastTotalQueries = current;
  }

  void _stopSimulation() {
    _simulationTimer?.cancel();
  }

  @override
  void dispose() {
    _disposed = true;
    AegisBridge.stopListeningForTunnelState(onTunnelState);
    AegisBridge.stopListeningForNewAppChoices(takeNewAppChoices);
    _simulationTimer?.cancel();
    _pauseTimer?.cancel();
    _autoSyncTimer?.cancel();
    _scheduleTimer?.cancel();
    _temporaryAllowTimer?.cancel();
    super.dispose();
  }
}
