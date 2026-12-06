import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:zerotrust_gallery/editor/edit_recipe.dart';
import 'package:zerotrust_gallery/editor/editor_page.dart';
import 'package:zerotrust_gallery/phone/phone_pages.dart';

import 'support/fakes.dart';

/// A 40 x 20 picture: the left half red, the right half blue.
Uint8List redBlue() {
  final picture = img.Image(width: 40, height: 20);
  for (var y = 0; y < 20; y++) {
    for (var x = 0; x < 40; x++) {
      picture.setPixelRgb(x, y, x < 20 ? 255 : 0, 0, x < 20 ? 0 : 255);
    }
  }
  return Uint8List.fromList(img.encodePng(picture));
}

Future<(int, int, int)> pixel(ui.Image image, int x, int y) async {
  final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  final at = (y * image.width + x) * 4;
  return (data.getUint8(at), data.getUint8(at + 1), data.getUint8(at + 2));
}

void main() {
  group('recipe', () {
    test('nothing changed is the picture as it is', () {
      const r = EditRecipe();
      expect(r.isIdentity, isTrue);
      expect(r.outputSize(const Size(4000, 3000)), (4000, 3000));
      expect(r.coverScale(const Size(4000, 3000)), 1);
      expect(r.copyWith(brightness: 0.1).isIdentity, isFalse);
    });

    test('a very large photo is saved at most 4096 on its longer side', () {
      expect(const EditRecipe().outputSize(const Size(8160, 6120)), (
        4096,
        3072,
      ));
    });

    test('a quarter turn swaps the sides and carries the crop along', () {
      const r = EditRecipe(crop: Rect.fromLTRB(0, 0, 0.5, 0.25));
      final turned = r.turned();
      expect(turned.quarterTurns, 1);
      // The top-left corner goes to the top-right.
      expect(turned.crop, const Rect.fromLTRB(0.75, 0, 1, 0.5));
      expect(turned.frame(const Size(40, 20)), const Size(20, 40));
      // Four turns bring everything back.
      expect(turned.turned().turned().turned().crop, r.crop);
      expect(turned.turned().turned().turned().quarterTurns, 0);
    });

    test('straightening enlarges just enough to leave no empty corners', () {
      const r = EditRecipe(straighten: 10);
      final s = r.coverScale(const Size(4000, 3000));
      expect(s, closeTo(1.2164, 0.001));
      // Tilting the other way needs the same.
      expect(
        const EditRecipe(straighten: -10).coverScale(const Size(3000, 4000)),
        closeTo(s, 1e-9),
      );
      // The saved copy keeps the picture's own sharpness: fewer pixels.
      final (w, h) = r.outputSize(const Size(4000, 3000));
      expect(w, (4000 / s).round());
      expect(h, (3000 / s).round());
    });

    test('light: the middle changes nothing; grey stays grey', () {
      expect(const EditRecipe().colorMatrix, [
        1, 0, 0, 0, 0, //
        0, 1, 0, 0, 0, //
        0, 0, 1, 0, 0, //
        0, 0, 0, 1, 0, //
      ]);
      // Without colour, every channel becomes the same grey.
      final m = const EditRecipe(saturation: -1).colorMatrix;
      expect(m.sublist(0, 3), m.sublist(5, 8));
      expect(m[0] + m[1] + m[2], closeTo(1, 1e-9));
    });
  });

  group('crop box', () {
    const whole = EditRecipe.full;

    test('a corner drag resizes, the corner across stays', () {
      final r = CropBox.resize(whole, 0, const Offset(0.2, 0.3));
      expect(r, rectMoreOrLessEquals(const Rect.fromLTRB(0.2, 0.3, 1, 1)));
      final back = CropBox.resize(r, 3, const Offset(0.7, 0.9));
      expect(back.left, closeTo(0.2, 1e-9));
      expect(back.top, closeTo(0.3, 1e-9));
      expect(back.right, closeTo(0.7, 1e-9));
      expect(back.bottom, closeTo(0.9, 1e-9));
    });

    test('never smaller than the smallest crop, never outside', () {
      final tiny = CropBox.resize(whole, 3, const Offset(0.001, 0.001));
      expect(tiny.width, EditRecipe.minCrop);
      expect(tiny.height, EditRecipe.minCrop);
      final out = CropBox.resize(tiny, 3, const Offset(3, 3));
      expect(out, whole);
    });

    test('a held shape stays that shape', () {
      // Width to height, in fractions of the frame: 0.5.
      const start = Rect.fromLTRB(0.25, 0, 0.75, 1);
      final r = CropBox.resize(start, 3, const Offset(0.55, 0.2), lock: 0.5);
      expect(r.width / r.height, closeTo(0.5, 1e-9));
      expect(r.left, 0.25);
      expect(r.top, 0);
      // Pulled far out: as large as fits, still the shape.
      final big = CropBox.resize(start, 3, const Offset(5, 5), lock: 0.5);
      expect(big.width / big.height, closeTo(0.5, 1e-9));
      expect(big.bottom, lessThanOrEqualTo(1));
      expect(big.right, lessThanOrEqualTo(1));
    });

    test('moving stops at the edges', () {
      const start = Rect.fromLTRB(0.2, 0.2, 0.6, 0.6);
      expect(
        CropBox.move(start, const Offset(0.1, -0.1)),
        rectMoreOrLessEquals(const Rect.fromLTRB(0.3, 0.1, 0.7, 0.5)),
      );
      final edge = CropBox.move(start, const Offset(2, 2));
      expect(edge.right, 1);
      expect(edge.bottom, 1);
      expect(edge.width, closeTo(0.4, 1e-9));
    });
  });

  group('rendering', () {
    testWidgets('crop keeps the chosen part', (tester) async {
      await tester.runAsync(() async {
        final source = await decodeForEdit(redBlue());
        expect((source.width, source.height), (40, 20));
        final left = await renderEdit(
          source,
          const EditRecipe(crop: Rect.fromLTRB(0, 0, 0.5, 1)),
        );
        expect((left.width, left.height), (20, 20));
        expect(await pixel(left, 10, 10), (255, 0, 0));
        final right = await renderEdit(
          source,
          const EditRecipe(crop: Rect.fromLTRB(0.5, 0.5, 1, 1)),
        );
        expect((right.width, right.height), (20, 10));
        expect(await pixel(right, 10, 5), (0, 0, 255));
      });
    });

    testWidgets('a turn clockwise brings the left side to the top', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final source = await decodeForEdit(redBlue());
        final turned = await renderEdit(source, const EditRecipe().turned());
        expect((turned.width, turned.height), (20, 40));
        expect(await pixel(turned, 10, 8), (255, 0, 0));
        expect(await pixel(turned, 10, 32), (0, 0, 255));
      });
    });

    testWidgets('light changes the colours as the matrix says', (tester) async {
      await tester.runAsync(() async {
        final source = await decodeForEdit(redBlue());
        final grey = await renderEdit(source, const EditRecipe(saturation: -1));
        final (r, g, b) = await pixel(grey, 5, 5);
        expect(r, g);
        expect(g, b);
        expect(r, closeTo(54, 2)); // red's share of brightness
        final bright = await renderEdit(
          source,
          const EditRecipe(brightness: 1),
        );
        final (_, g2, _) = await pixel(bright, 5, 5);
        expect(g2, closeTo(90, 2));
      });
    });

    testWidgets('the copy is a plain JPEG of the same size', (tester) async {
      await tester.runAsync(() async {
        final source = await decodeForEdit(redBlue());
        final jpeg = await encodeJpeg(source);
        final back = img.decodeJpg(jpeg)!;
        expect((back.width, back.height), (40, 20));
        expect(back.exif.isEmpty, isTrue);
        expect(back.getPixel(5, 10).r, greaterThan(200));
        expect(back.getPixel(35, 10).b, greaterThan(200));
      });
    });

    test('an edited copy is named after the original', () {
      final at = DateTime.fromMillisecondsSinceEpoch(1700000000000);
      expect(editedName('IMG_1.HEIC', at), 'IMG_1_edited_1700000000000.jpg');
      expect(editedName(null, at), 'photo_edited_1700000000000.jpg');
    });
  });

  group('screen', () {
    final day = DateTime(2026, 5, 4, 10);

    testWidgets('Edit in the viewer: turn, then Save copy makes a new '
        'photo and leaves the original', (tester) async {
      final lib = FakePhoneLibrary(
        items: [phoneMedia('a', day), phoneMedia('v', day, video: true)],
      );
      await tester.pumpWidget(testApp(home: const PhotosPage(), library: lib));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tile_a')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('viewerEdit')));
      await settleFiles(tester);
      expect(find.byType(EditorPage), findsOneWidget);

      // Nothing changed yet: nothing to save.
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('editSave')))
            .onPressed,
        isNull,
      );
      expect(find.byKey(const Key('editReset')), findsNothing);

      // The picture above, the controls below it.
      final box = tester.getRect(find.byKey(const Key('cropBox')));
      final rotate = tester.getRect(find.byKey(const Key('editRotate')));
      final slider = tester.getRect(find.byKey(const Key('editStraighten')));
      expect(box.bottom, lessThanOrEqualTo(rotate.top));
      expect(rotate.bottom, lessThanOrEqualTo(slider.top));
      expect(slider.width, greaterThan(600));

      await tester.tap(find.byKey(const Key('editRotate')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('editReset')), findsOneWidget);
      await tester.tap(find.byKey(const Key('editSave')));
      await settleFiles(tester);

      expect(find.byType(EditorPage), findsNothing);
      expect(lib.savedNames.single, startsWith('IMG_a_edited_'));
      expect(lib.savedNames.single, endsWith('.jpg'));
      // The fake's photo is 8 x 8; turned it is still 8 x 8, and a JPEG.
      final saved = img.decodeJpg(lib.savedBytes.single)!;
      expect((saved.width, saved.height), (8, 8));
      expect(lib.deleted, isEmpty);
      expect(find.textContaining('Saved as a new photo'), findsOneWidget);
    });

    testWidgets('Light: three sliders; Reset puts everything back', (
      tester,
    ) async {
      final lib = FakePhoneLibrary(items: [phoneMedia('a', day)]);
      await tester.pumpWidget(
        testApp(
          home: EditorPage(media: lib.items.single),
          library: lib,
        ),
      );
      await settleFiles(tester);
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cropBox')), findsNothing);
      expect(find.byKey(const Key('editPreview')), findsOneWidget);
      final b = tester.getRect(find.byKey(const Key('editBrightness')));
      final c = tester.getRect(find.byKey(const Key('editContrast')));
      final s = tester.getRect(find.byKey(const Key('editSaturation')));
      expect(b.bottom, lessThanOrEqualTo(c.top));
      expect(c.bottom, lessThanOrEqualTo(s.top));
      expect(find.text('Brightness'), findsOneWidget);
      expect(find.text('Colour'), findsOneWidget);

      await tester.drag(
        find.descendant(
          of: find.byKey(const Key('editBrightness')),
          matching: find.byType(Slider),
        ),
        const Offset(120, 0),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('editSave')))
            .onPressed,
        isNotNull,
      );
      await tester.tap(find.byKey(const Key('editReset')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('editSave')))
            .onPressed,
        isNull,
      );
    });

    testWidgets('dragging a corner of the crop makes it smaller', (
      tester,
    ) async {
      final lib = FakePhoneLibrary(items: [phoneMedia('a', day)]);
      await tester.pumpWidget(
        testApp(
          home: EditorPage(media: lib.items.single),
          library: lib,
        ),
      );
      await settleFiles(tester);
      final box = tester.getRect(find.byKey(const Key('cropBox')));
      // The 8 x 8 photo sits as a square in the middle of the box.
      final side = box.shortestSide;
      final corner = box.center - Offset(side / 2, side / 2);
      await tester.dragFrom(corner + const Offset(4, 4), const Offset(80, 60));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('editSave')))
            .onPressed,
        isNotNull,
      );
      final crop = tester.widget<CropBox>(find.byType(CropBox)).recipe.crop;
      expect(crop.left, greaterThan(0.1));
      expect(crop.top, greaterThan(0.05));
      expect(crop.right, 1);
      expect(crop.bottom, 1);

      // Square holds the shape.
      await tester.tap(find.byKey(const ValueKey('shape_square')));
      await tester.pumpAndSettle();
      final square = tester.widget<CropBox>(find.byType(CropBox));
      expect(square.lock, 1);
      expect(square.recipe.crop, EditRecipe.full);
    });

    testWidgets('a video has no Edit', (tester) async {
      final lib = FakePhoneLibrary(items: [phoneMedia('v', day, video: true)]);
      await tester.pumpWidget(testApp(home: const PhotosPage(), library: lib));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tile_v')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('viewerEdit')), findsNothing);
      expect(find.byKey(const Key('viewerFavourite')), findsOneWidget);
    });

    testWidgets('Hebrew: the editor right to left', (tester) async {
      final lib = FakePhoneLibrary(items: [phoneMedia('a', day)]);
      await tester.pumpWidget(
        testApp(
          home: EditorPage(media: lib.items.single),
          library: lib,
          locale: hebrew,
        ),
      );
      await settleFiles(tester);
      expect(find.text('עריכה'), findsOneWidget);
      expect(find.text('שמירת עותק'), findsOneWidget);
      expect(find.text('יישור'), findsOneWidget);
      // The label on the right of its slider.
      final label = tester.getRect(find.text('יישור'));
      final slider = tester.getRect(
        find.descendant(
          of: find.byKey(const Key('editStraighten')),
          matching: find.byType(Slider),
        ),
      );
      expect(label.left, greaterThan(slider.right - 1));
    });
  });
}
