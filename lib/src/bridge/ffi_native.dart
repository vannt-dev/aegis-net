import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

// Native FFI Function Signatures
typedef AegisInitC = Int32 Function();
typedef AegisInitDart = int Function();

typedef AegisLoadRulesC = Uint32 Function(
    Pointer<Utf8> rulesText, Int32 categoryId);
typedef AegisLoadRulesDart = int Function(
    Pointer<Utf8> rulesText, int categoryId);

typedef AegisAddDomainC = Void Function(Pointer<Utf8> domain);
typedef AegisAddDomainDart = void Function(Pointer<Utf8> domain);

typedef AegisAddCustomHostC = Void Function(
    Pointer<Utf8> domain, Pointer<Utf8> ip);
typedef AegisAddCustomHostDart = void Function(
    Pointer<Utf8> domain, Pointer<Utf8> ip);

typedef AegisRemoveCustomHostC = Void Function(Pointer<Utf8> domain);
typedef AegisRemoveCustomHostDart = void Function(Pointer<Utf8> domain);

typedef AegisIsBlockedC = Int32 Function(Pointer<Utf8> domain);
typedef AegisIsBlockedDart = int Function(Pointer<Utf8> domain);

typedef AegisSetBlockedUidsC = Void Function(Pointer<Int32> uids, UintPtr len);
typedef AegisSetBlockedUidsDart = void Function(Pointer<Int32> uids, int len);

typedef AegisSetCategoryC = Void Function(Int32 categoryId, Int32 enabled);
typedef AegisSetCategoryDart = void Function(int categoryId, int enabled);
typedef AegisSetFlagC = Void Function(Int32 enabled);
typedef AegisSetFlagDart = void Function(int enabled);

typedef AegisVoidC = Void Function();
typedef AegisVoidDart = void Function();

typedef AegisSetUpstreamDnsC = Void Function(Pointer<Utf8> upstream);
typedef AegisSetUpstreamDnsDart = void Function(Pointer<Utf8> upstream);

typedef AegisGetStatsC = Pointer<Utf8> Function();
typedef AegisGetStatsDart = Pointer<Utf8> Function();

typedef AegisGetLogsC = Pointer<Utf8> Function(Int32 limit);
typedef AegisGetLogsDart = Pointer<Utf8> Function(int limit);

typedef AegisFreeStringC = Void Function(Pointer<Utf8> str);
typedef AegisFreeStringDart = void Function(Pointer<Utf8> str);

// Cross-process snapshots (iOS: app <-> PacketTunnel extension).
typedef AegisSnapshotC = Int32 Function(Pointer<Utf8> path);
typedef AegisSnapshotDart = int Function(Pointer<Utf8> path);

typedef AegisLoadRulesFromListC = Uint32 Function(
    Pointer<Utf8> rulesText, Int32 categoryId, Pointer<Utf8> listKey);
typedef AegisLoadRulesFromListDart = int Function(
    Pointer<Utf8> rulesText, int categoryId, Pointer<Utf8> listKey);

typedef AegisReplaceRulesC = Uint32 Function(Pointer<Pointer<Utf8>> texts,
    Pointer<Int32> categoryIds, Pointer<Pointer<Utf8>> listKeys, Size count);
typedef AegisReplaceRulesDart = int Function(Pointer<Pointer<Utf8>> texts,
    Pointer<Int32> categoryIds, Pointer<Pointer<Utf8>> listKeys, int count);

typedef AegisExplainC = Pointer<Utf8> Function(Pointer<Utf8> domain);
typedef AegisExplainDart = Pointer<Utf8> Function(Pointer<Utf8> domain);

typedef AegisAddDomainUntilC = Void Function(
    Pointer<Utf8> domain, Uint64 expiresEpochSecs);
typedef AegisAddDomainUntilDart = void Function(
    Pointer<Utf8> domain, int expiresEpochSecs);

typedef AegisHistoryOpenC = Int32 Function(Pointer<Utf8> path, Int32 offset);
typedef AegisHistoryOpenDart = int Function(Pointer<Utf8> path, int offset);
typedef AegisHistoryFlushC = Int32 Function(Int32 offset);
typedef AegisHistoryFlushDart = int Function(int offset);
typedef AegisHistorySetRetentionC = Int32 Function(Int32 days);
typedef AegisHistorySetRetentionDart = int Function(int days);
typedef AegisHistoryClearC = Int32 Function();
typedef AegisHistoryClearDart = int Function();

typedef AegisLoadRulesFileC = Uint32 Function(
    Pointer<Utf8> path, Int32 categoryId);
typedef AegisLoadRulesFileDart = int Function(
    Pointer<Utf8> path, int categoryId);

// Filters one raw DNS payload and writes the reply into the output buffer,
// returning its length (0 = no reply). This is the whole engine — blocking,
// SafeSearch, cache, upstream DoH, SERVFAIL — behind a single call.
typedef AegisHandleDnsC = Size Function(
    Pointer<Uint8> inBuf, Size inLen, Pointer<Uint8> outBuf, Size outMaxLen);
typedef AegisHandleDnsDart = int Function(
    Pointer<Uint8> inBuf, int inLen, Pointer<Uint8> outBuf, int outMaxLen);

class AegisNativeBindings {
  static DynamicLibrary? _lib;
  static bool _isLoaded = false;

  static AegisInitDart? _init;
  static AegisLoadRulesDart? _loadRules;
  static AegisAddDomainDart? _addWhitelist;
  static AegisAddDomainDart? _addBlacklist;
  static AegisAddDomainDart? _removeWhitelist;
  static AegisAddDomainDart? _removeBlacklist;
  static AegisAddCustomHostDart? _addCustomHost;
  static AegisRemoveCustomHostDart? _removeCustomHost;
  static AegisIsBlockedDart? _isDomainBlocked;
  static AegisSetCategoryDart? _setCategory;
  static AegisSetFlagDart? _setBlockDohHosts;
  static AegisSetBlockedUidsDart? _setBlockedUids;
  static AegisVoidDart? _clearDownloadedRules;
  static AegisSetUpstreamDnsDart? _setUpstreamDns;
  static AegisGetStatsDart? _getStatsJson;
  static AegisGetLogsDart? _getRecentLogsJson;
  static AegisFreeStringDart? _freeString;
  static AegisSnapshotDart? _exportSettings;
  static AegisSnapshotDart? _importSettings;
  static AegisSnapshotDart? _exportStats;
  static AegisSnapshotDart? _importStats;
  static AegisLoadRulesFileDart? _loadRulesFile;
  static AegisHandleDnsDart? _handleDnsPacket;

  // Newer calls. Looked up one by one and allowed to be missing: a build from
  // the public repository uses the engine of the last release, which may not
  // have them yet, and one missing call must not cost the whole engine.
  static AegisLoadRulesFromListDart? _loadRulesFromList;
  static AegisReplaceRulesDart? _replaceDownloadedRules;
  static AegisExplainDart? _explainDomain;
  static AegisSetFlagDart? _setCnameUncloaking;
  static AegisSetFlagDart? _setBlockIdnDomains;
  static AegisSetFlagDart? _setYoutubeRestriction;
  static AegisAddDomainUntilDart? _addWhitelistUntil;
  static AegisHistoryOpenDart? _historyOpen;
  static AegisHistoryFlushDart? _historyFlush;
  static AegisHistorySetRetentionDart? _historySetRetention;
  static AegisHistoryClearDart? _historyClear;
  static AegisGetStatsDart? _getHistoryJson;

  /// [lookup] or null when the loaded engine does not have that call.
  static T? _optional<T>(T Function() lookup) {
    try {
      return lookup();
    } catch (_) {
      return null;
    }
  }

  /// Load native Aegis Core shared library
  static bool initNativeLibrary() {
    if (_isLoaded) return true;

    try {
      if (Platform.isAndroid) {
        _lib = DynamicLibrary.open('libaegis_core.so');
      } else if (Platform.isIOS || Platform.isMacOS) {
        _lib = DynamicLibrary.process();
      } else if (Platform.isWindows) {
        _lib = DynamicLibrary.open('aegis_core.dll');
      } else if (Platform.isLinux) {
        _lib = DynamicLibrary.open('libaegis_core.so');
      }

      if (_lib != null) {
        _init = _lib!.lookupFunction<AegisInitC, AegisInitDart>('aegis_init');
        _loadRules = _lib!.lookupFunction<AegisLoadRulesC, AegisLoadRulesDart>(
            'aegis_load_rules');
        _addWhitelist = _lib!
            .lookupFunction<AegisAddDomainC, AegisAddDomainDart>(
                'aegis_add_whitelist');
        _addBlacklist = _lib!
            .lookupFunction<AegisAddDomainC, AegisAddDomainDart>(
                'aegis_add_blacklist');
        _removeWhitelist = _lib!
            .lookupFunction<AegisAddDomainC, AegisAddDomainDart>(
                'aegis_remove_whitelist');
        _removeBlacklist = _lib!
            .lookupFunction<AegisAddDomainC, AegisAddDomainDart>(
                'aegis_remove_blacklist');
        _addCustomHost = _lib!
            .lookupFunction<AegisAddCustomHostC, AegisAddCustomHostDart>(
                'aegis_add_custom_host');
        _removeCustomHost = _lib!
            .lookupFunction<AegisRemoveCustomHostC, AegisRemoveCustomHostDart>(
                'aegis_remove_custom_host');
        _isDomainBlocked = _lib!
            .lookupFunction<AegisIsBlockedC, AegisIsBlockedDart>(
                'aegis_is_domain_blocked');
        _setCategory = _lib!
            .lookupFunction<AegisSetCategoryC, AegisSetCategoryDart>(
                'aegis_set_category');
        _setBlockDohHosts = _lib!
            .lookupFunction<AegisSetFlagC, AegisSetFlagDart>(
                'aegis_set_block_doh_hosts');
        _setBlockedUids = _lib!
            .lookupFunction<AegisSetBlockedUidsC, AegisSetBlockedUidsDart>(
                'aegis_set_blocked_uids');
        _clearDownloadedRules = _lib!.lookupFunction<AegisVoidC, AegisVoidDart>(
            'aegis_clear_downloaded_rules');
        _setUpstreamDns = _lib!
            .lookupFunction<AegisSetUpstreamDnsC, AegisSetUpstreamDnsDart>(
                'aegis_set_upstream_dns');
        _getStatsJson = _lib!.lookupFunction<AegisGetStatsC, AegisGetStatsDart>(
            'aegis_get_stats_json');
        _getRecentLogsJson = _lib!
            .lookupFunction<AegisGetLogsC, AegisGetLogsDart>(
                'aegis_get_recent_logs_json');
        _freeString = _lib!
            .lookupFunction<AegisFreeStringC, AegisFreeStringDart>(
                'aegis_free_string');
        _exportSettings = _lib!
            .lookupFunction<AegisSnapshotC, AegisSnapshotDart>(
                'aegis_export_settings');
        _importSettings = _lib!
            .lookupFunction<AegisSnapshotC, AegisSnapshotDart>(
                'aegis_import_settings');
        _exportStats = _lib!.lookupFunction<AegisSnapshotC, AegisSnapshotDart>(
            'aegis_export_stats');
        _importStats = _lib!.lookupFunction<AegisSnapshotC, AegisSnapshotDart>(
            'aegis_import_stats');
        _loadRulesFile = _lib!
            .lookupFunction<AegisLoadRulesFileC, AegisLoadRulesFileDart>(
                'aegis_load_rules_file');
        _handleDnsPacket = _lib!
            .lookupFunction<AegisHandleDnsC, AegisHandleDnsDart>(
                'aegis_handle_dns_packet');

        _loadRulesFromList = _optional(() => _lib!.lookupFunction<
            AegisLoadRulesFromListC,
            AegisLoadRulesFromListDart>('aegis_load_rules_from_list'));
        _replaceDownloadedRules = _optional(() => _lib!
            .lookupFunction<AegisReplaceRulesC, AegisReplaceRulesDart>(
                'aegis_replace_downloaded_rules'));
        _explainDomain = _optional(() => _lib!
            .lookupFunction<AegisExplainC, AegisExplainDart>(
                'aegis_explain_domain_json'));
        _setCnameUncloaking = _optional(() => _lib!
            .lookupFunction<AegisSetFlagC, AegisSetFlagDart>(
                'aegis_set_cname_uncloaking'));
        _setBlockIdnDomains = _optional(() => _lib!
            .lookupFunction<AegisSetFlagC, AegisSetFlagDart>(
                'aegis_set_block_idn_domains'));
        _setYoutubeRestriction = _optional(() => _lib!
            .lookupFunction<AegisSetFlagC, AegisSetFlagDart>(
                'aegis_set_youtube_restriction'));
        _addWhitelistUntil = _optional(() => _lib!
            .lookupFunction<AegisAddDomainUntilC, AegisAddDomainUntilDart>(
                'aegis_add_whitelist_until'));
        _historyOpen = _optional(() => _lib!
            .lookupFunction<AegisHistoryOpenC, AegisHistoryOpenDart>(
                'aegis_history_open'));
        _historyFlush = _optional(() => _lib!
            .lookupFunction<AegisHistoryFlushC, AegisHistoryFlushDart>(
                'aegis_history_flush'));
        _historySetRetention = _optional(() => _lib!.lookupFunction<
            AegisHistorySetRetentionC,
            AegisHistorySetRetentionDart>('aegis_history_set_retention'));
        _historyClear = _optional(() => _lib!
            .lookupFunction<AegisHistoryClearC, AegisHistoryClearDart>(
                'aegis_history_clear'));
        _getHistoryJson = _optional(() => _lib!
            .lookupFunction<AegisGetStatsC, AegisGetStatsDart>(
                'aegis_get_history_json'));

        _init?.call();
        _isLoaded = true;
        return true;
      }
    } catch (e) {
      _isLoaded = false;
    }
    return false;
  }

  static int loadRules(String rulesText, int categoryId) {
    if (!_isLoaded || _loadRules == null) return 0;
    final ptr = rulesText.toNativeUtf8();
    final count = _loadRules!(ptr, categoryId);
    malloc.free(ptr);
    return count;
  }

  /// Loads rules under a filter list's id so a block can name the list.
  /// Null when the engine predates that call; the caller falls back to
  /// [loadRules].
  static int? loadRulesFromList(String rulesText, int categoryId, String key) {
    if (!_isLoaded || _loadRulesFromList == null) return null;
    final text = rulesText.toNativeUtf8();
    final keyPtr = key.toNativeUtf8();
    try {
      return _loadRulesFromList!(text, categoryId, keyPtr);
    } finally {
      malloc.free(text);
      malloc.free(keyPtr);
    }
  }

  /// [loadRulesFromList] (or [loadRules] without a [key]) on a background
  /// isolate. A big list takes seconds to read, and on the main isolate that
  /// froze the screen until Android offered to close the app. The engine is
  /// one for the whole process, so rules loaded there are the app's rules.
  /// Null when the engine is not loaded.
  static Future<int?> loadRulesInBackground(
      String rulesText, int categoryId, String? key) async {
    if (!_isLoaded) return null;
    return Isolate.run(() {
      // A new isolate starts with none of this class's lookups.
      if (!initNativeLibrary()) return null;
      if (key != null) {
        final count = loadRulesFromList(rulesText, categoryId, key);
        if (count != null) return count;
      }
      return loadRules(rulesText, categoryId);
    });
  }

  /// Puts [lists] in the place of every filter list loaded before, on a
  /// background isolate. The engine filters with the old ones until the new
  /// ones are read, then changes over at once. Returns the number of rules,
  /// or null when the engine is not loaded or predates that call.
  static Future<int?> replaceDownloadedRulesInBackground(
      List<({String content, int categoryId, String listId})> lists) async {
    if (!_isLoaded || _replaceDownloadedRules == null) return null;
    return Isolate.run(() {
      if (!initNativeLibrary()) return null;
      return _replaceRules(lists);
    });
  }

  static int? _replaceRules(
      List<({String content, int categoryId, String listId})> lists) {
    final replace = _replaceDownloadedRules;
    if (replace == null) return null;
    if (lists.isEmpty) return replace(nullptr, nullptr, nullptr, 0);
    return using((arena) {
      final texts = arena<Pointer<Utf8>>(lists.length);
      final categoryIds = arena<Int32>(lists.length);
      final listKeys = arena<Pointer<Utf8>>(lists.length);
      for (final (i, list) in lists.indexed) {
        texts[i] = list.content.toNativeUtf8(allocator: arena);
        categoryIds[i] = list.categoryId;
        listKeys[i] = list.listId.toNativeUtf8(allocator: arena);
      }
      return replace(texts, categoryIds, listKeys, lists.length);
    });
  }

  /// JSON saying whether a lookup of [domain] would be blocked and why, or
  /// null when the engine predates that call.
  static String? explainDomainJson(String domain) {
    if (!_isLoaded || _explainDomain == null || _freeString == null) {
      return null;
    }
    final ptr = domain.toNativeUtf8();
    try {
      final result = _explainDomain!(ptr);
      if (result == nullptr) return null;
      final str = result.toDartString();
      _freeString!(result);
      return str;
    } finally {
      malloc.free(ptr);
    }
  }

  static void addWhitelist(String domain) {
    if (!_isLoaded || _addWhitelist == null) return;
    final ptr = domain.toNativeUtf8();
    _addWhitelist!(ptr);
    malloc.free(ptr);
  }

  /// Allow [domain] until [expiresEpochSecs]. Returns false on an engine
  /// that predates timed allows.
  static bool addWhitelistUntil(String domain, int expiresEpochSecs) {
    if (!_isLoaded || _addWhitelistUntil == null) return false;
    final ptr = domain.toNativeUtf8();
    _addWhitelistUntil!(ptr, expiresEpochSecs);
    malloc.free(ptr);
    return true;
  }

  static void addBlacklist(String domain) {
    if (!_isLoaded || _addBlacklist == null) return;
    final ptr = domain.toNativeUtf8();
    _addBlacklist!(ptr);
    malloc.free(ptr);
  }

  static void removeWhitelist(String domain) {
    if (!_isLoaded || _removeWhitelist == null) return;
    final ptr = domain.toNativeUtf8();
    _removeWhitelist!(ptr);
    malloc.free(ptr);
  }

  static void removeBlacklist(String domain) {
    if (!_isLoaded || _removeBlacklist == null) return;
    final ptr = domain.toNativeUtf8();
    _removeBlacklist!(ptr);
    malloc.free(ptr);
  }

  static void addCustomHost(String domain, String ip) {
    if (!_isLoaded || _addCustomHost == null) return;
    final ptrDomain = domain.toNativeUtf8();
    final ptrIp = ip.toNativeUtf8();
    _addCustomHost!(ptrDomain, ptrIp);
    malloc.free(ptrDomain);
    malloc.free(ptrIp);
  }

  static void removeCustomHost(String domain) {
    if (!_isLoaded || _removeCustomHost == null) return;
    final ptrDomain = domain.toNativeUtf8();
    _removeCustomHost!(ptrDomain);
    malloc.free(ptrDomain);
  }

  /// Whether names that are aliases of a blocked domain are blocked too. A
  /// no-op on an engine that predates the setting.
  static void setCnameUncloaking(bool enabled) {
    if (!_isLoaded || _setCnameUncloaking == null) return;
    _setCnameUncloaking!(enabled ? 1 : 0);
  }

  /// Whether internationalized (look-alike) domain names are blocked. A
  /// no-op on an engine that predates the setting.
  static void setBlockIdnDomains(bool enabled) {
    if (!_isLoaded || _setBlockIdnDomains == null) return;
    _setBlockIdnDomains!(enabled ? 1 : 0);
  }

  /// YouTube Restricted Mode level (0 off, 1 moderate, 2 strict). A no-op on
  /// an engine that predates the setting.
  static void setYoutubeRestriction(int level) {
    if (!_isLoaded || _setYoutubeRestriction == null) return;
    _setYoutubeRestriction!(level);
  }

  static void setBlockDohHosts(bool enabled) {
    if (!_isLoaded || _setBlockDohHosts == null) return;
    _setBlockDohHosts!(enabled ? 1 : 0);
  }

  /// Replaces the engine's list of apps whose lookups are all refused.
  static void setBlockedUids(List<int> uids) {
    if (!_isLoaded || _setBlockedUids == null) return;
    if (uids.isEmpty) {
      _setBlockedUids!(nullptr, 0);
      return;
    }
    final buffer = malloc<Int32>(uids.length);
    try {
      buffer.asTypedList(uids.length).setAll(0, uids);
      _setBlockedUids!(buffer, uids.length);
    } finally {
      malloc.free(buffer);
    }
  }

  static void setCategory(int categoryId, bool enabled) {
    if (!_isLoaded || _setCategory == null) return;
    _setCategory!(categoryId, enabled ? 1 : 0);
  }

  static void clearDownloadedRules() {
    if (!_isLoaded || _clearDownloadedRules == null) return;
    _clearDownloadedRules!();
  }

  static void setUpstreamDns(String upstream) {
    if (!_isLoaded || _setUpstreamDns == null) return;
    final ptr = upstream.toNativeUtf8();
    _setUpstreamDns!(ptr);
    malloc.free(ptr);
  }

  static bool isDomainBlocked(String domain) {
    if (!_isLoaded || _isDomainBlocked == null) return false;
    final ptr = domain.toNativeUtf8();
    final res = _isDomainBlocked!(ptr);
    malloc.free(ptr);
    return res == 1;
  }

  /// 0 on success, negative on failure (see shared_state::SnapshotError).
  static int _snapshotCall(AegisSnapshotDart? fn, String path) {
    if (!_isLoaded || fn == null) return -1;
    final ptr = path.toNativeUtf8();
    final status = fn(ptr);
    malloc.free(ptr);
    return status;
  }

  static int exportSettings(String path) =>
      _snapshotCall(_exportSettings, path);

  static int importSettings(String path) =>
      _snapshotCall(_importSettings, path);

  static int exportStats(String path) => _snapshotCall(_exportStats, path);

  static int importStats(String path) => _snapshotCall(_importStats, path);

  static int loadRulesFile(String path, int categoryId) {
    if (!_isLoaded || _loadRulesFile == null) return 0;
    final ptr = path.toNativeUtf8();
    final count = _loadRulesFile!(ptr, categoryId);
    malloc.free(ptr);
    return count;
  }

  /// Runs one DNS query through the engine. Returns the reply to send back, or
  /// null when the engine is absent or produced nothing.
  ///
  /// Blocks for as long as the upstream DoH lookup takes (up to 2.5s on a cache
  /// miss), so callers must not run this on an isolate that also drives UI.
  static Uint8List? handleDnsPacket(Uint8List query) {
    if (!_isLoaded || _handleDnsPacket == null || query.isEmpty) return null;

    // A reply can be larger than the request; mirror the headroom the Android
    // JNI bridge gives it.
    final outMax = query.length + 1500;
    final inPtr = malloc<Uint8>(query.length);
    final outPtr = malloc<Uint8>(outMax);
    try {
      inPtr.asTypedList(query.length).setAll(0, query);
      final written = _handleDnsPacket!(inPtr, query.length, outPtr, outMax);
      if (written <= 0) return null;
      return Uint8List.fromList(outPtr.asTypedList(written));
    } finally {
      malloc.free(inPtr);
      malloc.free(outPtr);
    }
  }

  /// Keeps the per-day history in [path]; see `aegis_history_open`. -1 when
  /// the engine predates the history.
  static int historyOpen(String path, int utcOffsetSeconds) {
    if (!_isLoaded || _historyOpen == null) return -1;
    final ptr = path.toNativeUtf8();
    try {
      return _historyOpen!(ptr, utcOffsetSeconds);
    } finally {
      malloc.free(ptr);
    }
  }

  static int historyFlush(int utcOffsetSeconds) {
    if (!_isLoaded || _historyFlush == null) return -1;
    return _historyFlush!(utcOffsetSeconds);
  }

  /// Whether the engine can keep a shorter history, or none, and clear it.
  static bool get hasHistoryRetention =>
      _isLoaded && _historySetRetention != null && _historyClear != null;

  /// See `aegis_history_set_retention`. Negative when it was not done.
  static int historySetRetention(int days) =>
      hasHistoryRetention ? _historySetRetention!(days) : -1;

  /// See `aegis_history_clear`. Negative when it was not done.
  static int historyClear() => hasHistoryRetention ? _historyClear!() : -1;

  /// The per-day history as JSON, or null when the engine predates it.
  static String? getHistoryJson() {
    if (!_isLoaded || _getHistoryJson == null || _freeString == null) {
      return null;
    }
    final ptr = _getHistoryJson!();
    if (ptr == nullptr) return null;
    final str = ptr.toDartString();
    _freeString!(ptr);
    return str;
  }

  static String? getStatsJson() {
    if (!_isLoaded || _getStatsJson == null || _freeString == null) return null;
    final ptr = _getStatsJson!();
    if (ptr == nullptr) return null;
    final str = ptr.toDartString();
    _freeString!(ptr);
    return str;
  }

  static String? getRecentLogsJson(int limit) {
    if (!_isLoaded || _getRecentLogsJson == null || _freeString == null) {
      return null;
    }
    final ptr = _getRecentLogsJson!(limit);
    if (ptr == nullptr) return null;
    final str = ptr.toDartString();
    _freeString!(ptr);
    return str;
  }
}
