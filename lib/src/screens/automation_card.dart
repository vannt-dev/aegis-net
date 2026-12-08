import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../i18n/app_strings.dart';
import 'app_lock_screen.dart';

/// The switch "Allow automation apps". The Android side reads it from the
/// shared settings ("flutter.automation_allowed") on every command, so it is
/// stored here and nowhere else. It is left out of backups on purpose: a
/// restored file must never let other apps control protection.
const String automationAllowedPref = 'automation_allowed';

/// The apps allowed to send commands: package names separated by commas
/// ("flutter.automation_allowed_apps" on the Android side). Empty by default,
/// and left out of backups for the same reason as the switch.
const String automationAllowedAppsPref = 'automation_allowed_apps';

final RegExp _packageName =
    RegExp(r'^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z][A-Za-z0-9_]*)+$');

/// True for something shaped like an Android package name.
bool isPackageName(String value) => _packageName.hasMatch(value);

/// The saved list, in order, without blanks or repeats.
List<String> parseAllowedApps(String? saved) {
  final apps = <String>[];
  for (final part in (saved ?? '').split(',')) {
    final name = part.trim();
    if (name.isNotEmpty && !apps.contains(name)) apps.add(name);
  }
  return apps;
}

/// What an automation app (Tasker, MacroDroid, Automate) needs to send. Kept
/// in English: these are names to type into another app, not prose.
const String automationIntentReference = '''
Send as: Broadcast (Tasker: Send Intent, Target "Broadcast Receiver")
Package: com.aegisnet.app
Class: com.aegisnet.app.AutomationReceiver
Your app must be on the allowed apps list above.

Who sent a command: Android 14 and later tell AegisNet when the sending app
shares its identity. Otherwise add the extra
  sender = your app's package name
which AegisNet cannot check, so such a command may only turn protection on.

Actions:
  com.aegisnet.app.automation.PROTECTION_ON
  com.aegisnet.app.automation.PROTECTION_OFF
  com.aegisnet.app.automation.PAUSE
    extra minutes = 1 to 60 (number)
  com.aegisnet.app.automation.GET_STATUS

Optional extra reply_package = your app's package name.
The reply is the broadcast com.aegisnet.app.automation.STATUS sent to that
package (an ordered broadcast also gets the same values as its result), with:
  result = ok or error
  error = automation_disabled, sender_unknown, sender_not_allowed,
    unknown_action, missing_minutes, invalid_minutes,
    minutes_out_of_range, vpn_consent_missing, not_running,
    app_locked, start_refused
  running, protected, paused, network_left_out (true/false)
  paused_until (time in ms, 0 when not paused), last_error
  (the state only for an app Android identified)

Turning protection on needs the VPN permission granted once in the app.
With the app lock on, only "on" and the status are accepted.''';

/// Settings card: let automation apps turn protection on, off or pause it,
/// and read its status (Android).
class AutomationCard extends StatefulWidget {
  const AutomationCard({super.key});

  @override
  State<AutomationCard> createState() => _AutomationCardState();
}

class _AutomationCardState extends State<AutomationCard> {
  static const MethodChannel _channel = MethodChannel('com.aegisnet/vpn');

  bool _allowed = false;
  List<String> _apps = const [];
  final TextEditingController _appController = TextEditingController();

  @override
  void dispose() {
    _appController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _allowed = prefs.getBool(automationAllowedPref) ?? false;
      _apps = parseAllowedApps(prefs.getString(automationAllowedAppsPref));
    });
  }

  Future<void> _saveApps(List<String> apps) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(automationAllowedAppsPref, apps.join(','));
    if (!mounted) return;
    setState(() => _apps = apps);
  }

  /// A new app may turn protection off, so it takes the PIN when the app
  /// lock is on.
  Future<void> _addApp(String raw) async {
    final name = raw.trim();
    if (!isPackageName(name)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppStrings.get('automation_app_invalid')),
        backgroundColor: Colors.red.shade900,
      ));
      return;
    }
    if (_apps.contains(name)) {
      _appController.clear();
      return;
    }
    if (!await requirePin(context)) return;
    await _saveApps([..._apps, name]);
    _appController.clear();
  }

  Future<void> _removeApp(String name) =>
      _saveApps(_apps.where((a) => a != name).toList());

  /// Pick from the apps with a launcher icon.
  Future<void> _pickApp() async {
    List<Map<String, String>> apps = const [];
    try {
      final raw =
          await _channel.invokeMethod<List<dynamic>>('listLauncherApps');
      apps = (raw ?? const [])
          .map((e) => Map<String, String>.from(e as Map))
          .where((e) => !_apps.contains(e['package']))
          .toList();
    } on MissingPluginException {
      // Not on Android: only typing a name is offered.
    } on PlatformException {
      // As above.
    }
    if (!mounted) return;
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF161B22),
        title: Text(AppStrings.get('automation_app_pick'),
            style: const TextStyle(color: Colors.white, fontSize: 16)),
        content: SizedBox(
          width: double.maxFinite,
          height: 360,
          child: ListView(
            children: [
              for (final app in apps)
                ListTile(
                  dense: true,
                  title: Text(app['label'] ?? '',
                      style: const TextStyle(color: Colors.white)),
                  subtitle: Text(app['package'] ?? '',
                      style: TextStyle(color: Colors.grey.shade500)),
                  onTap: () => Navigator.of(ctx).pop(app['package']),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) await _addApp(picked);
  }

  /// Allowing it lets other apps turn protection off, so it takes the PIN
  /// when the app lock is on.
  Future<void> _set(bool value) async {
    if (value && !await requirePin(context)) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(automationAllowedPref, value);
    if (!mounted) return;
    setState(() => _allowed = value);
  }

  Future<void> _copy() async {
    await Clipboard.setData(
        const ClipboardData(text: automationIntentReference));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(AppStrings.get('automation_copied')),
      backgroundColor: Colors.cyan.shade900,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
              const Icon(Icons.smart_toy_rounded,
                  color: Colors.cyanAccent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.get('automation_title'),
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
              ),
              Switch(
                key: const Key('automation_switch'),
                value: _allowed,
                activeThumbColor: Colors.cyanAccent,
                onChanged: _set,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.get('automation_desc'),
            style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
          ),
          const SizedBox(height: 14),
          Text(
            AppStrings.get('automation_apps_title'),
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('automation_app_field'),
                  controller: _appController,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: AppStrings.get('automation_app_hint'),
                    hintStyle: TextStyle(color: Colors.grey.shade600),
                    isDense: true,
                    filled: true,
                    fillColor: Colors.black26,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Colors.white24),
                    ),
                  ),
                  onSubmitted: _addApp,
                ),
              ),
              IconButton(
                key: const Key('automation_app_add'),
                tooltip: AppStrings.get('common_add'),
                icon: const Icon(Icons.add_rounded, color: Colors.cyanAccent),
                onPressed: () => _addApp(_appController.text),
              ),
              IconButton(
                key: const Key('automation_app_pick'),
                tooltip: AppStrings.get('automation_app_pick'),
                icon: const Icon(Icons.apps_rounded, color: Colors.cyanAccent),
                onPressed: _pickApp,
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (_apps.isEmpty)
            Text(
              AppStrings.get('automation_apps_empty'),
              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
            ),
          for (final app in _apps)
            Row(
              children: [
                Expanded(
                  child: Text(app,
                      style:
                          const TextStyle(color: Colors.white, fontSize: 13)),
                ),
                IconButton(
                  key: Key('automation_app_remove_$app'),
                  icon: const Icon(Icons.close, color: Colors.grey, size: 18),
                  onPressed: () => _removeApp(app),
                ),
              ],
            ),
          // The tile paints on the nearest Material; the card's own colour
          // would hide it otherwise.
          Material(
            type: MaterialType.transparency,
            child: Theme(
              data:
                  Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                key: const Key('automation_reference'),
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                iconColor: Colors.cyanAccent,
                collapsedIconColor: Colors.grey,
                title: Text(
                  AppStrings.get('automation_reference'),
                  style:
                      const TextStyle(fontSize: 13, color: Colors.cyanAccent),
                ),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const SelectableText(
                      automationIntentReference,
                      style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          color: Colors.white70),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      key: const Key('automation_copy'),
                      onPressed: _copy,
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: Text(AppStrings.get('automation_copy')),
                      style: TextButton.styleFrom(
                          foregroundColor: Colors.cyanAccent),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
