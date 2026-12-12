import 'dart:io';
import 'dart:typed_data';

import 'package:cuttrace/models/machine.dart';
import 'package:cuttrace/pipeline/background.dart';
import 'package:cuttrace/pipeline/tracer.dart';
import 'package:cuttrace/screens/editor_screen.dart';
import 'package:cuttrace/screens/export_sheet.dart';
import 'package:cuttrace/screens/home_screen.dart';
import 'package:cuttrace/services/design_library.dart';
import 'package:cuttrace/services/purchases_service.dart';
import 'package:cuttrace/services/save_quota.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Uint8List photo() {
  final im = img.Image(width: 400, height: 300);
  img.fill(im, color: img.ColorRgb8(240, 240, 240));
  img.fillRect(
    im,
    x1: 100,
    y1: 80,
    x2: 300,
    y2: 220,
    color: img.ColorRgb8(20, 20, 20),
  );
  return img.encodePng(im);
}

Widget app(
  Widget home, {
  required SaveQuota quota,
  required DesignLibrary lib,
}) => MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => PurchasesService()),
    ChangeNotifierProvider.value(value: quota),
    ChangeNotifierProvider.value(value: lib),
    Provider<BackgroundRemover>.value(value: const NoBackgroundRemover()),
    Provider<Tracer>.value(value: const BasicTracer()),
  ],
  child: MaterialApp(home: home),
);

/// Lets real background work (isolates, files) run until [done] is true and
/// nothing is spinning. Fails instead of hanging.
Future<void> waitFor(WidgetTester t, bool Function() done) async {
  for (var i = 0; i < 400; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump(const Duration(milliseconds: 50));
    if (done() && find.byType(CircularProgressIndicator).evaluate().isEmpty) {
      for (var k = 0; k < 10; k++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      return;
    }
  }
  fail('Timed out waiting');
}

bool found(Finder f) => f.evaluate().isNotEmpty;

void main() {
  late Directory dir;
  late DesignLibrary lib;
  final shared = <String>[];
  setUp(() async {
    shared.clear();
    ExportSheet.shareFile = (path, _) async => shared.add(path);
    dir = await Directory.systemTemp.createTemp('cuttrace');
    lib = DesignLibrary(dir: () async => dir);
    await lib.load();
  });
  tearDown(() => dir.delete(recursive: true));

  testWidgets('home shows the empty state and free saves', (t) async {
    final q = SaveQuota(MemoryStore());
    await q.load();
    await t.pumpWidget(app(const HomeScreen(), quota: q, lib: lib));
    expect(find.text('Turn any photo into a cut file'), findsOneWidget);
    expect(find.text('3 free saves left'), findsOneWidget);
    expect(find.byKey(const Key('newDesign')), findsOneWidget);
  });

  testWidgets('editor cleans the photo, save uses a free save', (t) async {
    final q = SaveQuota(MemoryStore());
    await q.load();
    await t.pumpWidget(
      app(
        EditorScreen(photo: photo(), machine: MachineType.cricut),
        quota: q,
        lib: lib,
      ),
    );
    await waitFor(t, () => found(find.byKey(const Key('save'))));
    expect(find.byKey(const Key('detail')), findsOneWidget);

    await t.tap(find.byKey(const Key('save')));
    await t.pumpAndSettle();
    expect(find.text('Save your cut file'), findsOneWidget);
    expect(find.textContaining('Height will be 4.50 in'), findsOneWidget);

    await t.tap(find.text('Save SVG'));
    await waitFor(t, () => shared.isNotEmpty);
    expect(shared.length, 1, reason: 'share sheet opened with the SVG');
    expect(
      find.text('Save your cut file'),
      findsNothing,
      reason: 'sheet closes after sharing',
    );
    expect(q.used, 1);
    expect(lib.designs.length, 1);
    final svg = (await t.runAsync(
      () => lib.svgFile(lib.designs.first).readAsString(),
    ))!;
    expect(svg, contains('width="6in"'));
    expect(svg, contains('<path'));
  });

  testWidgets('with no free saves left, Save opens the paywall', (t) async {
    final q = SaveQuota(MemoryStore(), limit: 0);
    await q.load();
    await t.pumpWidget(
      app(
        EditorScreen(photo: photo(), machine: MachineType.laser),
        quota: q,
        lib: lib,
      ),
    );
    await waitFor(t, () => found(find.byKey(const Key('save'))));
    await t.tap(find.byKey(const Key('save')));
    await t.pumpAndSettle();
    expect(find.textContaining('Height will be 113 mm'), findsOneWidget);
    await t.tap(find.text('Save SVG'));
    await t.pumpAndSettle();
    expect(find.text('Unlimited cut files'), findsOneWidget);
    expect(lib.designs, isEmpty);
  });
}
