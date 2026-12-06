import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// What the editor does to a photo: turn, straighten, crop, and light.
/// The preview and the saved copy are both drawn from this, by the same
/// code ([paintFrame]), so the copy looks like the preview.
@immutable
class EditRecipe {
  const EditRecipe({
    this.quarterTurns = 0,
    this.straighten = 0,
    this.crop = full,
    this.brightness = 0,
    this.contrast = 0,
    this.saturation = 0,
  });

  static const full = ui.Rect.fromLTRB(0, 0, 1, 1);

  /// The most the straighten slider tilts, in degrees, each way.
  static const maxStraighten = 15.0;

  /// The smallest crop, as a part of the frame's width or height.
  static const minCrop = 0.08;

  /// Quarter turns clockwise, 0 to 3.
  final int quarterTurns;

  /// Tilt in degrees, clockwise, -[maxStraighten] to [maxStraighten].
  final double straighten;

  /// The part kept, in fractions (0 to 1) of the turned and straightened
  /// frame.
  final ui.Rect crop;

  /// Each -1 to 1; 0 changes nothing.
  final double brightness;
  final double contrast;
  final double saturation;

  bool get isIdentity =>
      quarterTurns == 0 &&
      straighten == 0 &&
      crop == full &&
      brightness == 0 &&
      contrast == 0 &&
      saturation == 0;

  EditRecipe copyWith({
    int? quarterTurns,
    double? straighten,
    ui.Rect? crop,
    double? brightness,
    double? contrast,
    double? saturation,
  }) => EditRecipe(
    quarterTurns: quarterTurns ?? this.quarterTurns,
    straighten: straighten ?? this.straighten,
    crop: crop ?? this.crop,
    brightness: brightness ?? this.brightness,
    contrast: contrast ?? this.contrast,
    saturation: saturation ?? this.saturation,
  );

  /// One more quarter turn clockwise; the crop turns with the picture.
  EditRecipe turned() => copyWith(
    quarterTurns: (quarterTurns + 1) % 4,
    crop: ui.Rect.fromLTRB(
      1 - crop.bottom,
      crop.left,
      1 - crop.top,
      crop.right,
    ),
  );

  /// The frame's size for a picture of [source]: turned on its side for
  /// an odd number of quarter turns.
  ui.Size frame(ui.Size source) =>
      quarterTurns.isOdd ? ui.Size(source.height, source.width) : source;

  /// How much the tilted picture is enlarged so it still fills its frame
  /// (no empty corners).
  double coverScale(ui.Size frame) {
    final a = straighten.abs() * math.pi / 180;
    if (a == 0) return 1;
    final ratio = math.max(
      frame.width / frame.height,
      frame.height / frame.width,
    );
    return math.cos(a) + math.sin(a) * ratio;
  }

  /// The saved copy's size in pixels: the kept part at the picture's own
  /// sharpness, made smaller when its longer side would pass [maxSide].
  (int, int) outputSize(ui.Size source, {int maxSide = 4096}) {
    final f = frame(source);
    final s = coverScale(f);
    var w = crop.width * f.width / s;
    var h = crop.height * f.height / s;
    final long = math.max(w, h);
    if (long > maxSide) {
      w = w * maxSide / long;
      h = h * maxSide / long;
    }
    return (math.max(1, w.round()), math.max(1, h.round()));
  }

  /// Light as a colour matrix (4 rows of 5, offsets in 0 to 255): colour
  /// strength first, then contrast around middle grey, then brightness.
  List<double> get colorMatrix {
    final sat = 1 + saturation.clamp(-1.0, 1.0);
    final c = contrast.clamp(-1.0, 1.0);
    final k = c >= 0 ? 1 + c : 1 + c * 0.6;
    final off = 127.5 * (1 - k) + brightness.clamp(-1.0, 1.0) * 90;
    const lr = 0.2126, lg = 0.7152, lb = 0.0722;
    final i = 1 - sat;
    return [
      k * (lr * i + sat), k * lg * i, k * lb * i, 0, off, //
      k * lr * i, k * (lg * i + sat), k * lb * i, 0, off, //
      k * lr * i, k * lg * i, k * (lb * i + sat), 0, off, //
      0, 0, 0, 1, 0, //
    ];
  }

  @override
  bool operator ==(Object other) =>
      other is EditRecipe &&
      other.quarterTurns == quarterTurns &&
      other.straighten == straighten &&
      other.crop == crop &&
      other.brightness == brightness &&
      other.contrast == contrast &&
      other.saturation == saturation;

  @override
  int get hashCode => Object.hash(
    quarterTurns,
    straighten,
    crop,
    brightness,
    contrast,
    saturation,
  );
}

/// Draws the whole turned, straightened and lit frame of [image] into
/// [dest] (which has the frame's shape). The crop is the caller's: it
/// places [dest] so that the kept part lands where it wants it.
void paintFrame(
  ui.Canvas canvas,
  ui.Image image,
  EditRecipe recipe,
  ui.Rect dest,
) {
  final source = ui.Size(image.width.toDouble(), image.height.toDouble());
  final frame = recipe.frame(source);
  final paint = ui.Paint()..filterQuality = ui.FilterQuality.high;
  if (recipe.brightness != 0 ||
      recipe.contrast != 0 ||
      recipe.saturation != 0) {
    paint.colorFilter = ui.ColorFilter.matrix(recipe.colorMatrix);
  }
  canvas
    ..save()
    ..clipRect(dest)
    ..translate(dest.center.dx, dest.center.dy)
    ..scale(dest.width / frame.width * recipe.coverScale(frame))
    ..rotate(recipe.straighten * math.pi / 180)
    ..rotate(recipe.quarterTurns * math.pi / 2)
    ..drawImage(image, ui.Offset(-source.width / 2, -source.height / 2), paint)
    ..restore();
}

/// Draws the kept part of the edited picture into [dest] (which has the
/// crop's shape).
void paintEdited(
  ui.Canvas canvas,
  ui.Image image,
  EditRecipe recipe,
  ui.Rect dest,
) {
  final frame = recipe.frame(
    ui.Size(image.width.toDouble(), image.height.toDouble()),
  );
  final k = dest.width / (recipe.crop.width * frame.width);
  canvas
    ..save()
    ..clipRect(dest)
    ..translate(
      dest.left - recipe.crop.left * frame.width * k,
      dest.top - recipe.crop.top * frame.height * k,
    );
  paintFrame(
    canvas,
    image,
    recipe,
    ui.Rect.fromLTWH(0, 0, frame.width * k, frame.height * k),
  );
  canvas.restore();
}

/// The edited picture as a new image.
Future<ui.Image> renderEdit(
  ui.Image image,
  EditRecipe recipe, {
  int maxSide = 4096,
}) async {
  final (w, h) = recipe.outputSize(
    ui.Size(image.width.toDouble(), image.height.toDouble()),
    maxSide: maxSide,
  );
  final recorder = ui.PictureRecorder();
  final dest = ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
  final canvas = ui.Canvas(recorder, dest)
    ..drawRect(dest, ui.Paint()..color = const ui.Color(0xFF000000));
  paintEdited(canvas, image, recipe, dest);
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(w, h);
  } finally {
    picture.dispose();
  }
}

/// Reads a photo for editing, turned the right way up, its longer side
/// brought down to about [maxSide] when it is larger (so a very large
/// photo doesn't run the phone out of memory).
Future<ui.Image> decodeForEdit(Uint8List bytes, {int maxSide = 4096}) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final descriptor = await ui.ImageDescriptor.encoded(buffer);
  try {
    final long = math.max(descriptor.width, descriptor.height);
    final codec = await descriptor.instantiateCodec(
      targetWidth: long > maxSide
          ? (descriptor.width * maxSide / long).round()
          : null,
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  } finally {
    descriptor.dispose();
    buffer.dispose();
  }
}

/// [image] as a JPEG with nothing hidden in it (no place, no phone
/// details: it is made from the pixels alone).
Future<Uint8List> encodeJpeg(ui.Image image, {int quality = 92}) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (data == null) throw StateError('no pixels');
  return compute(_encode, (
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    image.width,
    image.height,
    quality,
  ));
}

Uint8List _encode((Uint8List, int, int, int) job) {
  final (rgba, width, height, quality) = job;
  final picture = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: rgba.buffer,
    bytesOffset: rgba.offsetInBytes,
    numChannels: 4,
  );
  return img.encodeJpg(picture, quality: quality);
}

/// The file name of an edited copy: "IMG_1234_edited_<time>.jpg".
String editedName(String? original, DateTime now) {
  var base = original ?? 'photo';
  final dot = base.lastIndexOf('.');
  if (dot > 0) base = base.substring(0, dot);
  return '${base}_edited_${now.millisecondsSinceEpoch}.jpg';
}
