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

/// What an automation app (Tasker, MacroDroid, Automate) needs to send. Kept
/// in English: these are names to type into another app, not prose.
const String automationIntentReference = '''
Send as: Broadcast (Tasker: Send Intent, Target "Broadcast Receiver")
Package: com.aegisnet.app
Class: com.aegisnet.app.AutomationReceiver
Your app must hold the permission:
  com.aegisnet.app.permission.CONTROL_PROTECTION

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
  error = automation_disabled, unknown_action, missing_minutes,
    invalid_minutes, minutes_out_of_range, vpn_consent_missing,
    not_running, app_locked, start_refused
  running, protected, paused, network_left_out (true/false)
  paused_until (time in ms, 0 when not paused), last_error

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
  bool _allowed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _allowed = prefs.getBool(automationAllowedPref) ?? false);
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
