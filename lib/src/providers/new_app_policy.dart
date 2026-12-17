import 'package:shared_preferences/shared_preferences.dart';

import '../i18n/app_strings.dart';

/// What happens to an app installed while protection is on (Android). The
/// tunnel service sees the install and applies the choice; see NewAppPolicy.kt.
///
/// Filter it like every other app (the default, and what always happened).
const String newAppFilter = 'filter';

/// Leave it out of the VPN, like an app on the split-tunnel list.
const String newAppExclude = 'exclude';

/// Refuse its lookups, like "Block an app" (Android 10 and later).
const String newAppBlock = 'block';

const List<String> newAppPolicies = [newAppFilter, newAppExclude, newAppBlock];

/// The default choice, read by the Android side as "flutter.new_app_policy".
const String prefNewAppPolicy = 'new_app_policy';

/// Notify about every new app, not only those left out or blocked.
const String prefNewAppNotify = 'new_app_notify';

/// The apps that already have a choice, for the Android side, which cannot
/// read Dart's string lists: "package=exclude,package=block".
const String prefAppChoices = 'app_choices';

/// The new-app notification's text in the app language, one pref per key.
const String newAppNoticePrefix = 'new_app_text_';

/// Keys of that text: AppStrings has each as `new_app_notice_<key>`.
const List<String> newAppNoticeKeys = [
  'title',
  'filter',
  'exclude',
  'block',
  'action_filter',
  'action_exclude',
  'action_block',
  'channel',
];

/// The stored policy, or [newAppFilter] for a value this version does not
/// know.
String parseNewAppPolicy(String? stored) =>
    newAppPolicies.contains(stored) ? stored! : newAppFilter;

int _strength(String choice) => switch (choice) {
      newAppBlock => 2,
      newAppFilter => 1,
      _ => 0,
    };

/// True when going [from] one choice [to] another weakens protection, which
/// takes the PIN when the app lock is on.
bool newAppPolicyLoosens(String from, String to) =>
    _strength(to) < _strength(from);

String encodeAppChoices(Map<String, String> choices) =>
    choices.entries.map((e) => '${e.key}=${e.value}').join(',');

/// The stored choices; anything malformed is skipped.
Map<String, String> decodeAppChoices(String? stored) {
  final choices = <String, String>{};
  for (final part in (stored ?? '').split(',')) {
    final at = part.indexOf('=');
    if (at <= 0) continue;
    final choice = part.substring(at + 1);
    if (choice == newAppExclude || choice == newAppBlock) {
      choices[part.substring(0, at)] = choice;
    }
  }
  return choices;
}

/// Save the notification's text in the current app language. The Android
/// side posts it with the app closed, so it cannot ask for it then.
Future<void> saveNewAppNoticeTexts() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    for (final key in newAppNoticeKeys) {
      await prefs.setString(
          '$newAppNoticePrefix$key', AppStrings.get('new_app_notice_$key'));
    }
  } catch (_) {}
}
