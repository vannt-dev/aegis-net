import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../i18n/app_strings.dart';
import '../providers/daily_history.dart';
import '../providers/vpn_provider.dart';
import 'app_lock_screen.dart';

/// Settings card: how long the history is kept, whether domain names are kept
/// at all, and a button that deletes what there is.
class HistoryRetentionCard extends StatelessWidget {
  const HistoryRetentionCard({super.key});

  @override
  Widget build(BuildContext context) {
    final vpn = context.watch<VpnProvider>();
    return Container(
      key: const Key('history_retention_card'),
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
              const Icon(Icons.history_rounded,
                  color: Colors.cyanAccent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.get('settings_history_title'),
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.get('settings_history_desc'),
            style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final days in historyRetentionChoices)
                ChoiceChip(
                  key: Key('history_retention_$days'),
                  label: Text(AppStrings.get('settings_history_$days')),
                  selected: vpn.historyRetention == days,
                  selectedColor: Colors.cyanAccent.withValues(alpha: 0.25),
                  onSelected: (_) => _choose(context, vpn, days),
                ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('history_clear'),
            icon: const Icon(Icons.delete_outline_rounded, size: 16),
            label: Text(AppStrings.get('settings_history_clear')),
            style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
            onPressed: () => _clear(context, vpn),
          ),
        ],
      ),
    );
  }

  Future<void> _choose(BuildContext context, VpnProvider vpn, int days) async {
    if (days == vpn.historyRetention) return;
    if (!await confirmHistoryRetention(context, vpn, days)) return;
    final done = await vpn.setHistoryRetention(days);
    if (!done && context.mounted) _say(context, 'settings_history_failed');
  }

  Future<void> _clear(BuildContext context, VpnProvider vpn) async {
    if (!await _mayDelete(context, 'settings_history_clear')) return;
    final done = await vpn.clearHistory();
    if (!context.mounted) return;
    _say(
        context, done ? 'settings_history_cleared' : 'settings_history_failed');
  }

  void _say(BuildContext context, String key) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(AppStrings.get(key))));
  }
}

/// Whether the history may be kept for [days] days from now on. Asks when
/// that deletes something: names with Off, and otherwise older days. Off keeps
/// the counts of all thirty days.
Future<bool> confirmHistoryRetention(
    BuildContext context, VpnProvider vpn, int days) async {
  int kept(int choice) =>
      choice == historyNamesOff ? historyRetentionDefault : choice;
  final now = vpn.historyRetention;
  if (!vpn.historyRetentionOffered || days == now) return true;
  if (days == historyNamesOff) {
    return _mayDelete(context, 'settings_history_off');
  }
  if (kept(days) < kept(now)) {
    return _mayDelete(context, 'settings_history_shorter');
  }
  return true;
}

/// What a child looked up is for the parent to delete, so the PIN comes
/// first when there is one.
Future<bool> _mayDelete(BuildContext context, String text) async {
  if (!await requirePin(context) || !context.mounted) return false;
  final yes = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF161B22),
      title: Text(AppStrings.get('${text}_title'),
          style: const TextStyle(color: Colors.white, fontSize: 16)),
      content: Text(AppStrings.get('${text}_body'),
          style: TextStyle(color: Colors.grey.shade300, fontSize: 13)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(AppStrings.get('common_cancel'),
              style: const TextStyle(color: Colors.grey)),
        ),
        TextButton(
          key: const Key('history_delete_confirm'),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(AppStrings.get('settings_history_delete'),
              style: const TextStyle(color: Colors.redAccent)),
        ),
      ],
    ),
  );
  return yes ?? false;
}
