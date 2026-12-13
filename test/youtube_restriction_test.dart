import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aegis_net/src/bridge/aegis_bridge.dart';
import 'package:aegis_net/src/i18n/app_strings.dart';
import 'package:aegis_net/src/providers/block_reason.dart';
import 'package:aegis_net/src/providers/theme_provider.dart';
import 'package:aegis_net/src/providers/vpn_provider.dart';
import 'package:aegis_net/src/screens/settings_screen.dart';
import 'package:aegis_net/src/services/config_sync_service.dart';

const _channel = MethodChannel('com.aegisnet/vpn');

/// The optional YouTube Restricted Mode setting (off, moderate, strict).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final engineLevel = <int>[];

  setUp(() {
    AppStrings.lang = 'en';
    SharedPreferences.setMockInitialValues({});
    AegisBridge.debugResetEngine();
    engineLevel.clear();
    AegisBridge.debugSetYoutubeRestrictionOverride = engineLevel.add;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          if (call.method == 'getVpnDiagnostics') {
            return <String, dynamic>{'sdkInt': 34};
          }
          return null;
        });
  });

  tearDown(() {
    AegisBridge.debugSetYoutubeRestrictionOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  test('defaults off, reaches the engine, and is saved', () async {
    final vpn = VpnProvider(enableSimulation: false);
    await vpn.ready;
    expect(vpn.youtubeRestriction, youtubeRestrictionOff);
    expect(engineLevel, [youtubeRestrictionOff]);

    await vpn.setYoutubeRestriction(youtubeRestrictionStrict);
    expect(vpn.youtubeRestriction, youtubeRestrictionStrict);
    expect(engineLevel.last, youtubeRestrictionStrict);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('youtube_restriction'), youtubeRestrictionStrict);

    await vpn.setYoutubeRestriction(youtubeRestrictionModerate);
    expect(engineLevel.last, youtubeRestrictionModerate);
    expect(prefs.getInt('youtube_restriction'), youtubeRestrictionModerate);

    // A level the engine does not know is held to strict.
    await vpn.setYoutubeRestriction(7);
    expect(vpn.youtubeRestriction, youtubeRestrictionStrict);
    vpn.dispose();
  });

  test('a saved level is restored and pushed to the engine', () async {
    SharedPreferences.setMockInitialValues({'youtube_restriction': 1});
    final vpn = VpnProvider(enableSimulation: false);
    await vpn.ready;
    expect(vpn.youtubeRestriction, youtubeRestrictionModerate);
    expect(engineLevel, [youtubeRestrictionModerate]);
    vpn.dispose();
  });

  test('the level travels in a backup, and a bad value is ignored', () async {
    SharedPreferences.setMockInitialValues({'youtube_restriction': 2});
    final json = await ConfigSyncService.exportConfigToJson();
    expect(jsonDecode(json)['youtube_restriction'], 2);

    SharedPreferences.setMockInitialValues({});
    expect(await ConfigSyncService.importConfigFromJson(json), isTrue);
    var prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('youtube_restriction'), 2);

    final bad = jsonDecode(json) as Map<String, dynamic>
      ..['youtube_restriction'] = 5;
    SharedPreferences.setMockInitialValues({});
    expect(
      await ConfigSyncService.importConfigFromJson(jsonEncode(bad)),
      isTrue,
    );
    prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('youtube_restriction'), isNull);
  });

  test('every language names the setting and the log reason', () {
    for (final lang in AppStrings.languages) {
      AppStrings.lang = lang;
      for (final key in [
        'settings_youtube_title',
        'settings_youtube_desc',
        'settings_youtube_off',
        'settings_youtube_moderate',
        'settings_youtube_strict',
        'reason_safesearch',
      ]) {
        expect(
          AppStrings.rawFor(lang, key),
          isNotNull,
          reason: '$lang is missing $key',
        );
      }
      expect(
        describeReason(blocked: false, reason: 'safesearch'),
        AppStrings.get('reason_safesearch'),
        reason: lang,
      );
    }
  });

  testWidgets('the settings choice sets the level', (tester) async {
    final vpn = VpnProvider(enableSimulation: false);
    await tester.runAsync(() => vpn.ready);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: vpn),
          ChangeNotifierProvider.value(value: ThemeProvider()),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final strict = find.byKey(const Key('youtube_restriction_2'));
    await tester.scrollUntilVisible(
      strict,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('YouTube Restricted Mode'), findsOneWidget);
    final off = find.byKey(const Key('youtube_restriction_0'));
    expect(tester.widget<ChoiceChip>(off).selected, isTrue);

    await tester.tap(strict);
    await tester.pumpAndSettle();
    expect(vpn.youtubeRestriction, youtubeRestrictionStrict);
    expect(engineLevel.last, youtubeRestrictionStrict);
    expect(tester.widget<ChoiceChip>(strict).selected, isTrue);

    // No PIN is set, so lowering it needs none.
    await tester.tap(off);
    await tester.pumpAndSettle();
    expect(vpn.youtubeRestriction, youtubeRestrictionOff);
    expect(engineLevel.last, youtubeRestrictionOff);
    vpn.dispose();
  });
}
