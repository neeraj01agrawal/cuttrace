import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../services/purchases_service.dart';
import '../services/save_quota.dart';
import 'paywall_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PurchasesService>();
    final left = context.watch<SaveQuota>().remaining;
    final messenger = ScaffoldMessenger.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.workspace_premium_outlined),
            title: Text(p.isPro ? 'CutTrace Pro' : 'Free plan'),
            subtitle: Text(
              p.isPro
                  ? 'Unlimited saves'
                  : '$left of ${AppConfig.freeSaves} free saves left',
            ),
            trailing: p.isPro
                ? null
                : FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(90, 40),
                    ),
                    onPressed: () => PaywallScreen.show(context),
                    child: const Text('Upgrade'),
                  ),
          ),
          ListTile(
            leading: const Icon(Icons.restore),
            title: const Text('Restore purchases'),
            enabled: p.isConfigured,
            onTap: () async {
              final ok = await p.restore();
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'Pro restored.'
                        : p.lastError ?? 'No active subscription was found.',
                  ),
                ),
              );
            },
          ),
          if (p.isPro)
            ListTile(
              leading: const Icon(Icons.manage_accounts_outlined),
              title: const Text('Manage subscription'),
              onTap: () async {
                final url =
                    await p.manageUrl() ??
                    'https://apps.apple.com/account/subscriptions';
                await launchUrl(
                  Uri.parse(url),
                  mode: LaunchMode.externalApplication,
                );
              },
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy Policy'),
            onTap: () => launchUrl(Uri.parse(AppConfig.privacyUrl)),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Terms of Use'),
            onTap: () => launchUrl(Uri.parse(AppConfig.termsUrl)),
          ),
          const ListTile(
            leading: Icon(Icons.lock_outline),
            title: Text('Your photos stay on your phone'),
            subtitle: Text('All clean-up and tracing runs on this device.'),
          ),
        ],
      ),
    );
  }
}
