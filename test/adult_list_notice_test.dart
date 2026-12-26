import 'dart:io';

import 'package:aegis_net/src/bridge/aegis_bridge.dart';
import 'package:aegis_net/src/i18n/app_strings.dart';
import 'package:aegis_net/src/providers/theme_provider.dart';
import 'package:aegis_net/src/providers/vpn_provider.dart';
import 'package:aegis_net/src/screens/adult_list_notice.dart';
import 'package:aegis_net/src/screens/settings_screen.dart';
import 'package:aegis_net/src/services/rule_downloader_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _adult = RuleDownloaderService.adultListId;
const _off = 'This schedule has nothing to block with yet: the list '
    '“StevenBlack Adult Hosts” is switched off.';
const _missing = 'This schedule has nothing to block with yet: the list '
    '“StevenBlack Adult Hosts” has not been synced.';

/// Quiet hours switch the Adult filter on, which has nothing to block with
/// until the adult list is on and downloaded. Settings used to keep quiet
/// about that.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late bool online;

  Future<CategoryListState> state() => RuleDownloaderService.categoryListState(
      RuleDownloaderService.adultCategory);

  setUp(() async {
    AppStrings.lang = 'en';
    SharedPreferences.setMockInitialValues({
      'disabled_filter_sources': ['hagezi_multi', _adult],
    });
    // Opened here, or it would belong to the clock of a widget test.
    await SharedPreferences.getInstance();
    dir = Directory.systemTemp.createTempSync('aegis_adult_');
    RuleDownloaderService.cacheDirForTest = dir;
    online = true;
    RuleDownloaderService.fetcher = (url) async => !online
        ? null
        : url.contains('porn-only')
            ? '0.0.0.0 adult-only.example\n'
            : '0.0.0.0 ads-only.example\n';
    AegisBridge.clearDownloadedRules();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('com.aegisnet/vpn'),
            (call) async {
      return call.method == 'getVpnDiagnostics'
          ? <String, dynamic>{'sdkInt': 34}
          : null;
    });
  });

  tearDown(() {
    RuleDownloaderService.fetcher = RuleDownloaderService.fetchFilterContent;
    RuleDownloaderService.cacheDirForTest = null;
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  group('the state of the adult list', () {
    test('goes from off to in use', () async {
      await RuleDownloaderService.loadSources();
      expect(await state(), CategoryListState.off);

      await RuleDownloaderService.setSourceEnabled(_adult, true);
      expect(await state(), CategoryListState.missing);

      await RuleDownloaderService.syncAllFilters();
      expect(await state(), CategoryListState.inUse);

      await RuleDownloaderService.setSourceEnabled(_adult, false);
      expect(await state(), CategoryListState.off);
    });

    test('a list that could not be downloaded is not in use', () async {
      online = false;
      await RuleDownloaderService.loadSources();
      await RuleDownloaderService.setSourceEnabled(_adult, true);
      await RuleDownloaderService.syncAllFilters();
      expect(await state(), CategoryListState.missing);
    });

    test('switched on again, a list counts once it is loaded', () async {
      await RuleDownloaderService.loadSources();
      await RuleDownloaderService.setSourceEnabled(_adult, true);
      await RuleDownloaderService.syncAllFilters();
      await RuleDownloaderService.setSourceEnabled(_adult, false);
      await RuleDownloaderService.syncAllFilters();

      // The saved copy is still there, but the engine no longer has it.
      await RuleDownloaderService.setSourceEnabled(_adult, true);
      expect(AegisBridge.isDomainBlocked('adult-only.example'), isFalse);
      expect(await state(), CategoryListState.missing);

      await RuleDownloaderService.loadCachedFilters();
      expect(await state(), CategoryListState.inUse);
    });

    test('at start the saved copy counts before it is loaded', () async {
      await RuleDownloaderService.loadSources();
      await RuleDownloaderService.setSourceEnabled(_adult, true);
      await RuleDownloaderService.syncAllFilters();
      RuleDownloaderService.cacheDirForTest = dir; // a new process
      expect(await state(), CategoryListState.inUse);
    });
  });

  test('every text exists in every language', () {
    for (final lang in AppStrings.languages) {
      for (final key in [
        'quiet_list_off',
        'quiet_list_missing',
        'quiet_list_turn_on',
        'quiet_list_download',
        'quiet_list_working',
        'quiet_list_failed',
      ]) {
        expect(AppStrings.rawFor(lang, key), isNotNull,
            reason: '$lang is missing $key');
      }
      for (final key in ['quiet_list_off', 'quiet_list_missing']) {
        expect(AppStrings.rawFor(lang, key), contains('%s'), reason: lang);
      }
    }
  });

  group('the notice', () {
    final notice = find.byKey(const Key('adult_list_notice'));

    // The saved copies are real files, which a widget test's clock leaves
    // waiting: let them move on until the screen shows what is expected.
    Future<void> until(WidgetTester tester, bool Function() done) async {
      for (var i = 0; i < 400 && !done(); i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 2)));
        await tester.pump();
      }
      expect(done(), isTrue, reason: 'the screen never got there');
    }

    Future<void> shows(WidgetTester tester, Finder finder) =>
        until(tester, () => finder.evaluate().isNotEmpty);
    Future<void> hides(WidgetTester tester, Finder finder) =>
        until(tester, () => finder.evaluate().isEmpty);

    Future<void> pump(WidgetTester tester) async {
      await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: AdultListNotice())));
      await shows(tester, find.text(_off));
    }

    final button = find.byKey(const Key('adult_list_fix'));

    testWidgets('switches the list on, downloads it and goes away',
        (tester) async {
      await pump(tester);
      expect(find.text('Switch on and download'), findsOneWidget);

      await tester.tap(button);
      await tester.pump();
      expect(find.text('Downloading the lists…'), findsOneWidget);
      expect(tester.widget<TextButton>(button).onPressed, isNull);

      await hides(tester, notice);
      expect(AegisBridge.isDomainBlocked('adult-only.example'), isTrue);
    });

    testWidgets('says when the download failed, and tries again',
        (tester) async {
      online = false;
      await pump(tester);
      await tester.tap(button);
      await shows(tester, find.textContaining('could not be downloaded'));
      expect(find.text(_missing), findsOneWidget);

      online = true;
      await tester.tap(find.text('Download now'));
      await tester.pump();
      expect(find.textContaining('could not be downloaded'), findsNothing);
      await hides(tester, notice);
    });

    testWidgets('follows a switch made on another screen', (tester) async {
      await pump(tester);
      await tester.runAsync(() async {
        await RuleDownloaderService.setSourceEnabled(_adult, true);
        await RuleDownloaderService.syncAllFilters();
      });
      await hides(tester, notice);

      await tester.runAsync(
          () => RuleDownloaderService.setSourceEnabled(_adult, false));
      await shows(tester, find.text(_off));
    });

    testWidgets('is in Settings only while the schedule is on', (tester) async {
      RuleDownloaderService.cacheDirForTest = null; // no files here
      final vpn = VpnProvider(enableSimulation: false);
      await tester.runAsync(() => vpn.ready);
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: vpn),
          ChangeNotifierProvider.value(value: ThemeProvider()),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(AdultListNotice, skipOffstage: false), findsNothing);

      await tester.runAsync(() => vpn.setSchedule(enabled: true));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(notice, 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text(_off), findsOneWidget);
      vpn.dispose();
    });
  });
}
