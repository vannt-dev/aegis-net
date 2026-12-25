import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../i18n/app_strings.dart';
import '../providers/daily_window.dart';
import '../providers/service_block.dart';
import '../providers/vpn_provider.dart';
import 'app_lock_screen.dart';

String _formatMinutes(BuildContext context, int minutes) =>
    TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60).format(context);

/// What holds for a blocked service, in one line.
String _describeRule(BuildContext context, DailyWindow? window) =>
    window == null
        ? AppStrings.get('services_all_day')
        : AppStrings.get('services_window')
            .replaceAll('%1', _formatMinutes(context, window.start))
            .replaceAll('%2', _formatMinutes(context, window.end));

BoxDecoration _cardDecoration() => BoxDecoration(
      color: const Color(0xFF161B22),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white12),
    );

/// Settings card: which services are blocked, and the way to [ServicesScreen].
class ServicesCard extends StatelessWidget {
  const ServicesCard({super.key});

  @override
  Widget build(BuildContext context) {
    final vpn = context.watch<VpnProvider>();
    final chosen = vpn.chosenServices;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.block_rounded,
                  color: Colors.amberAccent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.get('services_title'),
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
            AppStrings.get('services_desc'),
            style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
          ),
          const SizedBox(height: 10),
          if (chosen.isEmpty)
            Text(
              AppStrings.get('services_none'),
              style: const TextStyle(color: Colors.white, fontSize: 13),
            )
          else
            for (final service in chosen)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${service.name} · '
                  '${_describeRule(context, vpn.serviceWindow(service.id))}',
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              key: const Key('choose_services'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ServicesScreen()),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.amberAccent,
                side: const BorderSide(color: Colors.amberAccent),
              ),
              child: Text(AppStrings.get('services_choose')),
            ),
          ),
        ],
      ),
    );
  }
}

/// Every service that can be blocked, each with a switch and an optional time
/// of day when it is allowed.
class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});

  Future<void> _setRule(
    BuildContext context,
    BlockableService service, {
    required bool blocked,
    DailyWindow? allowed,
  }) async {
    final vpn = context.read<VpnProvider>();
    // Allowing more than before is a parent's call, like turning any other
    // protection off.
    final loosens = vpn.isServiceChosen(service.id) &&
        (!blocked || windowLoosens(vpn.serviceWindow(service.id), allowed));
    if (loosens && !await requirePin(context)) return;
    await vpn.setServiceRule(service.id, blocked: blocked, allowed: allowed);
  }

  Future<int?> _pickTime(
      BuildContext context, String helpKey, int initial) async {
    final picked = await showTimePicker(
      context: context,
      helpText: AppStrings.get(helpKey),
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
    );
    return picked == null ? null : picked.hour * 60 + picked.minute;
  }

  Future<void> _addTime(BuildContext context, BlockableService service) async {
    final from = await _pickTime(context, 'services_pick_from', 17 * 60);
    if (from == null || !context.mounted) return;
    final until = await _pickTime(context, 'services_pick_until',
        (from + 2 * 60) % DailyWindow.minutesPerDay);
    if (until == null || !context.mounted) return;
    await _setRule(context, service,
        blocked: true, allowed: DailyWindow(from, until));
  }

  Future<void> _changeTime(
      BuildContext context, BlockableService service, DailyWindow window,
      {required bool isStart}) async {
    final picked = await _pickTime(
        context,
        isStart ? 'services_pick_from' : 'services_pick_until',
        isStart ? window.start : window.end);
    if (picked == null || !context.mounted) return;
    await _setRule(context, service,
        blocked: true,
        allowed: isStart
            ? DailyWindow(picked, window.end)
            : DailyWindow(window.start, picked));
  }

  Widget _serviceTile(
      BuildContext context, VpnProvider vpn, BlockableService service) {
    final chosen = vpn.isServiceChosen(service.id);
    final window = vpn.serviceWindow(service.id);
    final open = vpn.isServiceOpenNow(service.id);
    final buttonStyle = OutlinedButton.styleFrom(
      foregroundColor: Colors.amberAccent,
      side: const BorderSide(color: Colors.amberAccent),
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  service.name,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
              ),
              Switch(
                key: Key('service_switch_${service.id}'),
                value: chosen,
                activeThumbColor: Colors.amberAccent,
                onChanged: (on) => _setRule(context, service, blocked: on),
              ),
            ],
          ),
          if (chosen) ...[
            Text(
              _describeRule(context, window),
              style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
            ),
            if (open)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  AppStrings.get('services_open_now'),
                  key: Key('service_open_${service.id}'),
                  style:
                      const TextStyle(color: Color(0xFF10B981), fontSize: 12),
                ),
              ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                if (window == null)
                  OutlinedButton(
                    key: Key('service_add_${service.id}'),
                    onPressed: () => _addTime(context, service),
                    style: buttonStyle,
                    child: Text(AppStrings.get('services_add_time')),
                  )
                else ...[
                  OutlinedButton(
                    key: Key('service_from_${service.id}'),
                    onPressed: () =>
                        _changeTime(context, service, window, isStart: true),
                    style: buttonStyle,
                    child: Text(AppStrings.get('services_from').replaceAll(
                        '%s', _formatMinutes(context, window.start))),
                  ),
                  OutlinedButton(
                    key: Key('service_until_${service.id}'),
                    onPressed: () =>
                        _changeTime(context, service, window, isStart: false),
                    style: buttonStyle,
                    child: Text(AppStrings.get('services_until')
                        .replaceAll('%s', _formatMinutes(context, window.end))),
                  ),
                  TextButton(
                    key: Key('service_remove_time_${service.id}'),
                    onPressed: () => _setRule(context, service, blocked: true),
                    child: Text(AppStrings.get('services_remove_time')),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vpn = context.watch<VpnProvider>();
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        elevation: 0,
        title: Text(
          AppStrings.get('services_title'),
          style: const TextStyle(
              fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            AppStrings.get('services_desc'),
            style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
          ),
          const SizedBox(height: 16),
          for (final service in blockableServices)
            _serviceTile(context, vpn, service),
          const SizedBox(height: 4),
          Text(
            AppStrings.get('services_limits_title'),
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.get('services_limits'),
            key: const Key('services_limits'),
            style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
