import 'package:flutter/material.dart';

import '../i18n/app_strings.dart';
import '../services/rule_downloader_service.dart';

/// Says that quiet hours have nothing to block with, and offers to fix it.
///
/// They switch the Adult filter on, which works from a downloaded list that is
/// off until someone asks for it. Without this the schedule looks set while it
/// blocks nothing. Empty as soon as the list is in use.
class AdultListNotice extends StatefulWidget {
  const AdultListNotice({super.key});

  @override
  State<AdultListNotice> createState() => _AdultListNoticeState();
}

class _AdultListNoticeState extends State<AdultListNotice> {
  /// Null until the lists have been looked at, so nothing flashes by.
  CategoryListState? _state;
  bool _working = false;
  bool _failed = false;

  /// Counts the looks taken, so a slow one cannot undo a later one.
  int _looks = 0;

  @override
  void initState() {
    super.initState();
    RuleDownloaderService.listsChanged.addListener(_look);
    RuleDownloaderService.loadSources();
  }

  @override
  void dispose() {
    RuleDownloaderService.listsChanged.removeListener(_look);
    super.dispose();
  }

  Future<void> _look() async {
    final look = ++_looks;
    final state = await RuleDownloaderService.categoryListState(
        RuleDownloaderService.adultCategory);
    if (!mounted || look != _looks) return;
    setState(() {
      _state = state;
      if (state == CategoryListState.inUse) _failed = false;
    });
  }

  Future<void> _fix() async {
    setState(() {
      _working = true;
      _failed = false;
    });
    try {
      // No PIN: this only adds blocking.
      if (_state == CategoryListState.off) {
        await RuleDownloaderService.setSourceEnabled(
            RuleDownloaderService.adultListId, true);
      }
      await RuleDownloaderService.syncAllFilters();
    } catch (e) {
      debugPrint('[AegisRules] could not fetch the adult list: $e');
    }
    final state = await RuleDownloaderService.categoryListState(
        RuleDownloaderService.adultCategory);
    if (!mounted) return;
    _looks++;
    setState(() {
      _working = false;
      _state = state;
      _failed = state != CategoryListState.inUse;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = _state;
    if (state == null || state == CategoryListState.inUse) {
      return const SizedBox.shrink();
    }
    final off = state == CategoryListState.off;
    final name = RuleDownloaderService.allSources
        .firstWhere((s) => s.id == RuleDownloaderService.adultListId)
        .localizedName;
    return Container(
      key: const Key('adult_list_notice'),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amberAccent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.warning_amber_rounded,
                  color: Colors.amberAccent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.get(off ? 'quiet_list_off' : 'quiet_list_missing')
                      .replaceAll('%s', name),
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ],
          ),
          if (_failed && !_working) ...[
            const SizedBox(height: 8),
            Text(
              AppStrings.get('quiet_list_failed'),
              style: const TextStyle(color: Colors.redAccent, fontSize: 12),
            ),
          ],
          const SizedBox(height: 4),
          TextButton(
            key: const Key('adult_list_fix'),
            onPressed: _working ? null : _fix,
            style: TextButton.styleFrom(foregroundColor: Colors.amberAccent),
            child: Text(AppStrings.get(_working
                ? 'quiet_list_working'
                : off
                    ? 'quiet_list_turn_on'
                    : 'quiet_list_download')),
          ),
        ],
      ),
    );
  }
}
