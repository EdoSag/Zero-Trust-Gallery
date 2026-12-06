import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import '../phone/phone_library.dart';
import 'edit_recipe.dart';

/// The shapes the crop can be held to.
enum CropShape {
  free(null),
  original(null),
  square(1),
  fourThree(4 / 3),
  sixteenNine(16 / 9);

  const CropShape(this.ratio);

  /// Width to height of the wider side; null: free, or the picture's own.
  final double? ratio;
}

/// The simple editor for a phone photo: crop, turn, straighten, and
/// light (brightness, contrast, colour). Saving makes a new photo in
/// Pictures/ZT Gallery; the original is never changed. Pops with true
/// when a copy was saved.
class EditorPage extends ConsumerStatefulWidget {
  const EditorPage({super.key, required this.media});

  final PhoneMedia media;

  static Route<bool> route(PhoneMedia media) =>
      MaterialPageRoute<bool>(builder: (_) => EditorPage(media: media));

  @override
  ConsumerState<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends ConsumerState<EditorPage> {
  ui.Image? _image;
  bool _failed = false;
  bool _saving = false;
  bool _light = false;
  EditRecipe _recipe = const EditRecipe();
  CropShape _shape = CropShape.free;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final bytes = await ref.read(phoneLibraryProvider).bytes(widget.media);
      if (bytes == null) throw StateError('unreadable');
      final image = await decodeForEdit(bytes);
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() => _image = image);
    } on Object {
      if (mounted) setState(() => _failed = true);
    }
  }

  Size get _frame {
    final i = _image!;
    return _recipe.frame(Size(i.width.toDouble(), i.height.toDouble()));
  }

  /// Width to height of the crop, in fractions of the frame, for [shape];
  /// null when it is free.
  double? _lock(CropShape shape) {
    final f = _frame;
    final double ratio;
    switch (shape) {
      case CropShape.free:
        return null;
      case CropShape.original:
        return 1;
      case CropShape.square:
      case CropShape.fourThree:
      case CropShape.sixteenNine:
        // The wider side of the shape follows the wider side of the
        // picture: 4:3 on a landscape photo, 3:4 on a portrait one.
        ratio = f.width >= f.height ? shape.ratio! : 1 / shape.ratio!;
    }
    return ratio * f.height / f.width;
  }

  void _setShape(CropShape shape) {
    final lock = _lock(shape);
    setState(() {
      _shape = shape;
      if (lock == null) return;
      // The largest crop of that shape, in the middle.
      final w = lock >= 1 ? 1.0 : lock;
      final h = lock >= 1 ? 1 / lock : 1.0;
      _recipe = _recipe.copyWith(
        crop: Rect.fromLTWH((1 - w) / 2, (1 - h) / 2, w, h),
      );
    });
  }

  void _turn() => setState(() {
    _recipe = _recipe.turned();
    // A held shape turns with the picture; start it again.
    final lock = _lock(_shape);
    if (lock != null) {
      final w = lock >= 1 ? 1.0 : lock;
      final h = lock >= 1 ? 1 / lock : 1.0;
      _recipe = _recipe.copyWith(
        crop: Rect.fromLTWH((1 - w) / 2, (1 - h) / 2, w, h),
      );
    }
  });

  void _reset() => setState(() {
    _recipe = const EditRecipe();
    _shape = CropShape.free;
  });

  Future<void> _save() async {
    final image = _image;
    if (image == null || _saving) return;
    final l = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      final edited = await renderEdit(image, _recipe);
      final Uint8List jpeg;
      try {
        jpeg = await encodeJpeg(edited);
      } finally {
        edited.dispose();
      }
      await ref
          .read(phoneLibraryProvider)
          .savePhoto(
            jpeg,
            takenAt: widget.media.takenAt,
            name: editedName(widget.media.name, DateTime.now()),
          );
      messenger?.showSnackBar(
        SnackBar(
          content: Text(l.editSaved),
          duration: const Duration(seconds: 4),
        ),
      );
      // Left meanwhile: the route on top is no longer the editor.
      if (mounted) navigator.pop(true);
    } on Object {
      if (mounted) setState(() => _saving = false);
      messenger?.showSnackBar(
        SnackBar(
          content: Text(l.editSaveFailed),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final image = _image;
    return PopScope(
      // Not left while a copy is being saved.
      canPop: !_saving,
      child: _page(context, l, image),
    );
  }

  Widget _page(BuildContext context, AppL10n l, ui.Image? image) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(l.edit),
        actions: [
          if (image != null && !_recipe.isIdentity && !_saving)
            TextButton(
              key: const Key('editReset'),
              onPressed: _reset,
              child: Text(l.editReset),
            ),
          if (image != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: _saving
                  ? const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : FilledButton(
                      key: const Key('editSave'),
                      // The theme's filled buttons are as wide as they
                      // can be; in the bar this one is as wide as its
                      // text.
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                      ),
                      onPressed: _recipe.isIdentity ? null : _save,
                      child: Text(l.editSaveCopy),
                    ),
            ),
        ],
      ),
      body: _failed
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  l.editCantOpen,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            )
          : image == null
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: _light
                          ? CustomPaint(
                              key: const Key('editPreview'),
                              painter: _EditedPainter(image, _recipe),
                              child: const SizedBox.expand(),
                            )
                          : CropBox(
                              image: image,
                              recipe: _recipe,
                              lock: _lock(_shape),
                              onCrop: (crop) => setState(
                                () => _recipe = _recipe.copyWith(crop: crop),
                              ),
                            ),
                    ),
                  ),
                  Theme(
                    data: ThemeData.dark(useMaterial3: true).copyWith(
                      colorScheme: ColorScheme.fromSeed(
                        seedColor: Theme.of(context).colorScheme.primary,
                        brightness: Brightness.dark,
                      ),
                    ),
                    child: Builder(
                      builder: (context) => ColoredBox(
                        color: Colors.black,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_light) _lightControls(l) else _cropControls(l),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                              child: SegmentedButton<bool>(
                                segments: [
                                  ButtonSegment(
                                    value: false,
                                    icon: const Icon(Icons.crop),
                                    label: Text(l.editCrop),
                                  ),
                                  ButtonSegment(
                                    value: true,
                                    icon: const Icon(Icons.tune),
                                    label: Text(l.editLight),
                                  ),
                                ],
                                selected: {_light},
                                onSelectionChanged: (s) =>
                                    setState(() => _light = s.first),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _cropControls(AppL10n l) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            IconButton(
              key: const Key('editRotate'),
              tooltip: l.editRotate,
              color: Colors.white,
              icon: const Icon(Icons.rotate_90_degrees_cw_outlined),
              onPressed: _turn,
            ),
            const SizedBox(width: 4),
            for (final (shape, label) in [
              (CropShape.free, l.aspectFree),
              (CropShape.original, l.aspectOriginal),
              (CropShape.square, l.aspectSquare),
              (CropShape.fourThree, '4:3'),
              (CropShape.sixteenNine, '16:9'),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  key: ValueKey('shape_${shape.name}'),
                  label: Text(label),
                  selected: _shape == shape,
                  onSelected: (_) => _setShape(shape),
                ),
              ),
          ],
        ),
      ),
      _EditSlider(
        key: const Key('editStraighten'),
        label: l.editStraighten,
        value: _recipe.straighten,
        min: -EditRecipe.maxStraighten,
        max: EditRecipe.maxStraighten,
        divisions: 60,
        text: '${_recipe.straighten.toStringAsFixed(1)}°',
        onChanged: (v) =>
            setState(() => _recipe = _recipe.copyWith(straighten: v)),
      ),
    ],
  );

  Widget _lightControls(AppL10n l) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _EditSlider(
        key: const Key('editBrightness'),
        label: l.editBrightness,
        value: _recipe.brightness,
        onChanged: (v) =>
            setState(() => _recipe = _recipe.copyWith(brightness: v)),
      ),
      _EditSlider(
        key: const Key('editContrast'),
        label: l.editContrast,
        value: _recipe.contrast,
        onChanged: (v) =>
            setState(() => _recipe = _recipe.copyWith(contrast: v)),
      ),
      _EditSlider(
        key: const Key('editSaturation'),
        label: l.editSaturation,
        value: _recipe.saturation,
        onChanged: (v) =>
            setState(() => _recipe = _recipe.copyWith(saturation: v)),
      ),
    ],
  );
}

/// A labelled slider; double-tap the label to put it back to the middle.
class _EditSlider extends StatelessWidget {
  const _EditSlider({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = -1,
    this.max = 1,
    this.divisions = 40,
    this.text,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final double min;
  final double max;
  final int divisions;
  final String? text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 16, end: 8),
    child: Row(
      children: [
        SizedBox(
          width: 96,
          child: GestureDetector(
            onDoubleTap: () => onChanged(0),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            semanticFormatterCallback: (v) =>
                text ?? '${(v / max * 100).round()}',
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(
            text ?? '${(value / max * 100).round()}',
            textAlign: TextAlign.end,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ),
      ],
    ),
  );
}

/// The kept part of the edited picture, as large as fits.
class _EditedPainter extends CustomPainter {
  _EditedPainter(this.image, this.recipe);

  final ui.Image image;
  final EditRecipe recipe;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = recipe.frame(
      Size(image.width.toDouble(), image.height.toDouble()),
    );
    final kept = Size(
      recipe.crop.width * frame.width,
      recipe.crop.height * frame.height,
    );
    final fitted = applyBoxFit(BoxFit.contain, kept, size).destination;
    paintEdited(
      canvas,
      image,
      recipe,
      Alignment.center.inscribe(fitted, Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_EditedPainter old) =>
      old.image != image || old.recipe != recipe;
}

/// The whole turned and straightened picture with the crop drawn over it:
/// drag a corner to resize the crop, drag inside it to move it.
class CropBox extends StatefulWidget {
  const CropBox({
    super.key,
    required this.image,
    required this.recipe,
    required this.onCrop,
    this.lock,
  });

  final ui.Image image;
  final EditRecipe recipe;

  /// The crop's width to height in fractions of the frame, when its
  /// shape is held; null: free.
  final double? lock;
  final ValueChanged<Rect> onCrop;

  /// How near a corner a touch must start to grab it, in pixels.
  static const grab = 36.0;

  /// The crop after its [corner] (0 top-left, 1 top-right, 2 bottom-left,
  /// 3 bottom-right) is dragged to [to], both in fractions of the frame.
  /// With [lock], the shape (width to height) is kept.
  static Rect resize(Rect crop, int corner, Offset to, {double? lock}) {
    const min = EditRecipe.minCrop;
    final left = corner.isEven, top = corner < 2;
    // The corner across stays where it is.
    final ax = left ? crop.right : crop.left;
    final ay = top ? crop.bottom : crop.top;
    final roomX = left ? ax : 1 - ax;
    final roomY = top ? ay : 1 - ay;
    var w = ((left ? ax - to.dx : to.dx - ax)).clamp(min, roomX).toDouble();
    var h = ((top ? ay - to.dy : to.dy - ay)).clamp(min, roomY).toDouble();
    if (lock != null) {
      h = w / lock;
      if (h > roomY) {
        h = roomY;
        w = h * lock;
      }
      if (w > roomX) {
        w = roomX;
        h = w / lock;
      }
    }
    return Rect.fromLTWH(left ? ax - w : ax, top ? ay - h : ay, w, h);
  }

  /// The crop moved by [by], kept inside the frame.
  static Rect move(Rect crop, Offset by) {
    final dx = by.dx.clamp(-crop.left, 1 - crop.right).toDouble();
    final dy = by.dy.clamp(-crop.top, 1 - crop.bottom).toDouble();
    return crop.shift(Offset(dx, dy));
  }

  @override
  State<CropBox> createState() => _CropBoxState();
}

class _CropBoxState extends State<CropBox> {
  /// The corner being dragged, or -1 while the whole crop moves; null:
  /// the touch started outside.
  int? _corner;
  Rect _box = Rect.zero;

  Rect _frameBox(Size size) {
    final frame = widget.recipe.frame(
      Size(widget.image.width.toDouble(), widget.image.height.toDouble()),
    );
    final fitted = applyBoxFit(BoxFit.contain, frame, size).destination;
    return Alignment.center.inscribe(fitted, Offset.zero & size);
  }

  Offset _fraction(Offset local) => Offset(
    (local.dx - _box.left) / _box.width,
    (local.dy - _box.top) / _box.height,
  );

  void _start(DragStartDetails d) {
    final crop = widget.recipe.crop;
    final corners = [
      crop.topLeft,
      crop.topRight,
      crop.bottomLeft,
      crop.bottomRight,
    ];
    int? best;
    var bestDistance = CropBox.grab;
    for (var i = 0; i < 4; i++) {
      final at = Offset(
        _box.left + corners[i].dx * _box.width,
        _box.top + corners[i].dy * _box.height,
      );
      final distance = (at - d.localPosition).distance;
      if (distance <= bestDistance) {
        best = i;
        bestDistance = distance;
      }
    }
    _corner = best ?? (crop.contains(_fraction(d.localPosition)) ? -1 : null);
  }

  void _update(DragUpdateDetails d) {
    final corner = _corner;
    if (corner == null) return;
    final crop = widget.recipe.crop;
    widget.onCrop(
      corner == -1
          ? CropBox.move(
              crop,
              Offset(d.delta.dx / _box.width, d.delta.dy / _box.height),
            )
          : CropBox.resize(
              crop,
              corner,
              _fraction(d.localPosition),
              lock: widget.lock,
            ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      _box = _frameBox(constraints.biggest);
      return GestureDetector(
        key: const Key('cropBox'),
        behavior: HitTestBehavior.opaque,
        onPanStart: _start,
        onPanUpdate: _update,
        onPanEnd: (_) => _corner = null,
        child: CustomPaint(
          painter: _CropPainter(
            widget.image,
            widget.recipe,
            _box,
            Theme.of(context).colorScheme.primary,
          ),
          child: const SizedBox.expand(),
        ),
      );
    },
  );
}

class _CropPainter extends CustomPainter {
  _CropPainter(this.image, this.recipe, this.box, this.accent);

  final ui.Image image;
  final EditRecipe recipe;
  final Rect box;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    paintFrame(canvas, image, recipe, box);
    final c = recipe.crop;
    final crop = Rect.fromLTRB(
      box.left + c.left * box.width,
      box.top + c.top * box.height,
      box.left + c.right * box.width,
      box.top + c.bottom * box.height,
    );
    // What is cut away, dimmed.
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(box),
        Path()..addRect(crop),
      ),
      Paint()..color = const Color(0x99000000),
    );
    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRect(crop, line);
    // Thirds, to line things up.
    final thin = Paint()
      ..color = const Color(0x80FFFFFF)
      ..strokeWidth = 0.5;
    for (var i = 1; i < 3; i++) {
      final x = crop.left + crop.width * i / 3;
      final y = crop.top + crop.height * i / 3;
      canvas
        ..drawLine(Offset(x, crop.top), Offset(x, crop.bottom), thin)
        ..drawLine(Offset(crop.left, y), Offset(crop.right, y), thin);
    }
    final dot = Paint()..color = accent;
    final ring = Paint()..color = Colors.white;
    for (final at in [
      crop.topLeft,
      crop.topRight,
      crop.bottomLeft,
      crop.bottomRight,
    ]) {
      canvas
        ..drawCircle(at, 9, ring)
        ..drawCircle(at, 6.5, dot);
    }
  }

  @override
  bool shouldRepaint(_CropPainter old) =>
      old.image != image ||
      old.recipe != recipe ||
      old.box != box ||
      old.accent != accent;
}
