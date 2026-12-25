import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aegis_net/src/bridge/aegis_bridge.dart';
import 'package:aegis_net/src/i18n/app_strings.dart';
import 'package:aegis_net/src/providers/theme_provider.dart';
import 'package:aegis_net/src/providers/vpn_provider.dart';
import 'package:aegis_net/src/screens/settings_screen.dart';
import 'package:aegis_net/src/services/bundled_licences.dart';

const _channel = MethodChannel('com.aegisnet/vpn');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AppStrings.lang = 'en';
    SharedPreferences.setMockInitialValues({});
    AegisBridge.debugResetEngine();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  test('the licence page carries the licences of the engine libraries',
      () async {
    registerBundledLicences();
    // Asking twice must not list them twice.
    registerBundledLicences();

    final entries = await LicenseRegistry.licenses.toList();
    String textOf(String library) => entries
        .singleWhere((entry) => entry.packages.contains(library))
        .paragraphs
        .map((p) => p.text)
        .join('\n');

    expect(textOf('Rust standard library'),
        contains('Permission is hereby granted, free of charge'));
    expect(textOf('webpki-roots'),
        contains('Community Data License Agreement - Permissive'));
    expect(textOf('v2fly/domain-list-community'),
        contains('Copyright (c) 2018-2019 V2Ray'));
    // The last block ends where the file does.
    expect(textOf('zeroize'), contains('WARRANTIES OF MERCHANTABILITY'));
  });

  testWidgets('the settings link opens the licence page', (tester) async {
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

    final link = find.byKey(const Key('open_source_licences'));
    await tester.scrollUntilVisible(
      link,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    for (final lang in AppStrings.languages) {
      AppStrings.lang = lang;
      expect(AppStrings.get('settings_licences'), isNot('settings_licences'));
    }
    AppStrings.lang = 'en';
    expect(find.text('Open source licences'), findsOneWidget);

    await tester.tap(link);
    // Reading the licences is real work, which a pump alone does not wait for.
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byType(LicensePage).evaluate().isNotEmpty &&
          find.byType(CircularProgressIndicator).evaluate().isEmpty) {
        break;
      }
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
    }
    await tester.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
    expect(find.text('adler2'), findsOneWidget);
    vpn.dispose();
  });
}
