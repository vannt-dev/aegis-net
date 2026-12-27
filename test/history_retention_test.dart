import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aegis_net/src/bridge/aegis_bridge.dart';
import 'package:aegis_net/src/i18n/app_strings.dart';
import 'package:aegis_net/src/providers/app_lock_provider.dart';
import 'package:aegis_net/src/providers/daily_history.dart';
import 'package:aegis_net/src/providers/theme_provider.dart';
import 'package:aegis_net/src/providers/vpn_provider.dart';
import 'package:aegis_net/src/screens/analytics_screen.dart';
import 'package:aegis_net/src/screens/logs_screen.dart';
import 'package:aegis_net/src/screens/settings_screen.dart';
import 'package:aegis_net/src/services/config_sync_service.dart';
import 'package:aegis_net/src/services/pin_hasher.dart';

const _channel = MethodChannel('com.aegisnet/vpn');

/// How long the history is kept, whether names are kept, and deleting it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final engineDays = <int>[];
  var cleared = 0;
  var engineWorks = true;

  setUp(() {
    AppStrings.lang = 'en';
    SharedPreferences.setMockInitialValues({});
    AegisBridge.debugResetEngine();
    engineDays.clear();
    cleared = 0;
    engineWorks = true;
    AegisBridge.debugSetHistoryRetentionOverride = (days) {
      engineDays.add(days);
      return engineWorks;
    };
    AegisBridge.debugClearHistoryOverride = () {
      cleared++;
      return engineWorks;
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async => null);
  });

  tearDown(() {
    AegisBridge.debugSetHistoryRetentionOverride = null;
    AegisBridge.debugClearHistoryOverride = null;
    AegisBridge.debugDailyHistoryOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  DnsLogItem query(String domain) => DnsLogItem(
        id: domain,
        domain: domain,
        isBlocked: true,
        timestamp: DateTime.now(),
      );

  Future<int?> saved() async =>
      (await SharedPreferences.getInstance()).getInt(prefHistoryRetention);

  test('without a choice the engine is left alone', () async {
    // The default pushed over settings that could not be read would bring
    // names back that the user switched off.
    final vpn = VpnProvider(enableSimulation: false);
    await vpn.ready;
    expect(vpn.historyRetention, 30);
    expect(vpn.keepsDomainNames, isTrue);
    expect(engineDays, isEmpty);
    vpn.dispose();
  });

  test('a choice reaches the engine, is saved, and is there at the next start',
      () async {
    final vpn = VpnProvider(enableSimulation: false);
    expect(await vpn.setHistoryRetention(7), isTrue);
    expect(engineDays, [7]);
    expect(await saved(), 7);
    vpn.dispose();

    final next = VpnProvider(enableSimulation: false);
    await next.ready;
    expect(next.historyRetention, 7);
    expect(engineDays, [7, 7]);
    next.dispose();
  });

  test('off and delete now empty the log the app holds itself', () async {
    final vpn = VpnProvider(enableSimulation: false);
    await vpn.ready;
    vpn.debugSetLogs([query('ads.example')]);
    await vpn.setHistoryRetention(7);
    expect(vpn.logs, hasLength(1));
    await vpn.setHistoryRetention(historyNamesOff);
    expect(vpn.logs, isEmpty);
    expect(vpn.keepsDomainNames, isFalse);

    await vpn.setHistoryRetention(30);
    vpn.debugSetLogs([query('ads.example')]);
    expect(await vpn.clearHistory(), isTrue);
    expect(vpn.logs, isEmpty);
    expect(cleared, 1);
    vpn.dispose();
  });

  test('the choice travels in a backup, and a bad value is ignored', () async {
    SharedPreferences.setMockInitialValues({prefHistoryRetention: 0});
    final json = await ConfigSyncService.exportConfigToJson();
    expect(jsonDecode(json)[prefHistoryRetention], 0);

    SharedPreferences.setMockInitialValues({});
    final vpn = VpnProvider(enableSimulation: false);
    await vpn.ready;
    vpn.debugSetLogs([query('ads.example')]);
    expect(await ConfigSyncService.importConfigFromJson(json), isTrue);
    await vpn.reloadFromPreferences();
    expect(engineDays, [0]);
    expect(vpn.logs, isEmpty);
    vpn.dispose();

    for (final bad in [5, -1, '7', null]) {
      final data = jsonDecode(json) as Map<String, dynamic>
        ..[prefHistoryRetention] = bad;
      SharedPreferences.setMockInitialValues({prefHistoryRetention: 1});
      expect(await ConfigSyncService.importConfigFromJson(jsonEncode(data)),
          isTrue);
      expect(await saved(), 1, reason: '$bad');
    }
  });

  test("the history stays out of the phone's own backup", () {
    const main = 'android/app/src/main';
    final name = RegExp(r'File\(context\.filesDir, "([^"]+)"\)').firstMatch(
        File('$main/kotlin/com/aegisnet/app/AegisVpnService.kt')
            .readAsStringSync())![1]!;
    final manifest = File('$main/AndroidManifest.xml').readAsStringSync();
    // One file for Android 11 and older, one with two sections for 12 and up.
    for (final (attribute, file, sections) in [
      ('fullBackupContent', 'backup_rules', 1),
      ('dataExtractionRules', 'data_extraction_rules', 2),
    ]) {
      expect(manifest, contains('android:$attribute="@xml/$file"'));
      final rules = File('$main/res/xml/$file.xml').readAsStringSync();
      expect('<exclude domain="file" path="$name" />'.allMatches(rules),
          hasLength(sections));
    }
  });

  group('the settings card', () {
    Future<VpnProvider> pump(WidgetTester tester, Widget screen,
        {AppLockProvider? lock}) async {
      final vpn = VpnProvider(enableSimulation: false);
      await tester.runAsync(() => vpn.ready);
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: vpn),
          ChangeNotifierProvider.value(value: ThemeProvider()),
          if (lock != null)
            ChangeNotifierProvider<AppLockProvider?>.value(value: lock),
        ],
        child: MaterialApp(home: screen),
      ));
      await tester.pumpAndSettle();
      return vpn;
    }

    Finder choice(int days) => find.byKey(Key('history_retention_$days'));
    final confirm = find.byKey(const Key('history_delete_confirm'));

    Future<void> show(WidgetTester tester) async {
      final clear = find.byKey(const Key('history_clear'));
      await tester.scrollUntilVisible(clear, 300,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(clear);
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, Finder what) async {
      await tester.tap(what);
      await tester.pumpAndSettle();
    }

    testWidgets('asks before it deletes, and only then', (tester) async {
      final vpn = await pump(tester, const SettingsScreen());
      await show(tester);
      expect(tester.widget<ChoiceChip>(choice(30)).selected, isTrue);

      await tap(tester, choice(7));
      expect(find.text('Delete older history?'), findsOneWidget);
      await tap(tester, find.text('CANCEL'));
      expect(engineDays, isEmpty);
      expect(vpn.historyRetention, 30);

      await tap(tester, choice(7));
      await tap(tester, confirm);
      expect(engineDays, [7]);

      // Longer deletes nothing.
      await tap(tester, choice(30));
      expect(confirm, findsNothing);
      expect(engineDays, [7, 30]);

      await tap(tester, choice(0));
      expect(find.text('Turn the history off?'), findsOneWidget);
      await tap(tester, confirm);
      expect(engineDays.last, 0);
      expect(tester.widget<ChoiceChip>(choice(0)).selected, isTrue);

      // Off still has the counts of thirty days, so seven is fewer.
      await tap(tester, choice(7));
      expect(find.text('Delete older history?'), findsOneWidget);
      await tap(tester, confirm);
      expect(engineDays.last, 7);
      vpn.dispose();
    });

    testWidgets('delete now confirms, and says when it did not work',
        (tester) async {
      final vpn = await pump(tester, const SettingsScreen());
      await show(tester);
      final clear = find.byKey(const Key('history_clear'));
      await tap(tester, clear);
      await tap(tester, find.text('CANCEL'));
      expect(cleared, 0);

      await tap(tester, clear);
      await tester.tap(confirm);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(cleared, 1);
      expect(find.text('History deleted'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));

      engineWorks = false;
      await tap(tester, clear);
      await tester.tap(confirm);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('could not be changed'), findsOneWidget);
      vpn.dispose();
    });

    testWidgets('asks for the PIN first when there is one', (tester) async {
      var clock = DateTime(2026, 12, 27, 9);
      final lock = AppLockProvider(
        clock: () => clock,
        iterations: 10,
        hash: (pin, salt, iterations) async =>
            PinHasher.pbkdf2(utf8.encode(pin), salt, iterations),
      );
      await tester.runAsync(() async {
        await lock.ready;
        await lock.setPin('1234');
      });
      // Past the minute in which a PIN just entered is not asked for again.
      clock = clock.add(const Duration(minutes: 2));
      final vpn = await pump(tester, const SettingsScreen(), lock: lock);
      await show(tester);
      for (final what in [
        choice(0),
        choice(7),
        find.byKey(const Key('history_clear')),
      ]) {
        await tap(tester, what);
        expect(confirm, findsNothing);
        expect(find.byKey(const ValueKey('pin_key_ok')), findsOneWidget);
        await tap(tester, find.text('CANCEL'));
      }
      expect(engineDays, isEmpty);
      expect(cleared, 0);
      vpn.dispose();
      lock.dispose();
    });

    testWidgets('a backup that keeps less asks before it is restored',
        (tester) async {
      SharedPreferences.setMockInitialValues({prefHistoryRetention: 0});
      final off = await ConfigSyncService.exportConfigToJson();
      SharedPreferences.setMockInitialValues({'blacklist': <String>[]});
      final vpn = await pump(tester, const SettingsScreen());
      final open = find.text(AppStrings.get('settings_restore_json'));
      await tester.scrollUntilVisible(open, 300,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(open);
      await tester.pumpAndSettle();

      final restore = find.text(AppStrings.get('common_restore'));
      await tap(tester, open);
      await tester.enterText(find.byType(TextField).last, off);
      await tap(tester, restore);
      expect(find.text('Turn the history off?'), findsOneWidget);
      await tap(tester, find.text('CANCEL').last);
      expect(await saved(), isNull, reason: 'nothing was restored');
      expect(engineDays, isEmpty);

      await tap(tester, restore);
      await tap(tester, confirm);
      expect(await saved(), 0);
      expect(engineDays, [0]);
      expect(vpn.keepsDomainNames, isFalse);
      vpn.dispose();
    });

    testWidgets('is not offered with an engine that cannot do it',
        (tester) async {
      AegisBridge.debugSetHistoryRetentionOverride = null;
      final vpn = await pump(tester, const SettingsScreen());
      await tester.scrollUntilVisible(find.text('Open source licences'), 300,
          scrollable: find.byType(Scrollable).first);
      expect(find.byKey(const Key('history_retention_card')), findsNothing);
      vpn.dispose();
    });

    testWidgets('a saved Off is not claimed where the engine cannot follow it',
        (tester) async {
      AegisBridge.debugSetHistoryRetentionOverride = null;
      SharedPreferences.setMockInitialValues({prefHistoryRetention: 0});
      final vpn = await pump(tester, const LogsScreen());
      expect(vpn.keepsDomainNames, isTrue);
      expect(find.text(AppStrings.get('history_names_off')), findsNothing);
      expect(find.text(AppStrings.get('logs_empty')), findsOneWidget);
      vpn.dispose();
    });

    testWidgets('the other screens say that names are not kept',
        (tester) async {
      SharedPreferences.setMockInitialValues({prefHistoryRetention: 0});
      final note = find.text(AppStrings.rawFor('en', 'history_names_off')!);
      var vpn = await pump(tester, const LogsScreen());
      expect(note, findsOneWidget);
      vpn.dispose();
      vpn = await pump(tester, const AnalyticsScreen());
      expect(note, findsNWidgets(2));
      vpn.dispose();
    });

    testWidgets('the history says what period it shows', (tester) async {
      for (final (days, title) in [
        (30, 'Last 30 Days'),
        (7, 'Last 7 Days'),
        (1, 'Today'),
        (0, 'Last 30 Days'),
      ]) {
        SharedPreferences.setMockInitialValues({prefHistoryRetention: days});
        AegisBridge.debugDailyHistoryOverride = () => const [];
        final vpn = await pump(tester, const AnalyticsScreen());
        await tester.scrollUntilVisible(
            find.byKey(const Key('daily_history_empty')), 300);
        expect(find.text(title), findsOneWidget, reason: '$days');
        vpn.dispose();
      }
    });
  });
}
