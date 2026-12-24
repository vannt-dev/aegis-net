import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'src/providers/app_lock_provider.dart';
import 'src/providers/vpn_provider.dart';
import 'src/providers/theme_provider.dart';
import 'src/screens/app_lock_screen.dart';
import 'src/screens/main_navigation_screen.dart';
import 'src/services/bundled_licences.dart';
import 'src/services/headless_restore.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  registerBundledLicences();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => VpnProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AppLockProvider()),
      ],
      child: const AegisApp(),
    ),
  );
}

/// Started by the tunnel service, in an engine with no screen, when the tunnel
/// comes up without the app (see [restoreEngineWithoutUi]).
@pragma('vm:entry-point')
Future<void> restoreWithoutUi() async {
  WidgetsFlutterBinding.ensureInitialized();
  await restoreEngineWithoutUi(done: _headlessDone);
}

/// Started by the tunnel service the same way when a time-based rule starts or
/// ends while the app is closed (see [applyTimeRulesWithoutUi]).
@pragma('vm:entry-point')
Future<void> followClockWithoutUi() async {
  WidgetsFlutterBinding.ensureInitialized();
  await applyTimeRulesWithoutUi(done: _headlessDone);
}

Future<void> _headlessDone() async {
  const channel = MethodChannel('com.aegisnet/headless');
  try {
    await channel.invokeMethod<void>('done');
  } catch (_) {
    // The service shuts the engine down on its own after a while.
  }
}

class AegisApp extends StatelessWidget {
  const AegisApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();

    return MaterialApp(
      title: 'AegisNet',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0D1117),
        primaryColor: theme.primaryAccent,
        textTheme: _outfitTextTheme(ThemeData.dark().textTheme),
        useMaterial3: true,
      ),
      home: const MainNavigationScreen(),
      // Above the navigator, so the lock also covers dialogs and pushed pages.
      builder: (context, child) => AppLockGate(child: child!),
    );
  }
}

// google_fonts 9 builds its text themes on the material_ui package, whose
// TextTheme is not the type package:flutter/material.dart uses, so each
// style gets the font here.
TextTheme _outfitTextTheme(TextTheme base) {
  return base.copyWith(
    displayLarge: GoogleFonts.outfit(textStyle: base.displayLarge),
    displayMedium: GoogleFonts.outfit(textStyle: base.displayMedium),
    displaySmall: GoogleFonts.outfit(textStyle: base.displaySmall),
    headlineLarge: GoogleFonts.outfit(textStyle: base.headlineLarge),
    headlineMedium: GoogleFonts.outfit(textStyle: base.headlineMedium),
    headlineSmall: GoogleFonts.outfit(textStyle: base.headlineSmall),
    titleLarge: GoogleFonts.outfit(textStyle: base.titleLarge),
    titleMedium: GoogleFonts.outfit(textStyle: base.titleMedium),
    titleSmall: GoogleFonts.outfit(textStyle: base.titleSmall),
    bodyLarge: GoogleFonts.outfit(textStyle: base.bodyLarge),
    bodyMedium: GoogleFonts.outfit(textStyle: base.bodyMedium),
    bodySmall: GoogleFonts.outfit(textStyle: base.bodySmall),
    labelLarge: GoogleFonts.outfit(textStyle: base.labelLarge),
    labelMedium: GoogleFonts.outfit(textStyle: base.labelMedium),
    labelSmall: GoogleFonts.outfit(textStyle: base.labelSmall),
  );
}
