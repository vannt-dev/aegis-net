import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aegis_net/src/i18n/app_strings.dart';
import 'package:aegis_net/src/providers/app_lock_provider.dart';
import 'package:aegis_net/src/screens/automation_card.dart';
import 'package:aegis_net/src/services/config_sync_service.dart';
import 'package:aegis_net/src/services/pin_hasher.dart';

DateTime clock = DateTime(2026, 12, 8, 9);

AppLockProvider newLock() => AppLockProvider(
      clock: () => clock,
      iterations: 10,
      hash: (pin, salt, iterations) async =>
          PinHasher.pbkdf2(utf8.encode(pin), salt, iterations),
    );

/// Control by automation apps (Tasker, MacroDroid, Automate). The Android
/// side reads the switch from the shared settings on every command.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String? clipboard;

  setUp(() {
    AppStrings.lang = 'en';
    SharedPreferences.setMockInitialValues({});
    clipboard = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Future<AppLockProvider> pumpCard(WidgetTester tester,
      {AppLockProvider? lock}) async {
    final l = lock ?? newLock();
    await l.ready;
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: l,
        child: const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: AutomationCard())),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return l;
  }

  bool switchValue(WidgetTester tester) =>
      tester.widget<Switch>(find.byKey(const Key('automation_switch'))).value;

  testWidgets('is off by default', (tester) async {
    final lock = await pumpCard(tester);
    expect(switchValue(tester), isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(automationAllowedPref), isNull);
    lock.dispose();
  });

  testWidgets('turning it on and off is saved for the Android side',
      (tester) async {
    final lock = await pumpCard(tester);
    await tester.tap(find.byKey(const Key('automation_switch')));
    await tester.pumpAndSettle();
    expect(switchValue(tester), isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(automationAllowedPref), isTrue);

    await tester.tap(find.byKey(const Key('automation_switch')));
    await tester.pumpAndSettle();
    expect(switchValue(tester), isFalse);
    expect(prefs.getBool(automationAllowedPref), isFalse);
    lock.dispose();
  });

  testWidgets('shows a saved choice', (tester) async {
    SharedPreferences.setMockInitialValues({automationAllowedPref: true});
    final lock = await pumpCard(tester);
    expect(switchValue(tester), isTrue);
    lock.dispose();
  });

  testWidgets('with the app lock on, turning it on needs the PIN',
      (tester) async {
    final lock = newLock();
    await lock.ready;
    await lock.setPin('2468');
    clock = clock.add(const Duration(minutes: 2));
    await pumpCard(tester, lock: lock);

    await tester.tap(find.byKey(const Key('automation_switch')));
    await tester.pumpAndSettle();
    // The PIN dialog is up; cancel it.
    expect(find.byKey(const ValueKey('pin_key_ok')), findsWidgets);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(switchValue(tester), isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(automationAllowedPref), isNot(true));
    lock.dispose();
  });

  testWidgets('copies the intent reference', (tester) async {
    final lock = await pumpCard(tester);
    await tester.tap(find.byKey(const Key('automation_reference')));
    await tester.pumpAndSettle();
    expect(find.text(automationIntentReference), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('automation_copy')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('automation_copy')));
    await tester.pumpAndSettle();

    expect(clipboard, automationIntentReference);
    expect(find.text(AppStrings.get('automation_copied')), findsOneWidget);
    lock.dispose();
  });

  test('the reference names what an automation app needs', () {
    for (final text in [
      'com.aegisnet.app',
      'com.aegisnet.app.AutomationReceiver',
      'com.aegisnet.app.permission.CONTROL_PROTECTION',
      'com.aegisnet.app.automation.PROTECTION_ON',
      'com.aegisnet.app.automation.PROTECTION_OFF',
      'com.aegisnet.app.automation.PAUSE',
      'com.aegisnet.app.automation.GET_STATUS',
      'com.aegisnet.app.automation.STATUS',
      'minutes',
      'reply_package',
      'automation_disabled',
      'vpn_consent_missing',
      'app_locked',
    ]) {
      expect(automationIntentReference, contains(text), reason: text);
    }
  });

  test('a restored backup never turns it on', () async {
    final imported = await ConfigSyncService.importConfigFromJson(
        jsonEncode({'version': 1, automationAllowedPref: true}));
    expect(imported, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(automationAllowedPref), isNull);
    final exported = await ConfigSyncService.exportConfigToJson();
    expect(exported, isNot(contains(automationAllowedPref)));
  });

  test('every language has the strings', () {
    for (final lang in AppStrings.languages) {
      for (final key in [
        'automation_title',
        'automation_desc',
        'automation_reference',
        'automation_copy',
        'automation_copied',
      ]) {
        expect(AppStrings.rawFor(lang, key), isNotNull, reason: '$lang/$key');
      }
    }
  });
}
