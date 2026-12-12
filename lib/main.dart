import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'pipeline/background.dart';
import 'pipeline/tracer.dart';
import 'services/design_library.dart';
import 'services/purchases_service.dart';
import 'services/save_quota.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final purchases = PurchasesService();
  final quota = SaveQuota(KeychainStore());
  final library = DesignLibrary();
  await Future.wait([purchases.init(), quota.load(), library.load()]);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: purchases),
        ChangeNotifierProvider.value(value: quota),
        ChangeNotifierProvider.value(value: library),
        Provider<BackgroundRemover>.value(value: VisionBackgroundRemover()),
        // PENDING: replace with the vtracer tracer after the quality test.
        Provider<Tracer>.value(value: const BasicTracer()),
      ],
      child: const CutTraceApp(),
    ),
  );
}
