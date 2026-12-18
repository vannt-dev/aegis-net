import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aegis_net/src/bridge/aegis_bridge.dart';
import 'package:aegis_net/src/i18n/app_strings.dart';
import 'package:aegis_net/src/providers/new_app_policy.dart';
import 'package:aegis_net/src/providers/vpn_provider.dart';
import 'package:aegis_net/src/screens/new_app_policy_card.dart';
import 'package:aegis_net/src/services/config_sync_service.dart';

const _channel = MethodChannel('com.aegisnet/vpn');

/// What to do with an app installed while protection is on: filter it as
/// before (the default), leave it out of the VPN, or block its lookups.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Choices the Android side holds for Dart, handed out once.
  late Map<String, String> waiting;
  late List<List<int>> pushedUids;
  late Map<String, int> installed;

  setUp(() {
    AppStrings.lang = 'en';
    SharedPreferences.setMockInitialValues({});
    waiting = {};
    pushedUids = [];
    installed = {'com.example.game': 10500, 'com.example.bank': 10600};
    AegisBridge.debugTakeNewAppChoicesOverride = () async {
      final taken = Map<String, String>.of(waiting);
      waiting.clear();
      return taken;
    };
    AegisBridge.debugSetBlockedUidsOverride = pushedUids.add;
    AegisBridge.debugResolvePackageUidsOverride = (packages) async => {
          for (final name in packages)
            if (installed.containsKey(name)) name: installed[name]!,
        };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
      if (call.method == 'getVpnDiagnostics') {
        return <String, dynamic>{'sdkInt': 34};
      }
      return null;
    });
  });

  tearDown(() {
    AegisBridge.debugTakeNewAppChoicesOverride = null;
    AegisBridge.debugSetBlockedUidsOverride = null;
    AegisBridge.debugResolvePackageUidsOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  Future<VpnProvider> ready({int sdk = 34}) async {
    final vpn = VpnProvider(enableSimulation: false);
    addTearDown(vpn.dispose);
    await vpn.ready;
    vpn.debugSetAndroidSdk(sdk);
    return vpn;
  }

  group('the setting', () {
    test('filters new apps and stays quiet by default', () async {
      final vpn = await ready();
      expect(vpn.newAppPolicy, newAppFilter);
      expect(vpn.newAppNotify, isFalse);
    });

    test('is saved where the Android side reads it', () async {
      final vpn = await ready();
      await vpn.setNewAppPolicy(newAppExclude);
      await vpn.setNewAppNotify(true);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(prefNewAppPolicy), newAppExclude);
      expect(prefs.getBool(prefNewAppNotify), isTrue);

      final again = await ready();
      expect(again.newAppPolicy, newAppExclude);
      expect(again.newAppNotify, isTrue);
    });

    test('an unknown stored value means filter', () async {
      SharedPreferences.setMockInitialValues({prefNewAppPolicy: 'firewall'});
      final vpn = await ready();
      expect(vpn.newAppPolicy, newAppFilter);
    });

    test('blocking is offered while the Android version is unknown', () async {
      final vpn = await ready(sdk: 0);
      expect(vpn.newAppBlockOffered, isTrue);
      await vpn.setNewAppPolicy(newAppBlock);
      expect(vpn.newAppPolicy, newAppBlock);
      // Found out later to be Android 9: the choice stays visible.
      vpn.debugSetAndroidSdk(28);
      expect(vpn.newAppBlockOffered, isTrue);
    });

    test('blocking needs Android 10, like blocking one app', () async {
      final vpn = await ready(sdk: 28);
      await vpn.setNewAppPolicy(newAppBlock);
      expect(vpn.newAppPolicy, newAppFilter);

      final newer = await ready();
      await newer.setNewAppPolicy(newAppBlock);
      expect(newer.newAppPolicy, newAppBlock);
    });

    test('leaving out or unblocking loosens; blocking tightens', () {
      expect(newAppPolicyLoosens(newAppFilter, newAppExclude), isTrue);
      expect(newAppPolicyLoosens(newAppBlock, newAppFilter), isTrue);
      expect(newAppPolicyLoosens(newAppBlock, newAppExclude), isTrue);
      expect(newAppPolicyLoosens(newAppFilter, newAppBlock), isFalse);
      expect(newAppPolicyLoosens(newAppExclude, newAppFilter), isFalse);
      expect(newAppPolicyLoosens(newAppFilter, newAppFilter), isFalse);
    });

    test('travels in a backup, and a bad value is ignored', () async {
      SharedPreferences.setMockInitialValues(
          {prefNewAppPolicy: newAppBlock, prefNewAppNotify: true});
      final json = await ConfigSyncService.exportConfigToJson();
      expect(jsonDecode(json)[prefNewAppPolicy], newAppBlock);
      expect(jsonDecode(json)[prefNewAppNotify], isTrue);

      SharedPreferences.setMockInitialValues({});
      expect(await ConfigSyncService.importConfigFromJson(json), isTrue);
      var prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(prefNewAppPolicy), newAppBlock);
      expect(prefs.getBool(prefNewAppNotify), isTrue);

      final bad = jsonDecode(json) as Map<String, dynamic>
        ..[prefNewAppPolicy] = 'firewall'
        ..[prefNewAppNotify] = 'yes';
      SharedPreferences.setMockInitialValues({});
      expect(await ConfigSyncService.importConfigFromJson(jsonEncode(bad)),
          isTrue);
      prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(prefNewAppPolicy), isNull);
      expect(prefs.getBool(prefNewAppNotify), isNull);
    });
  });

  group('choices made on the Android side', () {
    test('are taken into the lists at start-up', () async {
      waiting = {
        'com.example.game': newAppBlock,
        'com.example.bank': newAppExclude,
      };
      final vpn = await ready();

      expect(vpn.blockedApps, ['com.example.game']);
      expect(vpn.bypassApps, ['com.example.bank']);
      expect(vpn.isUidBlocked(10500), isTrue);
      expect(pushedUids.last, [10500]);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('blocked_apps'), ['com.example.game']);
      expect(prefs.getStringList('bypass_apps'), ['com.example.bank']);
    });

    test('made later are taken when Android says so', () async {
      final vpn = await ready();
      waiting = {'com.example.game': newAppBlock};

      await vpn.takeNewAppChoices();

      expect(vpn.blockedApps, ['com.example.game']);
      expect(vpn.isUidBlocked(10500), isTrue);
    });

    test('one choice replaces the one before', () async {
      SharedPreferences.setMockInitialValues({
        'blocked_apps': ['com.example.game'],
        'bypass_apps': ['com.example.bank'],
      });
      final vpn = await ready();
      expect(vpn.isUidBlocked(10500), isTrue);

      waiting = {
        'com.example.game': newAppExclude,
        'com.example.bank': newAppFilter,
      };
      await vpn.takeNewAppChoices();

      expect(vpn.blockedApps, isEmpty);
      expect(vpn.isUidBlocked(10500), isFalse);
      expect(vpn.bypassApps, ['com.example.game']);
      expect(pushedUids.last, isEmpty);
    });

    test('a blocked app installed again stays blocked under its new UID',
        () async {
      SharedPreferences.setMockInitialValues({
        'blocked_apps': ['com.example.game'],
      });
      final vpn = await ready();
      expect(vpn.isUidBlocked(10500), isTrue);

      // Removed and installed again: Android hands it a new UID, and the
      // Android side, which keeps the choice, says so with nothing waiting.
      installed['com.example.game'] = 10501;
      await vpn.takeNewAppChoices();

      expect(vpn.blockedApps, ['com.example.game']);
      expect(vpn.isUidBlocked(10501), isTrue);
      expect(vpn.isUidBlocked(10500), isFalse);
      expect(pushedUids.last, [10501]);
    });

    test(
        'a blocked app installed again while protection was off is '
        'blocked when the screen turns protection on', () async {
      SharedPreferences.setMockInitialValues({
        'blocked_apps': ['com.example.game'],
      });
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, (call) async {
        if (call.method == 'getVpnDiagnostics') {
          return <String, dynamic>{'sdkInt': 34};
        }
        if (call.method == 'startVpn') return true;
        return null;
      });
      final vpn = await ready();
      expect(vpn.isUidBlocked(10500), isTrue);

      // Off, nothing watches installs: the new UID is not heard of.
      installed['com.example.game'] = 10501;
      await vpn.toggleVpn();

      expect(vpn.isVpnActive, isTrue);
      expect(vpn.isUidBlocked(10501), isTrue);
      expect(pushedUids.last, [10501]);
    });

    test(
        'a blocked app installed again while protection was off is '
        'blocked when the tile turns protection on', () async {
      SharedPreferences.setMockInitialValues({
        'blocked_apps': ['com.example.game'],
      });
      final vpn = await ready();
      installed['com.example.game'] = 10501;

      await vpn.onTunnelState({'tunnelUp': true});

      expect(vpn.isUidBlocked(10501), isTrue);
      expect(pushedUids.last, [10501]);
    });

    test('an unknown choice changes nothing', () async {
      final vpn = await ready();
      waiting = {'com.example.game': 'firewall'};
      await vpn.takeNewAppChoices();
      expect(vpn.blockedApps, isEmpty);
      expect(vpn.bypassApps, isEmpty);
    });
  });

  group('what the Android side is told', () {
    test('which apps already have a choice', () async {
      SharedPreferences.setMockInitialValues({
        'blocked_apps': ['com.example.game'],
        'bypass_apps': ['com.example.bank'],
      });
      final vpn = await ready();
      final prefs = await SharedPreferences.getInstance();
      expect(decodeAppChoices(prefs.getString(prefAppChoices)), {
        'com.example.game': newAppBlock,
        'com.example.bank': newAppExclude,
      });

      vpn.removeBypassApp('com.example.bank');
      vpn.addBypassApp('com.example.chat');
      await pumpEventQueue();
      expect(decodeAppChoices(prefs.getString(prefAppChoices)), {
        'com.example.game': newAppBlock,
        'com.example.chat': newAppExclude,
      });
    });

    test('the notification text, in the app language', () async {
      AppStrings.lang = 'vi';
      await saveNewAppNoticeTexts();
      final prefs = await SharedPreferences.getInstance();
      for (final key in newAppNoticeKeys) {
        expect(prefs.getString('$newAppNoticePrefix$key'),
            AppStrings.rawFor('vi', 'new_app_notice_$key'),
            reason: key);
      }
    });

    test('the choices round-trip through their stored form', () {
      final choices = {
        'com.example.game': newAppBlock,
        'com.example.bank': newAppExclude,
      };
      expect(decodeAppChoices(encodeAppChoices(choices)), choices);
      expect(decodeAppChoices(null), isEmpty);
      expect(decodeAppChoices('junk,=block,a.b=nope'), isEmpty);
    });
  });

  test('every language has the setting and the notification', () {
    final keys = [
      'settings_new_apps_title',
      'settings_new_apps_desc',
      'settings_new_apps_filter',
      'settings_new_apps_exclude',
      'settings_new_apps_block',
      'settings_new_apps_notify',
      'settings_new_apps_notify_desc',
      for (final key in newAppNoticeKeys) 'new_app_notice_$key',
    ];
    for (final lang in AppStrings.languages) {
      for (final key in keys) {
        expect(AppStrings.rawFor(lang, key), isNotNull,
            reason: '$lang is missing $key');
      }
    }
  });

  group('the settings card', () {
    Future<VpnProvider> pump(WidgetTester tester, {int sdk = 34}) async {
      final vpn = VpnProvider(enableSimulation: false);
      await tester.runAsync(() => vpn.ready);
      vpn.debugSetAndroidSdk(sdk);
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: vpn,
        child: const MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(child: NewAppPolicyCard()))),
      ));
      await tester.pumpAndSettle();
      return vpn;
    }

    testWidgets('sets the policy and the notification switch', (tester) async {
      final vpn = await pump(tester);
      try {
        expect(find.text('New apps'), findsOneWidget);
        final filter = find.byKey(const Key('new_app_policy_filter'));
        expect(tester.widget<ChoiceChip>(filter).selected, isTrue);

        await tester.tap(find.byKey(const Key('new_app_policy_block')));
        await tester.pumpAndSettle();
        expect(vpn.newAppPolicy, newAppBlock);

        // No PIN is set, so loosening it needs none.
        await tester.tap(find.byKey(const Key('new_app_policy_exclude')));
        await tester.pumpAndSettle();
        expect(vpn.newAppPolicy, newAppExclude);

        await tester.tap(find.byKey(const Key('new_app_notify')));
        await tester.pumpAndSettle();
        expect(vpn.newAppNotify, isTrue);
      } finally {
        vpn.dispose();
      }
    });

    testWidgets('offers no blocking before Android 10', (tester) async {
      final vpn = await pump(tester, sdk: 28);
      try {
        expect(find.byKey(const Key('new_app_policy_block')), findsNothing);
        expect(find.byKey(const Key('new_app_policy_exclude')), findsOneWidget);
      } finally {
        vpn.dispose();
      }
    });
  });
}
