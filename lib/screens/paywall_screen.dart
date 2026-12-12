import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../services/purchases_service.dart';

/// Shown when the free saves run out (or from the "free saves left" badge).
/// Returns true if the person ends up subscribed.
class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  static Future<bool> show(BuildContext context) async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const PaywallScreen(),
      ),
    );
    return ok ?? false;
  }

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  bool _annual = true;
  bool _working = false;

  Future<void> _run(Future<bool> Function() action) async {
    setState(() => _working = true);
    final ok = await action();
    if (!mounted) return;
    setState(() => _working = false);
    if (ok) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PurchasesService>();
    final t = Theme.of(context).textTheme;
    final selected = _annual ? p.annual : p.monthly;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Unlimited cut files', style: t.headlineMedium),
            const SizedBox(height: 12),
            for (final line in const [
              'Save as many SVGs as you like',
              'Cricut and laser settings',
              'Everything runs on your phone. Photos never leave it.',
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, size: 20),
                    const SizedBox(width: 8),
                    Expanded(child: Text(line, style: t.bodyLarge)),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            if (!p.isConfigured)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Purchases are not set up in this build. '
                    'Add the RevenueCat key (see README).',
                  ),
                ),
              )
            else ...[
              _PlanTile(
                key: const Key('plan-annual'),
                title: 'Yearly',
                price: p.annual?.storeProduct.priceString ?? '\$39.99',
                per: '/ year',
                note: _savings(p.monthly, p.annual),
                selected: _annual,
                onTap: () => setState(() => _annual = true),
              ),
              const SizedBox(height: 12),
              _PlanTile(
                key: const Key('plan-monthly'),
                title: 'Monthly',
                price: p.monthly?.storeProduct.priceString ?? '\$7.99',
                per: '/ month',
                selected: !_annual,
                onTap: () => setState(() => _annual = false),
              ),
            ],
            const SizedBox(height: 20),
            if (p.lastError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  p.lastError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            FilledButton(
              onPressed: (_working || selected == null)
                  ? null
                  : () => _run(() => p.buy(selected)),
              child: _working
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Continue'),
            ),
            TextButton(
              onPressed: _working || !p.isConfigured
                  ? null
                  : () => _run(p.restore),
              child: const Text('Restore purchases'),
            ),
            const SizedBox(height: 8),
            // Apple requires this wording near the buy button.
            Text(
              'Subscription renews automatically at the price shown until you '
              'cancel. Cancel any time in Settings > Apple ID > Subscriptions '
              'at least 24 hours before the end of the period. Payment is '
              'charged to your Apple ID.',
              style: t.bodySmall,
              textAlign: TextAlign.center,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => launchUrl(Uri.parse(AppConfig.termsUrl)),
                  child: const Text('Terms of Use'),
                ),
                TextButton(
                  onPressed: () => launchUrl(Uri.parse(AppConfig.privacyUrl)),
                  child: const Text('Privacy Policy'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String? _savings(Package? monthly, Package? annual) {
    final m = monthly?.storeProduct.price, a = annual?.storeProduct.price;
    if (m == null || a == null || m <= 0) return 'Best value';
    final pct = ((1 - a / (m * 12)) * 100).round();
    return pct > 0 ? 'Save $pct%' : null;
  }
}

class _PlanTile extends StatelessWidget {
  final String title, price, per;
  final String? note;
  final bool selected;
  final VoidCallback onTap;
  const _PlanTile({
    super.key,
    required this.title,
    required this.price,
    required this.per,
    this.note,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? c.primary : c.outlineVariant,
            width: selected ? 2.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? c.primary : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (note != null)
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: c.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  note!,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            Text('$price $per'),
          ],
        ),
      ),
    );
  }
}
