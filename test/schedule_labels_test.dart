import 'package:aegis_net/src/i18n/app_strings.dart';
import 'package:aegis_net/src/providers/theme_provider.dart';
import 'package:aegis_net/src/providers/vpn_provider.dart';
import 'package:aegis_net/src/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The two time buttons of the parental schedule used to be in English
/// whatever the language of the app.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('com.aegisnet/vpn'),
            (call) async {
      return call.method == 'getVpnDiagnostics'
          ? <String, dynamic>{'sdkInt': 34}
          : null;
    });
  });

  tearDown(() => AppStrings.lang = 'en');

  const labels = {
    'en': ('From: 10:00 PM', 'Until: 6:00 AM'),
    'vi': ('Từ: 10:00 PM', 'Đến: 6:00 AM'),
    'ko': ('시작: 10:00 PM', '종료: 6:00 AM'),
    'ja': ('開始: 10:00 PM', '終了: 6:00 AM'),
  };

  for (final MapEntry(key: lang, value: (from, until)) in labels.entries) {
    testWidgets('the schedule buttons are in the language of the app ($lang)',
        (tester) async {
      SharedPreferences.setMockInitialValues({'app_language': lang});
      // Tall enough to show every setting without scrolling.
      tester.view.physicalSize = const Size(800, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final vpn = VpnProvider(enableSimulation: false);
      await tester.runAsync(() => vpn.ready);
      final theme = ThemeProvider();
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: vpn),
          ChangeNotifierProvider.value(value: theme),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ));
      await tester.pumpAndSettle();
      await tester.runAsync(() => vpn.setSchedule(enabled: true));
      await tester.pumpAndSettle();
      expect(find.text(from), findsOneWidget);
      expect(find.text(until), findsOneWidget);
      vpn.dispose();
    });
  }
}
