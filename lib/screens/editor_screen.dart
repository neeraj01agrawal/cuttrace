import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/machine.dart';
import '../pipeline/background.dart';
import '../pipeline/cleanup.dart';
import '../pipeline/jobs.dart';
import '../pipeline/mask.dart';
import '../pipeline/pipeline.dart';
import 'export_sheet.dart';

class EditorScreen extends StatefulWidget {
  final Uint8List photo;
  final MachineType machine;
  const EditorScreen({super.key, required this.photo, required this.machine});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  // One id per editing session, so saving again doesn't use another free save.
  final String _designId = DateTime.now().millisecondsSinceEpoch.toString();

  String? _stage = 'Reading your photo…';
  String? _error;
  PreparedImage? _prepared;
  late CleanupParams _params;
  Mask? _mask;
  ui.Image? _result;
  ui.Image? _original;
  bool _busy = false;
  int _run = 0;
  Timer? _debounce;

  bool _showOriginal = false;
  bool _eraser = false;
  double _brush = 0.025; // fraction of image width
  List<Offset> _liveStroke = [];

  @override
  void initState() {
    super.initState();
    _params = CleanupParams(
      machine: widget.machine,
      detail: MachineProfile.of(widget.machine).defaultDetail,
    );
    _start();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _result?.dispose();
    _original?.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      final remover = context.read<BackgroundRemover>();
      final prepared = await compute(prepareJob, (
        widget.photo,
        AppConfig.workingMaxSide,
      ));
      if (!mounted) return;
      setState(() => _stage = 'Removing the background…');
      prepared.foreground = await remover.subjectMask(prepared);
      _original = await _toImage(
        prepared.rgba,
        prepared.width,
        prepared.height,
      );
      if (!mounted) return;
      setState(() {
        _prepared = prepared;
        _stage = 'Cleaning up shapes…';
      });
      await _rerun();
      if (mounted) setState(() => _stage = null);
    } catch (e) {
      if (mounted) setState(() => _error = 'We couldn\'t read this photo.\n$e');
    }
  }

  Future<void> _rerun() async {
    final p = _prepared;
    if (p == null) return;
    final id = ++_run;
    setState(() => _busy = true);
    // Send only what the clean-up needs (not the colour pixels).
    final input = PreparedImage(
      p.width,
      p.height,
      p.gray,
      Uint8List(0),
      foreground: p.foreground,
    );
    final (mask, rgba) = await compute(cleanupJob, (input, _params));
    if (!mounted || id != _run) return;
    final image = await _toImage(rgba, mask.width, mask.height);
    if (!mounted || id != _run) {
      image.dispose();
      return;
    }
    setState(() {
      _result?.dispose();
      _result = image;
      _mask = mask;
      _busy = false;
    });
  }

  void _update(CleanupParams next, {bool now = false}) {
    setState(() => _params = next);
    _debounce?.cancel();
    _debounce = Timer(Duration(milliseconds: now ? 0 : 150), _rerun);
  }

  Future<ui.Image> _toImage(Uint8List rgba, int w, int h) {
    final c = Completer<ui.Image>();
    ui.decodeImageFromPixels(rgba, w, h, ui.PixelFormat.rgba8888, c.complete);
    return c.future;
  }

  void _finishStroke(double boxWidth) {
    if (_liveStroke.isEmpty) return;
    final stroke = EraseStroke([
      for (final o in _liveStroke) (o.dx / boxWidth, o.dy / boxWidth),
    ], _brush);
    _liveStroke = [];
    _update(
      _params.copyWith(erasures: [..._params.erasures, stroke]),
      now: true,
    );
  }

  void _undoErase() {
    if (_params.erasures.isEmpty) return;
    _update(
      _params.copyWith(
        erasures: _params.erasures.sublist(0, _params.erasures.length - 1),
      ),
      now: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready = _stage == null && _mask != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(MachineProfile.of(widget.machine).label),
        actions: [
          if (ready)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton(
                key: const Key('save'),
                style: FilledButton.styleFrom(minimumSize: const Size(88, 40)),
                onPressed: _busy
                    ? null
                    : () => ExportSheet.show(
                        context,
                        mask: _mask!,
                        machine: widget.machine,
                        designId: _designId,
                      ),
                child: const Text('Save'),
              ),
            ),
        ],
      ),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
            )
          : !ready
          ? _Progress(stage: _stage ?? 'Working…')
          : Column(
              children: [
                Expanded(child: _preview()),
                _controls(),
              ],
            ),
    );
  }

  Widget _preview() {
    final image = _showOriginal ? _original : _result;
    final p = _prepared!;
    return Stack(
      children: [
        Positioned.fill(
          child: Container(
            color: const Color(0xFFEDEDED),
            child: InteractiveViewer(
              maxScale: 8,
              panEnabled: !_eraser,
              scaleEnabled: !_eraser,
              child: Center(
                child: AspectRatio(
                  aspectRatio: p.width / p.height,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      return GestureDetector(
                        onPanStart: _eraser
                            ? (d) => setState(
                                () => _liveStroke = [d.localPosition],
                              )
                            : null,
                        onPanUpdate: _eraser
                            ? (d) => setState(
                                () => _liveStroke = [
                                  ..._liveStroke,
                                  d.localPosition,
                                ],
                              )
                            : null,
                        onPanEnd: _eraser
                            ? (_) => _finishStroke(box.maxWidth)
                            : null,
                        child: CustomPaint(
                          foregroundPainter: _StrokePainter(
                            _liveStroke,
                            _brush * box.maxWidth,
                          ),
                          child: RawImage(image: image, fit: BoxFit.fill),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_busy)
          const Positioned(
            top: 12,
            right: 12,
            child: CircularProgressIndicator.adaptive(),
          ),
        Positioned(
          left: 12,
          top: 12,
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Result')),
              ButtonSegment(value: true, label: Text('Photo')),
            ],
            selected: {_showOriginal},
            onSelectionChanged: (s) => setState(() => _showOriginal = s.first),
          ),
        ),
      ],
    );
  }

  Widget _controls() {
    final t = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                SizedBox(width: 72, child: Text('Detail', style: t.labelLarge)),
                const Text('Bold'),
                Expanded(
                  child: Slider(
                    key: const Key('detail'),
                    value: _params.detail,
                    onChanged: (v) => _update(_params.copyWith(detail: v)),
                  ),
                ),
                const Text('Fine'),
              ],
            ),
            Row(
              children: [
                SizedBox(
                  width: 72,
                  child: Text('Thicken', style: t.labelLarge),
                ),
                Expanded(
                  child: Slider(
                    key: const Key('thicken'),
                    value: _params.thicken.toDouble(),
                    max: 8,
                    divisions: 8,
                    label: _params.thicken == 0 ? 'Off' : '+${_params.thicken}',
                    onChanged: (v) =>
                        _update(_params.copyWith(thicken: v.round())),
                  ),
                ),
              ],
            ),
            if (_eraser)
              Row(
                children: [
                  SizedBox(
                    width: 72,
                    child: Text('Brush', style: t.labelLarge),
                  ),
                  Expanded(
                    child: Slider(
                      value: _brush,
                      min: 0.005,
                      max: 0.08,
                      onChanged: (v) => setState(() => _brush = v),
                    ),
                  ),
                ],
              ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilterChip(
                  key: const Key('eraser'),
                  avatar: const Icon(Icons.auto_fix_normal, size: 18),
                  label: const Text('Eraser'),
                  selected: _eraser,
                  onSelected: (v) => setState(() {
                    _eraser = v;
                    if (v) _showOriginal = false;
                  }),
                ),
                ActionChip(
                  avatar: const Icon(Icons.undo, size: 18),
                  label: const Text('Undo erase'),
                  onPressed: _params.erasures.isEmpty ? null : _undoErase,
                ),
                FilterChip(
                  label: const Text('Keep background'),
                  selected: _params.keepBackground,
                  onSelected: _prepared?.foreground == null
                      ? null
                      : (v) => _update(
                          _params.copyWith(keepBackground: v),
                          now: true,
                        ),
                ),
                FilterChip(
                  label: const Text('Invert'),
                  selected: _params.invert,
                  onSelected: (v) =>
                      _update(_params.copyWith(invert: v), now: true),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  final String stage;
  const _Progress({required this.stage});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator.adaptive(),
        const SizedBox(height: 16),
        Text(stage, style: Theme.of(context).textTheme.titleMedium),
      ],
    ),
  );
}

/// Shows the eraser stroke while the finger is down.
class _StrokePainter extends CustomPainter {
  final List<Offset> points;
  final double radius;
  _StrokePainter(this.points, this.radius);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final paint = Paint()
      ..color = const Color(0xCCFF5252)
      ..strokeWidth = radius * 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    if (points.length == 1) path.lineTo(points.first.dx, points.first.dy);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_StrokePainter old) => true;
}
