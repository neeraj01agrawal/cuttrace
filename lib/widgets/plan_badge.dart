import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../screens/paywall_screen.dart';
import '../services/purchases_service.dart';
import '../services/save_quota.dart';

/// "2 free saves left" or "Pro" in the top bar.
class PlanBadge extends StatelessWidget {
  const PlanBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final isPro = context.watch<PurchasesService>().isPro;
    final left = context.watch<SaveQuota>().remaining;
    if (isPro) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 8),
        child: Chip(label: Text('Pro'), visualDensity: VisualDensity.compact),
      );
    }
    return TextButton(
      onPressed: () => PaywallScreen.show(context),
      child: Text(left == 1 ? '1 free save left' : '$left free saves left'),
    );
  }
}
