import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../i18n/app_strings.dart';
import '../providers/new_app_policy.dart';
import '../providers/vpn_provider.dart';
import 'app_lock_screen.dart';

/// Settings card: what happens to an app installed while protection is on
/// (Android). The tunnel service applies the choice and posts a notification
/// whose buttons change it.
class NewAppPolicyCard extends StatelessWidget {
  const NewAppPolicyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final vpn = context.watch<VpnProvider>();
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
              const Icon(Icons.install_mobile_rounded,
                  color: Colors.cyanAccent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.get('settings_new_apps_title'),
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
            AppStrings.get('settings_new_apps_desc'),
            style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final policy in newAppPolicies)
                // Blocking names the app behind a lookup: Android 10+.
                if (policy != newAppBlock || vpn.newAppBlockOffered)
                  ChoiceChip(
                    key: Key('new_app_policy_$policy'),
                    label: Text(AppStrings.get('settings_new_apps_$policy')),
                    selected: vpn.newAppPolicy == policy,
                    selectedColor: Colors.cyanAccent.withValues(alpha: 0.25),
                    onSelected: (_) async {
                      // Leaving new apps unfiltered is a parent's call, like
                      // turning any other protection off.
                      if (newAppPolicyLoosens(vpn.newAppPolicy, policy) &&
                          !await requirePin(context)) {
                        return;
                      }
                      await vpn.setNewAppPolicy(policy);
                    },
                  ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.get('settings_new_apps_notify'),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
              Switch(
                key: const Key('new_app_notify'),
                value: vpn.newAppNotify,
                activeThumbColor: Colors.cyanAccent,
                onChanged: vpn.setNewAppNotify,
              ),
            ],
          ),
          Text(
            AppStrings.get('settings_new_apps_notify_desc'),
            style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
