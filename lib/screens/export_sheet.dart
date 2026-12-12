import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/machine.dart';
import '../pipeline/jobs.dart';
import '../pipeline/mask.dart';
import '../pipeline/svg_writer.dart';
import '../pipeline/tracer.dart';
import '../services/design_library.dart';
import '../services/purchases_service.dart';
import '../services/save_quota.dart';
import 'paywall_screen.dart';

/// Pick the finished size, then save the SVG and open the share sheet
/// (which includes "Save to Files", AirDrop and other apps).
class ExportSheet extends StatefulWidget {
  final Mask mask;
  final MachineType machine;
  final String designId;
  const ExportSheet({
    super.key,
    required this.mask,
    required this.machine,
    required this.designId,
  });

  static Future<void> show(
    BuildContext context, {
    required Mask mask,
    required MachineType machine,
    required String designId,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) =>
        ExportSheet(mask: mask, machine: machine, designId: designId),
  );

  /// Opens the iOS share sheet. Tests replace this.
  @visibleForTesting
  static Future<void> Function(String path, Rect? origin) shareFile =
      (path, origin) => SharePlus.instance.share(
        ShareParams(
          files: [XFile(path, mimeType: 'image/svg+xml')],
          sharePositionOrigin: origin,
        ),
      );

  @override
  State<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<ExportSheet> {
  late final SvgUnits _units = MachineProfile.of(widget.machine).units;
  late final TextEditingController _width = TextEditingController(
    text: _units == SvgUnits.inches ? '6' : '150',
  );
  bool _working = false;
  String? _message;
  final _shareButton = GlobalKey();

  String get _unitLabel => _units == SvgUnits.inches ? 'in' : 'mm';

  double? get _widthValue {
    final v = double.tryParse(_width.text.trim());
    return (v == null || v <= 0 || v > 2000) ? null : v;
  }

  Future<void> _save() async {
    final width = _widthValue;
    if (width == null) {
      setState(() => _message = 'Enter a width greater than 0.');
      return;
    }
    final purchases = context.read<PurchasesService>();
    final quota = context.read<SaveQuota>();
    final library = context.read<DesignLibrary>();
    final tracer = context.read<Tracer>();
    final alreadyCounted = library.byId(widget.designId)?.counted ?? false;

    if (!quota.canSave(
      isPro: purchases.isPro,
      alreadyCounted: alreadyCounted,
    )) {
      final unlocked = await PaywallScreen.show(context);
      if (!unlocked || !mounted) return;
    }

    setState(() {
      _working = true;
      _message = null;
    });
    try {
      final settings = widget.machine == MachineType.cricut
          ? TraceSettings.cricut
          : TraceSettings.laser;
      final paths = await tracer.trace(widget.mask, settings);
      if (paths.isEmpty) {
        setState(
          () => _message = 'Nothing to cut yet. Try more detail, or turn on "Keep background".',
        );
        return;
      }
      final svg = buildSvg(
        paths: paths,
        pixelWidth: widget.mask.width,
        pixelHeight: widget.mask.height,
        outputWidth: width,
        units: _units,
      );
      final thumb = await compute(thumbnailJob, widget.mask);
      final usedFree = await quota.recordSave(
        isPro: purchases.isPro,
        alreadyCounted: alreadyCounted,
      );
      final design = await library.save(
        id: widget.designId,
        machine: widget.machine,
        svg: svg,
        thumbPng: thumb,
        counted: usedFree,
      );
      if (!mounted) return;
      final box = _shareButton.currentContext?.findRenderObject() as RenderBox?;
      await ExportSheet.shareFile(
        library.svgFile(design).path,
        box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      );
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) setState(() => _message = 'Saving failed: $e');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = _widthValue;
    final h = w == null ? null : w * widget.mask.height / widget.mask.width;
    final isPro = context.watch<PurchasesService>().isPro;
    final left = context.watch<SaveQuota>().remaining;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Save your cut file',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('width'),
            controller: _width,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Width',
              suffixText: _unitLabel,
              helperText: h == null
                  ? null
                  : 'Height will be ${h.toStringAsFixed(_units == SvgUnits.inches ? 2 : 0)} $_unitLabel',
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _message!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          FilledButton.icon(
            key: _shareButton,
            icon: _working
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.ios_share),
            label: const Text('Save SVG'),
            onPressed: _working ? null : _save,
          ),
          const SizedBox(height: 8),
          Text(
            isPro
                ? 'Unlimited saves with Pro.'
                : left > 0
                ? '$left of 3 free saves left. Saving this design again is free.'
                : 'You\'ve used your 3 free saves.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
