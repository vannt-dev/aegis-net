import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aegis_net/src/bridge/aegis_bridge.dart';
import 'package:aegis_net/src/i18n/app_strings.dart';
import 'package:aegis_net/src/providers/app_lock_provider.dart';
import 'package:aegis_net/src/providers/daily_window.dart';
import 'package:aegis_net/src/providers/service_block.dart';
import 'package:aegis_net/src/providers/theme_provider.dart';
import 'package:aegis_net/src/providers/vpn_provider.dart';
import 'package:aegis_net/src/screens/services_screen.dart';
import 'package:aegis_net/src/screens/settings_screen.dart';
import 'package:aegis_net/src/services/config_sync_service.dart';
import 'package:aegis_net/src/services/headless_restore.dart';
import 'package:aegis_net/src/services/pin_hasher.dart';

const _channel = MethodChannel('com.aegisnet/vpn');

/// Blocking whole services (TikTok, YouTube, ...), each with an optional time
/// of day when it is allowed.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final evening = DailyWindow(17 * 60, 19 * 60);
  late DateTime clock;

  DateTime at(int hour, [int minute = 0]) =>
      DateTime(2026, 12, 24, hour, minute);

  int secs(DateTime at) => at.millisecondsSinceEpoch ~/ 1000;

  bool blocked(String domain) => AegisBridge.isDomainBlocked(domain);

  Future<VpnProvider> start() async {
    final vpn = VpnProvider(enableSimulation: false)..debugNow = () => clock;
    addTearDown(vpn.dispose);
    await vpn.ready;
    return vpn;
  }

  setUp(() {
    AppStrings.lang = 'en';
    SharedPreferences.setMockInitialValues({});
    AegisBridge.debugResetEngine();
    AegisBridge.debugForgetRules();
    clock = at(12);
    AegisBridge.debugNow = () => clock;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
      if (call.method == 'getVpnDiagnostics') {
        return <String, dynamic>{'sdkInt': 34};
      }
      return null;
    });
  });

  tearDown(() {
    AegisBridge.debugForgetRules();
    AegisBridge.debugNow = DateTime.now;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  group('daily window', () {
    test('its end is exclusive, and it may run past midnight', () {
      expect(evening.contains(at(16, 59)), isFalse);
      expect(evening.contains(at(17)), isTrue);
      expect(evening.contains(at(18, 59)), isTrue);
      expect(evening.contains(at(19)), isFalse);

      final night = DailyWindow(22 * 60, 6 * 60);
      expect(night.contains(at(23)), isTrue);
      expect(night.contains(at(2)), isTrue);
      expect(night.contains(at(6)), isFalse);
    });

    test('a window that ends when it starts is empty', () {
      final empty = DailyWindow(17 * 60, 17 * 60);
      expect(empty.isEmpty, isTrue);
      expect(empty.contains(at(17)), isFalse);
    });

    test('it ends today, or tomorrow for the evening half of a night', () {
      expect(evening.endAfter(at(17)), at(19));
      const night = DailyWindow(22 * 60, 6 * 60);
      expect(night.endAfter(at(23, 30)), DateTime(2026, 12, 25, 6));
      expect(night.endAfter(at(2)), at(6));
    });

    test('reads back what it wrote and nothing else', () {
      expect(DailyWindow.parse(evening.encode()), evening);
      for (final bad in ['', '5', '5-', 'a-b', '-1-5', '0-1440', '1-2-3']) {
        expect(DailyWindow.parse(bad), isNull, reason: bad);
      }
    });
  });

  group('service list', () {
    test('no domain is listed twice or under another one', () {
      final all = [for (final s in blockableServices) ...s.domains];
      expect(all.toSet().length, all.length);
      for (final domain in all) {
        for (final other in all) {
          expect(domain.endsWith('.$other'), isFalse,
              reason: '$domain is under $other');
        }
      }
      expect({for (final s in blockableServices) s.id}.length,
          blockableServices.length);
    });

    test('domains other services or other apps need are left out', () {
      // Google sign-in, the Play Store, Drive's player, Facebook login,
      // link shorteners and hosting shared with others.
      const shared = [
        'accounts.google.com',
        'www.googleapis.com',
        'play.googleapis.com',
        'lh3.googleusercontent.com',
        'lh3.ggpht.com',
        's.ytimg.com',
        'www.gstatic.com',
        'accounts.youtube.com',
        'www.youtubeeducation.com',
        'www.facebook.com',
        'graph.facebook.com',
        'static.xx.fbcdn.net',
        't.co',
        'fast.com',
        'client-api.arkoselabs.com',
        'abc.us-west-2.playback.live-video.net',
      ];
      for (final domain in shared) {
        expect(serviceOf(domain), isNull, reason: domain);
      }
    });

    test('names the service behind a domain, whole labels only', () {
      expect(serviceOf('www.tiktok.com')?.id, 'tiktok');
      expect(serviceOf('TIKTOK.com.')?.id, 'tiktok');
      expect(serviceOf('youtubei.googleapis.com')?.id, 'youtube');
      expect(serviceOf('www.threads.com')?.id, 'instagram');
      expect(serviceOf('nottiktok.com'), isNull);
      expect(serviceOf('netflix.com')?.id, 'netflix');
      expect(serviceOf('unix.com'), isNull, reason: 'not x.com');
    });
  });

  group('blocking', () {
    test('nothing is blocked until a service is chosen', () async {
      final vpn = await start();
      expect(vpn.chosenServices, isEmpty);
      for (final service in blockableServices) {
        for (final domain in service.domains) {
          expect(blocked(domain), isFalse, reason: domain);
        }
      }
    });

    test('a chosen service is blocked, others are not, and it is saved',
        () async {
      final vpn = await start();
      await vpn.setServiceRule('tiktok', blocked: true);

      expect(blocked('www.tiktok.com'), isTrue);
      expect(blocked('api16-normal.tiktokv.com'), isTrue);
      expect(blocked('www.youtube.com'), isFalse);
      expect(blocked('www.roblox.com'), isFalse);

      final again = await start();
      expect([for (final s in again.chosenServices) s.id], ['tiktok']);

      await again.setServiceRule('tiktok', blocked: false);
      expect(blocked('www.tiktok.com'), isFalse);
      expect((await start()).chosenServices, isEmpty);
    });

    test('blocking YouTube keeps Google sign-in working', () async {
      final vpn = await start();
      await vpn.setServiceRule('youtube', blocked: true);
      expect(blocked('www.youtube.com'), isTrue);
      expect(blocked('music.youtube.com'), isTrue);
      expect(blocked('youtubei.googleapis.com'), isTrue);
      expect(blocked('accounts.youtube.com'), isFalse);
      expect(blocked('accounts.google.com'), isFalse);
      expect(blocked('www.googleapis.com'), isFalse);
    });

    test('is allowed inside its window and blocked outside it', () async {
      final vpn = await start();
      await vpn.setServiceRule('roblox', blocked: true, allowed: evening);
      expect(blocked('www.roblox.com'), isTrue);

      clock = at(17);
      await vpn.followClock();
      expect(blocked('www.roblox.com'), isFalse);
      expect(vpn.isServiceOpenNow('roblox'), isTrue);

      clock = at(19);
      await vpn.followClock();
      expect(blocked('www.roblox.com'), isTrue);
      expect(vpn.isServiceOpenNow('roblox'), isFalse);
    });

    test('closes on time with nothing running', () async {
      final vpn = await start();
      await vpn.setServiceRule('roblox', blocked: true, allowed: evening);
      clock = at(17);
      await vpn.followClock();
      clock = at(18, 59);
      expect(blocked('www.roblox.com'), isFalse);
      clock = at(19);
      expect(blocked('www.roblox.com'), isTrue);
    });

    test('stays open past midnight', () async {
      final vpn = await start();
      await vpn.setServiceRule('roblox',
          blocked: true, allowed: const DailyWindow(22 * 60, 6 * 60));
      clock = at(23, 30);
      await vpn.followClock();
      expect(blocked('www.roblox.com'), isFalse);
      clock = DateTime(2026, 12, 25, 5, 59);
      expect(blocked('www.roblox.com'), isFalse);
      clock = DateTime(2026, 12, 25, 6);
      expect(blocked('www.roblox.com'), isTrue);
    });

    test('narrowing or removing the window closes it at once', () async {
      clock = at(18);
      final vpn = await start();
      await vpn.setServiceRule('roblox', blocked: true, allowed: evening);
      expect(blocked('www.roblox.com'), isFalse);
      await vpn.setServiceRule('roblox',
          blocked: true, allowed: const DailyWindow(17 * 60, 17 * 60 + 30));
      expect(blocked('www.roblox.com'), isTrue);

      await vpn.setServiceRule('roblox', blocked: true, allowed: evening);
      expect(blocked('www.roblox.com'), isFalse);
      await vpn.setServiceRule('roblox', blocked: true);
      expect(blocked('www.roblox.com'), isTrue);
    });

    test('unblocking inside the window leaves nothing behind', () async {
      AegisBridge.loadRulesText('ads.tiktok.com');
      addTearDown(AegisBridge.clearDownloadedRules);
      clock = at(18);
      final vpn = await start();
      await vpn.setServiceRule('tiktok', blocked: true, allowed: evening);
      await vpn.setServiceRule('tiktok', blocked: false);
      expect(blocked('www.tiktok.com'), isFalse);
      expect(blocked('ads.tiktok.com'), isTrue, reason: 'on a filter list');
    });

    test('each service keeps its own window', () async {
      final vpn = await start();
      await vpn.setServiceRule('roblox', blocked: true, allowed: evening);
      await vpn.setServiceRule('tiktok',
          blocked: true, allowed: const DailyWindow(8 * 60, 9 * 60));
      await vpn.setServiceRule('discord', blocked: true);

      clock = at(8, 30);
      await vpn.followClock();
      expect(blocked('www.roblox.com'), isTrue);
      expect(blocked('www.tiktok.com'), isFalse);
      expect(blocked('discord.com'), isTrue);

      clock = at(18);
      await vpn.followClock();
      expect(blocked('www.roblox.com'), isFalse);
      expect(blocked('www.tiktok.com'), isTrue);
      expect(blocked('discord.com'), isTrue);
    });

    test('an empty window means blocked all day', () async {
      final vpn = await start();
      await vpn.setServiceRule('roblox',
          blocked: true, allowed: const DailyWindow(60, 60));
      expect(vpn.serviceWindow('roblox'), isNull);
      expect(blocked('www.roblox.com'), isTrue);
    });

    test('starting inside or outside a window applies it at once', () async {
      SharedPreferences.setMockInitialValues(
          {prefServiceRules: 'roblox=1020-1140'});
      clock = at(18);
      await start();
      expect(blocked('www.roblox.com'), isFalse);
      clock = at(20);
      await start();
      expect(blocked('www.roblox.com'), isTrue);
    });
  });

  group('next to the user\'s own rules', () {
    test('unblocking a service leaves the user\'s own block alone', () async {
      SharedPreferences.setMockInitialValues({
        'blacklist': ['tiktok.com'],
      });
      final vpn = await start();
      await vpn.setServiceRule('tiktok', blocked: true);
      await vpn.setServiceRule('tiktok', blocked: false);
      expect(blocked('www.tiktok.com'), isTrue);
      expect(blocked('api16-normal.tiktokv.com'), isFalse);
      expect(vpn.blacklist, ['tiktok.com']);
    });

    test('taking a domain off the block list leaves the service blocked',
        () async {
      final vpn = await start();
      await vpn.setServiceRule('tiktok', blocked: true);
      vpn.addBlacklistDomain('tiktok.com');
      vpn.removeBlacklistDomain('tiktok.com');
      expect(blocked('www.tiktok.com'), isTrue);
    });

    test('a domain the user allows stays open, and stays on the list',
        () async {
      SharedPreferences.setMockInitialValues({
        'whitelist': ['discord.com'],
      });
      final vpn = await start();
      await vpn.setServiceRule('discord', blocked: true);
      expect(blocked('discord.com'), isFalse);
      expect(blocked('cdn.discordapp.com'), isTrue);

      await vpn.setServiceRule('discord', blocked: false);
      expect(vpn.whitelist, ['discord.com']);
    });

    test('a timed allow opens a blocked service domain for that time',
        () async {
      final vpn = await start();
      await vpn.setServiceRule('twitch', blocked: true);
      vpn.allowDomainFor('twitch.tv', const Duration(minutes: 15));
      expect(blocked('www.twitch.tv'), isFalse);
      vpn.stopTemporaryAllow('twitch.tv');
      expect(blocked('www.twitch.tv'), isTrue);
    });

    test('a timed allow longer than the window outlives it', () async {
      clock = at(18, 50);
      final vpn = await start();
      await vpn.setServiceRule('twitch', blocked: true, allowed: evening);
      vpn.allowDomainFor('twitch.tv', const Duration(hours: 1));
      clock = at(19);
      await vpn.followClock();
      expect(blocked('www.twitch.tv'), isFalse);
      expect(blocked('usher.ttvnw.net'), isTrue);
      clock = at(19, 50);
      expect(blocked('www.twitch.tv'), isTrue);
    });

    test('a name the user blocked stays blocked in the allowed time', () async {
      SharedPreferences.setMockInitialValues({
        'blacklist': ['ads.tiktok.com', 'tiktokv.com'],
      });
      final vpn = await start();
      await vpn.setServiceRule('tiktok', blocked: true, allowed: evening);
      clock = at(18);
      await vpn.followClock();
      expect(blocked('www.tiktok.com'), isFalse);
      expect(blocked('ads.tiktok.com'), isTrue);
      expect(blocked('api.tiktokv.com'), isTrue);
      // Nothing closes that one by itself, so the tunnel service is told.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(prefTimeWindows), '1020-1140:1');

      clock = at(19);
      await vpn.followClock();
      expect(blocked('www.tiktok.com'), isTrue);
      expect(prefs.getString(prefTimeWindows), '1020-1140:0');
    });

    test('blocking a name in an open service leaves its end to the clock check',
        () async {
      clock = at(18);
      final vpn = await start();
      await vpn.setServiceRule('tiktok', blocked: true, allowed: evening);
      vpn.addBlacklistDomain('ads.tiktok.com');
      await pumpEventQueue();
      // The app may be closed before it next looks at the clock itself.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(prefTimeWindows), '1020-1140:1');

      vpn.removeBlacklistDomain('ads.tiktok.com');
      await pumpEventQueue();
      expect(prefs.getString(prefTimeWindows), '1020-1140:${secs(at(19))}');
    });

    test('Google sign-in is not reopened against the user\'s own block',
        () async {
      SharedPreferences.setMockInitialValues({
        'blacklist': ['youtube.com'],
      });
      final vpn = await start();
      await vpn.setServiceRule('youtube', blocked: true);
      expect(blocked('accounts.youtube.com'), isTrue);
      vpn.removeBlacklistDomain('youtube.com');
      expect(blocked('accounts.youtube.com'), isFalse);
      expect(blocked('www.youtube.com'), isTrue);
    });

    test('the user\'s own allow of the sign-in name outlives the service',
        () async {
      SharedPreferences.setMockInitialValues({
        'blacklist': ['youtube.com'],
        'whitelist': ['accounts.youtube.com'],
      });
      final vpn = await start();
      await vpn.setServiceRule('youtube', blocked: true);
      await vpn.setServiceRule('youtube', blocked: false);
      expect(blocked('accounts.youtube.com'), isFalse);
      expect(blocked('www.youtube.com'), isTrue);
    });
  });

  group('with the app closed', () {
    test('the tunnel service is told each window and what was applied',
        () async {
      final prefs = await SharedPreferences.getInstance();
      final vpn = await start();
      expect(prefs.getString(prefTimeWindows), isEmpty);

      await vpn.setServiceRule('roblox', blocked: true, allowed: evening);
      expect(prefs.getString(prefTimeWindows), '1020-1140:0');

      clock = at(18);
      await vpn.followClock();
      final open = '1020-1140:${secs(at(19))}';
      expect(prefs.getString(prefTimeWindows), open);

      // Quiet hours follow the same clock.
      await vpn.setSchedule(
          enabled: true, startMinutes: 22 * 60, endMinutes: 6 * 60);
      expect(prefs.getString(prefTimeWindows), '1320-360:0,$open');

      // A service blocked all day has nothing to watch.
      await vpn.setServiceRule('roblox', blocked: true);
      await vpn.setSchedule(enabled: false);
      expect(prefs.getString(prefTimeWindows), isEmpty);
    });

    test('a run without the screen applies the hour and says it is done',
        () async {
      SharedPreferences.setMockInitialValues({
        prefServiceRules: 'roblox=1020-1140',
        'schedule_enabled': true,
        'quiet_hours_start_minutes': 1050,
        'quiet_hours_end_minutes': 1080,
      });
      final categories = <int, bool>{};
      AegisBridge.debugSetCategoryOverride = (id, on) => categories[id] = on;
      addTearDown(() => AegisBridge.debugSetCategoryOverride = null);
      var done = 0;

      Future<void> runAt(DateTime time) {
        clock = time;
        return applyTimeRulesWithoutUi(
            done: () async => done++, now: () => clock);
      }

      await runAt(at(16));
      expect(blocked('www.roblox.com'), isTrue);

      await runAt(at(17, 35));
      expect(blocked('www.roblox.com'), isFalse);
      expect(categories[3], isTrue, reason: 'quiet hours began');

      await runAt(at(19));
      expect(blocked('www.roblox.com'), isTrue);
      expect(categories[3], isFalse, reason: 'quiet hours ended');
      expect(done, 3);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(prefTimeWindows), '1050-1080:0,1020-1140:0');
    });

    test('a later run knows what an earlier one opened', () async {
      SharedPreferences.setMockInitialValues(
          {prefServiceRules: 'youtube=1020-1140'});
      Future<void> runAt(DateTime time) {
        clock = time;
        return applyTimeRulesWithoutUi(done: () async {}, now: () => clock);
      }

      await runAt(at(12));
      expect(blocked('www.youtube.com'), isTrue);
      expect(blocked('accounts.youtube.com'), isFalse);
      await runAt(at(18));
      expect(blocked('www.youtube.com'), isFalse);
      await runAt(at(19));
      expect(blocked('www.youtube.com'), isTrue);
    });

    test('that run starts the engine and leaves the lists alone', () async {
      SharedPreferences.setMockInitialValues(
          {prefServiceRules: 'tiktok=always', 'block_ads': false});
      final categories = <int>[];
      AegisBridge.debugSetCategoryOverride = (id, on) => categories.add(id);
      addTearDown(() => AegisBridge.debugSetCategoryOverride = null);
      expect(AegisBridge.debugEngineInitialized, isFalse);
      await applyTimeRulesWithoutUi(done: () async {}, now: () => clock);
      expect(AegisBridge.debugEngineInitialized, isTrue);
      expect(blocked('www.tiktok.com'), isTrue);
      expect(categories, isEmpty, reason: 'only what depends on the time');
    });
  });

  group('stored rules', () {
    test('read back, and skip a service this version does not know', () {
      final rules = decodeServiceRules(
          'tiktok=always,roblox=1020-1140,myspace=always,x=9-9,=,,reddit');
      expect(rules, {'tiktok': null, 'roblox': evening, 'x': null});
      expect(decodeServiceRules(encodeServiceRules(rules)), rules);
      expect(decodeServiceRules(null), isEmpty);
    });

    test('a time that cannot be read means blocked all day', () {
      for (final time in ['soon', '', '1020-9999', '-1-5', '9' * 3000]) {
        expect(decodeServiceRules('netflix=$time'), {'netflix': null},
            reason: time);
      }
    });

    test('a huge value is refused, not worked through', () async {
      final huge = 'tiktok=always,' * 300000;
      expect(decodeServiceRules(huge), isEmpty);

      SharedPreferences.setMockInitialValues(
          {prefServiceRules: 'roblox=always'});
      final config =
          jsonDecode(await ConfigSyncService.exportConfigToJson()) as Map;
      config[prefServiceRules] = huge;
      expect(await ConfigSyncService.importConfigFromJson(jsonEncode(config)),
          isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(prefServiceRules), 'roblox=always');
    });

    test('a backup that no longer blocks a service opens it', () async {
      final none = await ConfigSyncService.exportConfigToJson();
      final vpn = await start();
      await vpn.setServiceRule('tiktok', blocked: true);
      await vpn.setServiceRule('youtube', blocked: true);
      expect(await ConfigSyncService.importConfigFromJson(none), isTrue);
      await vpn.reloadFromPreferences();
      expect(vpn.chosenServices, isEmpty);
      expect(blocked('www.tiktok.com'), isFalse);
      expect(blocked('www.youtube.com'), isFalse);
    });

    test('a backup keeps only what this version knows', () async {
      final config =
          jsonDecode(await ConfigSyncService.exportConfigToJson()) as Map;
      config[prefServiceRules] = 'myspace=always,tiktok=later';
      await ConfigSyncService.importConfigFromJson(jsonEncode(config));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(prefServiceRules), 'tiktok=always');
    });

    test('settings that cannot be read do not unblock anything', () async {
      final vpn = await start();
      await vpn.setServiceRule('tiktok', blocked: true);
      SharedPreferences.setMockInitialValues(
          {'block_ads': 'broken', prefServiceRules: 'tiktok=always'});
      await start();
      expect(blocked('www.tiktok.com'), isTrue);
      await applyTimeRulesWithoutUi(done: () async {}, now: () => clock);
      expect(blocked('www.tiktok.com'), isTrue);
    });

    test('travel in a backup', () async {
      SharedPreferences.setMockInitialValues(
          {prefServiceRules: 'tiktok=always,roblox=1020-1140'});
      final json = await ConfigSyncService.exportConfigToJson();

      SharedPreferences.setMockInitialValues({});
      final vpn = await start();
      expect(await ConfigSyncService.importConfigFromJson(json), isTrue);
      await vpn.reloadFromPreferences();
      expect(blocked('www.tiktok.com'), isTrue);
      expect(vpn.serviceWindow('roblox'), evening);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(prefTimeWindows), '1020-1140:0');
    });

    test('a backup from before the setting changes nothing', () async {
      final json = await ConfigSyncService.exportConfigToJson();
      final old = jsonDecode(json) as Map<String, dynamic>
        ..remove(prefServiceRules);
      SharedPreferences.setMockInitialValues(
          {prefServiceRules: 'tiktok=always'});
      expect(await ConfigSyncService.importConfigFromJson(jsonEncode(old)),
          isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(prefServiceRules), 'tiktok=always');
    });

    test('a damaged backup value is ignored', () async {
      final json = await ConfigSyncService.exportConfigToJson();
      final bad = jsonDecode(json) as Map<String, dynamic>
        ..[prefServiceRules] = 5;
      expect(await ConfigSyncService.importConfigFromJson(jsonEncode(bad)),
          isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(prefServiceRules), isNull);
    });
  });

  group('loosening', () {
    test('is any minute allowed that was not before', () {
      const wide = DailyWindow(16 * 60, 20 * 60);
      expect(windowLoosens(null, evening), isTrue);
      expect(windowLoosens(evening, null), isFalse);
      expect(windowLoosens(evening, wide), isTrue);
      expect(windowLoosens(wide, evening), isFalse);
      expect(
          windowLoosens(evening, const DailyWindow(18 * 60, 20 * 60)), isTrue);
      expect(windowLoosens(evening, evening), isFalse);
    });
  });

  test('the log and "test a domain" name the service', () async {
    final vpn = await start();
    await vpn.setServiceRule('tiktok', blocked: true);
    final verdict = vpn.testDomain('www.tiktok.com');
    expect(verdict.blocked, isTrue);
    expect(verdict.describe(), 'Blocked service: TikTok');

    DnsLogItem log(String domain) => DnsLogItem.fromEngine({
          'id': 1,
          'timestamp': 1760000000,
          'domain': domain,
          'blocked': true,
          'reason': 'custom_rule',
        });
    expect(vpn.logReasonText(log('api16-normal.tiktokv.com')),
        'Blocked service: TikTok');

    // The user's own rule is named as such, a service domain or not.
    vpn.addBlacklistDomain('tiktok.com');
    vpn.addBlacklistDomain('ads.example');
    expect(
        vpn.logReasonText(log('www.tiktok.com')), 'Blocked by your block list');
    expect(vpn.logReasonText(log('ads.example')), 'Blocked by your block list');
    expect(vpn.testDomain('www.tiktok.com').describe(),
        'Blocked by your block list');
  });

  test('an allowed name says which rule allowed it', () async {
    clock = at(18);
    final vpn = await start();
    await vpn.setServiceRule('tiktok', blocked: true, allowed: evening);
    await vpn.setServiceRule('youtube', blocked: true);
    String why(String domain) => vpn.testDomain(domain).describe();
    expect(why('www.tiktok.com'), 'Allowed: in the allowed time of TikTok');
    expect(why('accounts.youtube.com'),
        'Kept open: signing in to other services needs it');
    vpn.addWhitelistDomain('tiktok.com');
    expect(why('www.tiktok.com'), 'Allowed by your allow list');

    // An old entry about a service that is not blocked, allowed by a rule of
    // the user's that is gone.
    expect(
        vpn.logReasonText(DnsLogItem(
            id: '1',
            domain: 'www.roblox.com',
            isBlocked: false,
            timestamp: clock,
            reason: 'allowlist')),
        'Allowed by your allow list');
  });

  test('every text exists in every language', () {
    for (final lang in AppStrings.languages) {
      for (final key in [
        'reason_service',
        'reason_service_open',
        'reason_service_kept',
        'services_title',
        'services_desc',
        'services_choose',
        'services_none',
        'services_all_day',
        'services_window',
        'services_open_now',
        'services_add_time',
        'services_from',
        'services_until',
        'services_remove_time',
        'services_pick_from',
        'services_pick_until',
        'services_limits_title',
        'services_limits',
      ]) {
        expect(AppStrings.rawFor(lang, key), isNotNull,
            reason: '$lang is missing $key');
      }
    }
  });

  group('screens', () {
    Future<void> pump(WidgetTester tester, VpnProvider vpn, Widget home,
        {AppLockProvider? lock}) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: vpn),
            ChangeNotifierProvider.value(value: ThemeProvider()),
            if (lock != null) ChangeNotifierProvider.value(value: lock),
          ],
          child: MaterialApp(home: home),
        ),
      );
      await tester.pumpAndSettle();
    }

    // Made and disposed of inside the test, whose clock its timers use.
    Future<VpnProvider> startIn(WidgetTester tester) async {
      final vpn = VpnProvider(enableSimulation: false, clock: () => clock);
      await tester.runAsync(() => vpn.ready);
      return vpn;
    }

    Future<void> tap(WidgetTester tester, Key key) async {
      final finder = find.byKey(key);
      await tester.scrollUntilVisible(finder, 200,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('settings lead to the list, and a switch blocks a service',
        (tester) async {
      final vpn = await startIn(tester);
      await pump(tester, vpn, const SettingsScreen());
      await tap(tester, const Key('choose_services'));
      expect(find.byType(ServicesScreen), findsOneWidget);

      await tap(tester, const Key('service_switch_tiktok'));
      expect(blocked('www.tiktok.com'), isTrue);
      expect(find.text('Blocked all day'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.textContaining('TikTok · Blocked all day'), findsOneWidget);
      vpn.dispose();
    });

    testWidgets('an allowed time is added with the time picker',
        (tester) async {
      final vpn = await startIn(tester);
      await vpn.setServiceRule('tiktok', blocked: true);
      await pump(tester, vpn, const ServicesScreen());

      await tap(tester, const Key('service_add_tiktok'));
      expect(find.text('Allowed from'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Allowed until'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(vpn.serviceWindow('tiktok'), evening);
      expect(
          find.text('Allowed 5:00 PM to 7:00 PM, blocked the rest of the day'),
          findsOneWidget);

      await tap(tester, const Key('service_remove_time_tiktok'));
      expect(vpn.serviceWindow('tiktok'), isNull);
      expect(vpn.isServiceChosen('tiktok'), isTrue);
      vpn.dispose();
    });

    testWidgets('cancelling the picker changes nothing', (tester) async {
      final vpn = await startIn(tester);
      await vpn.setServiceRule('tiktok', blocked: true);
      await pump(tester, vpn, const ServicesScreen());
      await tap(tester, const Key('service_add_tiktok'));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(vpn.serviceWindow('tiktok'), isNull);
      vpn.dispose();
    });

    testWidgets('with the app lock on, loosening asks for the PIN',
        (tester) async {
      var now = DateTime(2026, 12, 24, 9);
      final lock = AppLockProvider(
        clock: () => now,
        iterations: 10,
        hash: (pin, salt, iterations) async =>
            PinHasher.pbkdf2(utf8.encode(pin), salt, iterations),
      );
      final vpn = await startIn(tester);
      await lock.ready;
      await lock.setPin('2468');
      now = now.add(const Duration(minutes: 2));
      await pump(tester, vpn, const ServicesScreen(), lock: lock);
      final dialog = find.byKey(const ValueKey('pin_check_dialog'));

      // Blocking is not loosening.
      await tap(tester, const Key('service_switch_tiktok'));
      expect(dialog, findsNothing);
      expect(vpn.isServiceChosen('tiktok'), isTrue);

      // An allowed time is.
      await tap(tester, const Key('service_add_tiktok'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(dialog, findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('pin_cancel')));
      await tester.pumpAndSettle();
      expect(vpn.serviceWindow('tiktok'), isNull);

      // So is unblocking.
      await tap(tester, const Key('service_switch_tiktok'));
      expect(dialog, findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('pin_cancel')));
      await tester.pumpAndSettle();
      expect(vpn.isServiceChosen('tiktok'), isTrue);
      vpn.dispose();
      lock.dispose();
    });
  });
}
