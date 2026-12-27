import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_version.dart';
import '../providers/vpn_provider.dart';
import '../providers/theme_provider.dart';
import '../bridge/aegis_bridge.dart';
import '../services/dns_benchmark_service.dart';
import '../services/config_sync_service.dart';
import '../services/ios_doh_profile_service.dart';
import '../i18n/app_strings.dart';
import 'adult_list_notice.dart';
import 'app_lock_screen.dart';
import 'automation_card.dart';
import 'history_retention_card.dart';
import 'network_rule_card.dart';
import 'new_app_policy_card.dart';
import 'services_screen.dart';

const Color emeraldColor = Color(0xFF10B981);
const Color emeraldDarkColor = Color(0xFF065F46);

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// Owned by the State, not created in `build`.
  ///
  /// These used to be locals inside `build`, and this screen watches
  /// VpnProvider, which notifies every two seconds while the tunnel is up. So
  /// every two seconds both fields were handed a brand new empty controller:
  /// whatever the user had typed vanished mid-sentence, and neither controller
  /// was ever disposed. Typing a DoH URL or a package name while protected was
  /// impossible.
  final TextEditingController _bypassController = TextEditingController();
  final TextEditingController _dohController = TextEditingController();

  bool _dohPrefilled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Show a custom resolver that is already in effect. Done once: the
    // provider notifies every two seconds, and refilling on each of those
    // would overwrite whatever is being typed.
    if (!_dohPrefilled) {
      _dohPrefilled = true;
      final upstream = context.read<VpnProvider>().upstreamDns;
      if (VpnProvider.normalizeCustomUpstream(upstream) != null) {
        _dohController.text = upstream;
      }
    }
  }

  @override
  void dispose() {
    _bypassController.dispose();
    _dohController.dispose();
    super.dispose();
  }

  /// Until this was wired up the field accepted text and did nothing with it.
  void _applyCustomUpstream(
      BuildContext context, VpnProvider vpn, String value) {
    final upstream = VpnProvider.normalizeCustomUpstream(value);
    if (upstream != null) {
      vpn.setUpstreamDns(upstream);
      _dohController.text = upstream;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.get(upstream != null
            ? 'settings_upstream_saved'
            : 'settings_upstream_invalid')),
      ),
    );
  }

  /// Vendor ROMs (MIUI above all) block the tunnel in ways the app cannot work
  /// around and cannot detect from Dart. This dumps what the native side can
  /// see, so a user on a device we cannot reproduce on can report it.
  Future<void> _showVpnDiagnostics(BuildContext context) async {
    final diagnostics = await AegisBridge.getVpnDiagnostics();
    if (!context.mounted) return;

    final rows = diagnostics.isEmpty
        ? {'status': 'no native tunnel on this platform'}
        : diagnostics;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF161B22),
        title: Text(AppStrings.get('vpn_diagnostics'),
            style: const TextStyle(color: Colors.white, fontSize: 16)),
        content: SingleChildScrollView(
          child: SelectableText(
            rows.entries.map((e) => '${e.key}: ${e.value}').join('\n'),
            style: const TextStyle(
                color: Colors.white70, fontSize: 12, fontFamily: 'monospace'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.get('common_close')),
          ),
        ],
      ),
    );
  }

  void _runDnsBenchmark(BuildContext context, VpnProvider vpn) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF161B22),
        content: Row(
          children: [
            const CircularProgressIndicator(color: Colors.cyanAccent),
            const SizedBox(width: 20),
            Text(AppStrings.get('settings_measuring'),
                style: const TextStyle(color: Colors.white)),
          ],
        ),
      ),
    );

    final results = await DnsBenchmarkService.benchmarkAll();
    if (context.mounted) {
      Navigator.pop(context);
      _showBenchmarkResults(context, vpn, results);
    }
  }

  void _showBenchmarkResults(
      BuildContext context, VpnProvider vpn, List<DnsPingResult> results) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF161B22),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.get('benchmark_results'),
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white),
              ),
              const SizedBox(height: 12),
              ...results.map(
                (r) => ListTile(
                  dense: true,
                  title: Text(r.name,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                  subtitle:
                      Text(r.ip, style: TextStyle(color: Colors.grey.shade400)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${r.latencyMs} ms',
                        style: TextStyle(
                          color:
                              r.isFastest ? emeraldColor : Colors.grey.shade300,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (r.isFastest)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: emeraldDarkColor.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(AppStrings.get('settings_fastest'),
                              style: const TextStyle(
                                  color: emeraldColor,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                  onTap: () {
                    vpn.setUpstreamDns('${r.name} (${r.ip})');
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Render minutes-since-midnight in the user's locale and clock format.
  String _formatMinutes(BuildContext context, int minutes) {
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60).format(context);
  }

  Future<void> _pickScheduleBound(
    BuildContext context,
    VpnProvider vpn, {
    required bool isStart,
  }) async {
    final current = isStart ? vpn.quietHoursStart : vpn.quietHoursEnd;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null) return;
    if (!context.mounted || !await requirePin(context)) return;

    final minutes = picked.hour * 60 + picked.minute;
    await vpn.setSchedule(
      enabled: true,
      startMinutes: isStart ? minutes : null,
      endMinutes: isStart ? null : minutes,
    );
  }

  @override
  Widget build(BuildContext context) {
    final vpn = context.watch<VpnProvider>();
    final theme = context.watch<ThemeProvider>();
    final accent = theme.primaryAccent;

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        elevation: 0,
        title: Text(
          AppStrings.get('settings_title'),
          style: const TextStyle(
              fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // App Language Selector (EN, VI, KO, JA)
          Text(
            AppStrings.get('language_title'),
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.bold, color: accent),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildLangChip(context, theme, 'en', '🇺🇸 English'),
              _buildLangChip(context, theme, 'vi', '🇻🇳 Tiếng Việt'),
              _buildLangChip(context, theme, 'ko', '🇰🇷 한국어'),
              _buildLangChip(context, theme, 'ja', '🇯🇵 日本語'),
            ],
          ),

          const SizedBox(height: 24),

          // Cyberpunk Neon Theme Selector
          Text(
            AppStrings.get('theme_title'),
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.bold, color: accent),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildThemeCircle(
                  context, theme, NeonTheme.cyan, Colors.cyanAccent),
              _buildThemeCircle(
                  context, theme, NeonTheme.emerald, emeraldColor),
              _buildThemeCircle(context, theme, NeonTheme.purple,
                  Colors.purpleAccent.shade100),
              _buildThemeCircle(
                  context, theme, NeonTheme.gold, Colors.amberAccent),
            ],
          ),

          const SizedBox(height: 24),

          // Upstream DNS Resolver with Speed Test
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppStrings.get('settings_upstream'),
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.bold, color: accent),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF161B22),
                  side: BorderSide(color: accent),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                icon: Icon(Icons.flash_on, size: 14, color: accent),
                label: Text(AppStrings.get('speed_test'),
                    style: TextStyle(
                        color: accent,
                        fontSize: 10,
                        fontWeight: FontWeight.bold)),
                onPressed: () => _runDnsBenchmark(context, vpn),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildDnsTile(context, vpn, 'Cloudflare (1.1.1.1)',
              AppStrings.get('dns_cloudflare_desc')),
          _buildDnsTile(context, vpn, 'Google (8.8.8.8)',
              AppStrings.get('dns_google_desc')),
          _buildDnsTile(context, vpn, 'AdGuard DNS (94.140.14.14)',
              AppStrings.get('dns_adguard_desc')),
          _buildDnsTile(context, vpn, 'Quad9 (9.9.9.9)',
              AppStrings.get('dns_quad9_desc')),

          const SizedBox(height: 16),
          // Custom DoH / DoT Field
          TextField(
            controller: _dohController,
            style: const TextStyle(color: Colors.white, fontSize: 12),
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            onSubmitted: (value) => _applyCustomUpstream(context, vpn, value),
            decoration: InputDecoration(
              hintText: AppStrings.get('settings_doh_hint'),
              hintStyle: TextStyle(color: Colors.grey.shade600),
              filled: true,
              fillColor: const Color(0xFF161B22),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Colors.white24),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // App-by-App Split Tunneling
          Text(
            AppStrings.get('settings_split_title'),
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.amberAccent),
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.get('settings_split_desc'),
            style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _bypassController,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: AppStrings.get('settings_pkg_hint'),
                    hintStyle: TextStyle(color: Colors.grey.shade600),
                    filled: true,
                    fillColor: const Color(0xFF161B22),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Colors.white24),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber.shade800,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
                onPressed: () async {
                  // An app outside the tunnel is not filtered at all.
                  if (!await requirePin(context)) return;
                  vpn.addBypassApp(_bypassController.text);
                  _bypassController.clear();
                },
                child: Text(AppStrings.get('common_add'),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            children: vpn.bypassApps
                .map(
                  (pkg) => Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF161B22),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(pkg,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 13)),
                        IconButton(
                          icon: const Icon(Icons.close,
                              color: Colors.grey, size: 18),
                          onPressed: () => vpn.removeBypassApp(pkg),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 24),

          // What happens to newly installed apps (the Android tunnel only).
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) ...[
            const NewAppPolicyCard(),
            const SizedBox(height: 24),
          ],

          // Bypass interception
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF161B22),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.gpp_good_rounded,
                        color: Colors.cyanAccent, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppStrings.get('settings_intercept_title'),
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
                    ),
                    Switch(
                      key: const Key('intercept_switch'),
                      value: vpn.interceptHardcodedDns,
                      activeThumbColor: Colors.cyanAccent,
                      onChanged: (val) async {
                        if (!val && !await requirePin(context)) return;
                        if (!context.mounted) return;
                        if (vpn.isVpnActive) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(AppStrings.get('settings_applying')),
                            backgroundColor: Colors.cyan.shade900,
                          ));
                        }
                        vpn.setInterceptHardcodedDns(val);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.get(defaultTargetPlatform == TargetPlatform.android
                      ? 'settings_intercept_desc'
                      : 'settings_intercept_desc_names_only'),
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Trackers served under a site's own domain
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF161B22),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.visibility_off_rounded,
                        color: Colors.cyanAccent, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppStrings.get('settings_cname_title'),
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
                    ),
                    Switch(
                      key: const Key('cname_switch'),
                      value: vpn.blockAliasTrackers,
                      activeThumbColor: Colors.cyanAccent,
                      onChanged: (val) async {
                        if (!val && !await requirePin(context)) return;
                        await vpn.setBlockAliasTrackers(val);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.get('settings_cname_desc'),
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Look-alike (internationalized) domain names
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF161B22),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.translate_rounded,
                        color: Colors.cyanAccent, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppStrings.get('settings_idn_title'),
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
                    ),
                    Switch(
                      key: const Key('idn_switch'),
                      value: vpn.blockIdnDomains,
                      activeThumbColor: Colors.cyanAccent,
                      onChanged: (val) async {
                        if (!val && !await requirePin(context)) return;
                        await vpn.setBlockIdnDomains(val);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.get('settings_idn_desc'),
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // YouTube Restricted Mode
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF161B22),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.smart_display_rounded,
                        color: Colors.cyanAccent, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppStrings.get('settings_youtube_title'),
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.get('settings_youtube_desc'),
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (level, label) in const [
                      (youtubeRestrictionOff, 'settings_youtube_off'),
                      (youtubeRestrictionModerate, 'settings_youtube_moderate'),
                      (youtubeRestrictionStrict, 'settings_youtube_strict'),
                    ])
                      ChoiceChip(
                        key: Key('youtube_restriction_$level'),
                        label: Text(AppStrings.get(label)),
                        selected: vpn.youtubeRestriction == level,
                        selectedColor:
                            Colors.cyanAccent.withValues(alpha: 0.25),
                        onSelected: (_) async {
                          // Loosening it is a parent's call, like turning
                          // any other protection off.
                          if (level < vpn.youtubeRestriction &&
                              !await requirePin(context)) {
                            return;
                          }
                          await vpn.setYoutubeRestriction(level);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Which networks protection applies on (the Android tunnel only).
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) ...[
            const NetworkRuleCard(),
            const SizedBox(height: 24),
          ],

          // Scheduled Parental Controls Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF161B22),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.schedule_rounded,
                            color: Colors.amberAccent, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          AppStrings.get('settings_schedule_title'),
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white),
                        ),
                      ],
                    ),
                    Switch(
                      value: vpn.scheduleEnabled,
                      activeThumbColor: Colors.amberAccent,
                      onChanged: (val) async {
                        if (!val && !await requirePin(context)) return;
                        await vpn.setSchedule(enabled: val);
                      },
                    ),
                  ],
                ),
                if (vpn.scheduleEnabled) ...[
                  const SizedBox(height: 10),
                  Text(
                    AppStrings.get('settings_schedule_desc')
                        .replaceAll(
                            '%1', _formatMinutes(context, vpn.quietHoursStart))
                        .replaceAll(
                            '%2', _formatMinutes(context, vpn.quietHoursEnd)),
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _pickScheduleBound(
                            context,
                            vpn,
                            isStart: true,
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.amberAccent,
                            side: const BorderSide(color: Colors.amberAccent),
                          ),
                          child: Text(AppStrings.get('services_from')
                              .replaceAll(
                                  '%s',
                                  _formatMinutes(
                                      context, vpn.quietHoursStart))),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _pickScheduleBound(
                            context,
                            vpn,
                            isStart: false,
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.amberAccent,
                            side: const BorderSide(color: Colors.amberAccent),
                          ),
                          child: Text(AppStrings.get('services_until')
                              .replaceAll('%s',
                                  _formatMinutes(context, vpn.quietHoursEnd))),
                        ),
                      ),
                    ],
                  ),
                  const AdultListNotice(),
                ],
              ],
            ),
          ),

          const SizedBox(height: 24),

          const ServicesCard(),

          const SizedBox(height: 24),

          const AppLockSettingsCard(),

          const SizedBox(height: 24),

          // Control by automation apps (the Android tunnel only).
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) ...[
            const AutomationCard(),
            const SizedBox(height: 24),
          ],

          if (vpn.historyRetentionOffered) ...[
            const HistoryRetentionCard(),
            const SizedBox(height: 24),
          ],

          // Backup & Restore Config Section
          Text(
            AppStrings.get('settings_backup_title'),
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: Text(AppStrings.get('settings_backup_json')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.cyanAccent,
                    side: const BorderSide(color: Colors.cyanAccent),
                  ),
                  onPressed: () async {
                    final jsonStr =
                        await ConfigSyncService.exportConfigToJson();
                    if (context.mounted) {
                      showDialog<void>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: const Color(0xFF161B22),
                          title: Text(AppStrings.get('settings_exported_title'),
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 14)),
                          content: SingleChildScrollView(
                            child: SelectableText(jsonStr,
                                style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 11,
                                    fontFamily: 'monospace')),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: Text(AppStrings.get('common_close'),
                                  style: const TextStyle(
                                      color: Colors.cyanAccent)),
                            ),
                          ],
                        ),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.upload_rounded, size: 16),
                  label: Text(AppStrings.get('settings_restore_json')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: emeraldColor,
                    side: const BorderSide(color: emeraldColor),
                  ),
                  onPressed: () async {
                    final controller = TextEditingController();
                    showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: const Color(0xFF161B22),
                        title: Text(AppStrings.get('settings_paste_title'),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 14)),
                        content: TextField(
                          controller: controller,
                          maxLines: 6,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 11),
                          decoration: InputDecoration(
                            hintText: AppStrings.get('settings_paste_hint'),
                            hintStyle: const TextStyle(color: Colors.grey),
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(AppStrings.get('common_cancel'),
                                style: const TextStyle(color: Colors.grey)),
                          ),
                          ElevatedButton(
                            onPressed: () async {
                              // A backup can carry allow rules and switch
                              // filters off.
                              if (!await requirePin(ctx)) return;
                              final days = ConfigSyncService.historyRetentionIn(
                                  controller.text);
                              if (days != null &&
                                  (!ctx.mounted ||
                                      !await confirmHistoryRetention(
                                          ctx, vpn, days))) {
                                return;
                              }
                              final success =
                                  await ConfigSyncService.importConfigFromJson(
                                      controller.text);
                              // The restore wrote storage directly, so the
                              // live provider has to re-read it or the UI
                              // keeps showing the pre-restore lists.
                              if (success) {
                                await vpn.reloadFromPreferences();
                              }
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(success
                                        ? AppStrings.get('settings_restored_ok')
                                        : AppStrings.get(
                                            'settings_invalid_json')),
                                    backgroundColor: success
                                        ? emeraldDarkColor
                                        : Colors.red.shade900,
                                  ),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                                backgroundColor: emeraldColor),
                            child: Text(AppStrings.get('common_restore')),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Android VPN diagnostics. Only Android has a vendor layer that can
          // refuse the tunnel without telling the app why.
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) ...[
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: accent,
                side: BorderSide(color: accent.withValues(alpha: 0.5)),
              ),
              icon: const Icon(Icons.medical_information_outlined, size: 16),
              label: Text(AppStrings.get('vpn_diagnostics'),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 12)),
              onPressed: () => _showVpnDiagnostics(context),
            ),
            const SizedBox(height: 24),
          ],

          // iOS Encrypted DNS Profile (.mobileconfig) Setup. iOS-only: on any
          // other platform the profile is meaningless and the loopback server
          // it starts has nothing to serve.
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) ...[
            Text(
              'iOS Encrypted DNS Profile (No \$99 Dev Account Required)',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.bold, color: accent),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF161B22),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Generate & install a native Apple Encrypted DNS (.mobileconfig) profile for system-wide DoH protection on iOS without requiring \$99/yr Network Extension entitlements.',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.black,
                    ),
                    icon: const Icon(Icons.verified_user, size: 16),
                    label: Text(AppStrings.get('settings_ios_profile'),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 12)),
                    onPressed: () async {
                      final configured = vpn.upstreamDns.contains('(')
                          ? RegExp(r'\(([^)]+)\)')
                                  .firstMatch(vpn.upstreamDns)
                                  ?.group(1) ??
                              IosDohProfileService.defaultDohUrl
                          : vpn.upstreamDns;
                      // The profile is a DoH profile; a DNS-over-TLS or
                      // DNS-over-QUIC upstream has no URL to put in it.
                      final dohUrl = !configured.startsWith('https://') &&
                              configured.contains('://')
                          ? IosDohProfileService.defaultDohUrl
                          : configured;
                      final ok = await IosDohProfileService.installProfile(
                          dohUrl: dohUrl);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(ok
                                ? AppStrings.get('settings_profile_ok')
                                : AppStrings.get('settings_profile_failed')),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],

          // The "Export / Import Configuration" section that used to sit here
          // was removed: its button built a JSON string, discarded it, and
          // showed "Config exported successfully: N bytes". Nothing was ever
          // exported. The Backup & Restore section above does the real thing.

          const SizedBox(height: 32),
          Center(
            child: Text(
              'AegisNet v$kAppVersion • Built with Rust & Flutter',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
          ),
          Center(
            child: TextButton.icon(
              key: const Key('open_source_licences'),
              style: TextButton.styleFrom(foregroundColor: accent),
              icon: const Icon(Icons.description_outlined, size: 16),
              label: Text(AppStrings.get('settings_licences'),
                  style: const TextStyle(fontSize: 12)),
              onPressed: () => showLicensePage(
                context: context,
                applicationName: 'AegisNet',
                applicationVersion: kAppVersion,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLangChip(
      BuildContext context, ThemeProvider theme, String code, String name) {
    final isSelected = theme.currentLanguage == code;
    return InkWell(
      onTap: () => theme.setLanguage(code),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.primaryDarkAccent.withValues(alpha: 0.5)
              : const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: isSelected ? theme.primaryAccent : Colors.white10),
        ),
        child: Text(
          name,
          style: TextStyle(
            color: isSelected ? theme.primaryAccent : Colors.grey.shade300,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildThemeCircle(BuildContext context, ThemeProvider theme,
      NeonTheme nTheme, Color color) {
    final isSelected = theme.currentTheme == nTheme;
    return GestureDetector(
      onTap: () => theme.setTheme(nTheme),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(
            color: isSelected ? Colors.white : Colors.transparent,
            width: isSelected ? 3 : 0,
          ),
        ),
      ),
    );
  }

  Widget _buildDnsTile(
      BuildContext context, VpnProvider vpn, String title, String subtitle) {
    final isSelected = vpn.upstreamDns == title;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? Colors.cyanAccent : Colors.white10,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          title: Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14)),
          subtitle: Text(subtitle,
              style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
          trailing: isSelected
              ? const Icon(Icons.check_circle, color: Colors.cyanAccent)
              : null,
          onTap: () => vpn.setUpstreamDns(title),
        ),
      ),
    );
  }
}
