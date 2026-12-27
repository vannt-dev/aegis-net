import 'dart:typed_data';

/// Web / Stub implementation when dart:ffi is unavailable
class AegisNativeBindings {
  static bool initNativeLibrary() => false;

  /// No engine, so no reply. Callers must answer the query themselves rather
  /// than dropping it — see DnsMessage.buildServfail.
  static Uint8List? handleDnsPacket(Uint8List query) => null;
  static int loadRules(String rulesText, int categoryId) => 0;
  static int? loadRulesFromList(String rulesText, int categoryId, String key) =>
      null;
  static Future<int?> loadRulesInBackground(
          String rulesText, int categoryId, String? key) async =>
      null;
  static Future<int?> replaceDownloadedRulesInBackground(
          List<({String content, int categoryId, String listId})>
              lists) async =>
      null;
  static String? explainDomainJson(String domain) => null;
  static void addWhitelist(String domain) {}
  static bool addWhitelistUntil(String domain, int expiresEpochSecs) => false;
  static void addBlacklist(String domain) {}
  static void removeWhitelist(String domain) {}
  static void removeBlacklist(String domain) {}
  static void addCustomHost(String domain, String ip) {}
  static void removeCustomHost(String domain) {}
  static void setCategory(int categoryId, bool enabled) {}
  static void setBlockDohHosts(bool enabled) {}
  static void setCnameUncloaking(bool enabled) {}
  static void setBlockIdnDomains(bool enabled) {}
  static void setYoutubeRestriction(int level) {}
  static void setBlockedUids(List<int> uids) {}
  static void clearDownloadedRules() {}
  static void setUpstreamDns(String upstream) {}
  static bool isDomainBlocked(String domain) => false;
  static String? getStatsJson() => null;
  static int historyOpen(String path, int utcOffsetSeconds) => -1;
  static int historyFlush(int utcOffsetSeconds) => -1;
  static bool get hasHistoryRetention => false;
  static int historySetRetention(int days) => -1;
  static int historyClear() => -1;
  static String? getHistoryJson() => null;
  static String? getRecentLogsJson(int limit) => null;

  // Cross-process snapshots. -1 mirrors the native "no engine" status.
  static int exportSettings(String path) => -1;
  static int importSettings(String path) => -1;
  static int exportStats(String path) => -1;
  static int importStats(String path) => -1;
  static int loadRulesFile(String path, int categoryId) => 0;
}
