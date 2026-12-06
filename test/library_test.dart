import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_trust_core/zero_trust_core.dart';
import 'package:zerotrust_gallery/library/favourites.dart';
import 'package:zerotrust_gallery/library/library_pages.dart';
import 'package:zerotrust_gallery/library/memories.dart';
import 'package:zerotrust_gallery/library/trash.dart';
import 'package:zerotrust_gallery/phone/phone_library.dart';
import 'package:zerotrust_gallery/phone/phone_pages.dart';
import 'package:zerotrust_gallery/viewer/viewer_page.dart';

import 'support/fakes.dart';

/// A phone library that looks at the trash at the moment Android is
/// asked to delete.
class _ListingLibrary extends FakePhoneLibrary {
  _ListingLibrary(List<PhoneMedia> items, File file) : super(items: items) {
    anyFile = file;
  }

  Future<void> Function()? onDelete;
  int? listedAtDelete;

  @override
  Future<Set<String>> delete(List<PhoneMedia> list) async {
    await onDelete?.call();
    return super.delete(list);
  }
}

void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day, 10);

  FakePhoneLibrary library() => FakePhoneLibrary(
    items: [
      phoneMedia('a', today.add(const Duration(hours: 2))),
      phoneMedia('b', today.add(const Duration(hours: 1))),
      phoneMedia('c', today, video: true),
    ],
  )..anyFile = tempPhotoFile();

  /// A container with a trash in [dir] over [lib], at [clock].
  ProviderContainer container(
    FakePhoneLibrary lib,
    Directory dir, {
    DateTime Function()? clock,
  }) {
    final c = ProviderContainer(
      overrides: [
        phoneLibraryProvider.overrideWithValue(lib),
        trashDirProvider.overrideWithValue(() async => dir),
        ztPreferencesStoreProvider.overrideWithValue(
          InMemoryPreferencesStore(),
        ),
        if (clock != null) trashClockProvider.overrideWithValue(clock),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  group('favourites', () {
    test('are kept between starts', () async {
      final store = InMemoryPreferencesStore();
      ProviderContainer open() {
        final c = ProviderContainer(
          overrides: [ztPreferencesStoreProvider.overrideWithValue(store)],
        );
        addTearDown(c.dispose);
        return c;
      }

      final first = open();
      expect(await first.read(favouritesProvider.notifier).toggle('a'), isTrue);
      await first.read(favouritesProvider.notifier).setAll([
        'b',
        'c',
      ], favourite: true);
      expect(
        await first.read(favouritesProvider.notifier).toggle('b'),
        isFalse,
      );
      expect(first.read(favouritesProvider), {'a', 'c'});

      final second = open();
      // Loads on first use; a change waits for it.
      await second.read(favouritesProvider.notifier).forget(['c']);
      expect(second.read(favouritesProvider), {'a'});
    });
  });

  group('trash', () {
    test('keeps a copy, with what is needed to put it back', () async {
      final lib = library();
      final dir = tempTrashDir();
      final c = container(lib, dir);
      await c.read(favouritesProvider.notifier).toggle('a');

      final result = await c.read(trashProvider.notifier).moveToTrash([
        lib.items[0],
        lib.items[2],
      ]);
      expect(result.moved, {'a', 'c'});
      expect(result.failed, 0);
      expect(lib.deleted, ['a', 'c']);
      // Gone from the phone: no favourite any more.
      expect(c.read(favouritesProvider), isEmpty);

      final items = c.read(trashProvider).value!;
      expect(items.map((i) => i.name), ['IMG_a.jpg', 'VID_c.mp4']);
      expect(items.last.isVideo, isTrue);
      expect(items.first.size, testJpeg.length);
      final store = await c.read(trashProvider.notifier).store();
      expect(store.fileOf(items.first).readAsBytesSync(), testJpeg);
      expect(store.fileOf(items.first).path, endsWith('.jpg'));
      expect(store.fileOf(items.last).path, endsWith('.mp4'));
      expect(store.thumbOf(items.first).existsSync(), isTrue);

      // A new start reads the same trash.
      final again = container(lib, dir);
      expect((await again.read(trashProvider.future)).length, 2);
    });

    test('a "no" to Android\'s question leaves everything as it was', () async {
      final lib = library()..refuseDelete = true;
      final dir = tempTrashDir();
      final c = container(lib, dir);
      final result = await c.read(trashProvider.notifier).moveToTrash([
        lib.items[0],
      ]);
      expect(result.moved, isEmpty);
      expect(lib.items, hasLength(3));
      expect(c.read(trashProvider).value, isEmpty);
      expect(
        dir.listSync().whereType<File>().where(
          (f) => !f.path.endsWith('index.json'),
        ),
        isEmpty,
      );
    });

    test('the copies are listed before anything leaves the phone', () async {
      final lib = _ListingLibrary([phoneMedia('a', today)], tempPhotoFile());
      final dir = tempTrashDir();
      final c = container(lib, dir);
      lib.onDelete = () async {
        // What a start right now would find: the copy, kept.
        final other = container(lib, dir);
        lib.listedAtDelete = (await other.read(trashProvider.future)).length;
      };
      await c.read(trashProvider.notifier).moveToTrash([lib.items.single]);
      expect(lib.listedAtDelete, 1);
      expect(c.read(trashProvider).value, hasLength(1));
    });

    test('an unreadable photo stays on the phone', () async {
      final lib = library()..anyFile = null;
      final c = container(lib, tempTrashDir());
      final result = await c.read(trashProvider.notifier).moveToTrash([
        lib.items[0],
      ]);
      expect(result.moved, isEmpty);
      expect(result.failed, 1);
      expect(lib.deleted, isEmpty);
    });

    test('restore puts it back where it was and takes it out', () async {
      final lib = library();
      final c = container(lib, tempTrashDir());
      await c.read(trashProvider.notifier).moveToTrash([lib.items[1]]);
      final item = c.read(trashProvider).value!.single;
      final store = await c.read(trashProvider.notifier).store();
      final file = store.fileOf(item);

      expect(await c.read(trashProvider.notifier).restore([item]), 0);
      expect(lib.restored, [('IMG_b.jpg', 'DCIM/Camera/')]);
      expect(c.read(trashProvider).value, isEmpty);
      expect(file.existsSync(), isFalse);
    });

    test('a failed restore keeps it in the trash', () async {
      final lib = library();
      final c = container(lib, tempTrashDir());
      await c.read(trashProvider.notifier).moveToTrash([lib.items[1]]);
      lib.restoreFails = true;
      final item = c.read(trashProvider).value!.single;
      expect(await c.read(trashProvider.notifier).restore([item]), 1);
      expect(c.read(trashProvider).value, hasLength(1));
    });

    test('after 30 days it is deleted for good', () async {
      final lib = library();
      final dir = tempTrashDir();
      var clock = DateTime(2026, 3, 1, 12);
      final c = container(lib, dir, clock: () => clock);
      await c.read(trashProvider.notifier).moveToTrash([lib.items[0]]);
      final item = c.read(trashProvider).value!.single;
      expect(item.daysLeft(clock), 30);
      expect(item.daysLeft(clock.add(const Duration(days: 29, hours: 1))), 1);
      expect(item.daysLeft(clock.add(const Duration(days: 30))), 0);

      clock = DateTime(2026, 3, 30, 12);
      final early = container(lib, dir, clock: () => clock);
      expect(await early.read(trashProvider.future), hasLength(1));

      clock = DateTime(2026, 3, 31, 12);
      final late = container(lib, dir, clock: () => clock);
      expect(await late.read(trashProvider.future), isEmpty);
      expect(
        dir.listSync().whereType<File>().where(
          (f) => !f.path.endsWith('index.json'),
        ),
        isEmpty,
      );
    });

    test('files nothing lists are tidied away', () async {
      final dir = tempTrashDir();
      File('${dir.path}/123_0.jpg').writeAsBytesSync(testJpeg);
      final c = container(library(), dir);
      await c.read(trashProvider.future);
      expect(dir.listSync(), isEmpty);
    });

    test('empty deletes everything', () async {
      final lib = library();
      final dir = tempTrashDir();
      final c = container(lib, dir);
      await c.read(trashProvider.notifier).moveToTrash(lib.items.toList());
      await c.read(trashProvider.notifier).empty();
      expect(c.read(trashProvider).value, isEmpty);
      expect(
        dir.listSync().whereType<File>().where(
          (f) => !f.path.endsWith('index.json'),
        ),
        isEmpty,
      );
    });
  });

  test('a restored file goes to its old folder only where Android '
      'lets apps write', () {
    String to(String? path, {bool video = false}) =>
        MediaStoreLibrary.restoreFolder(path, isVideo: video);
    expect(to('DCIM/Camera/'), 'DCIM/Camera');
    expect(to('Pictures/Screenshots/'), 'Pictures/Screenshots');
    expect(to('Download/'), 'Pictures/ZT Gallery');
    expect(to('Movies/Clips/'), 'Pictures/ZT Gallery');
    expect(to('Movies/Clips/', video: true), 'Movies/Clips');
    expect(to(null, video: true), 'Movies/ZT Gallery');
    expect(to('DCIM/../../x'), 'Pictures/ZT Gallery');
  });

  group('memories', () {
    final day = DateTime(2026, 12, 6, 9);
    final items = [
      phoneMedia('now', DateTime(2026, 12, 6, 8)),
      phoneMedia('y1', DateTime(2025, 12, 6, 18)),
      phoneMedia('y1b', DateTime(2025, 12, 6, 7)),
      phoneMedia('y3', DateTime(2023, 12, 6, 12)),
      phoneMedia('other', DateTime(2025, 12, 7, 12)),
    ];

    test('today\'s date in earlier years, nearest year first', () {
      expect(onThisDay(items, day).map((m) => m.id), ['y1', 'y1b', 'y3']);
      final years = memoriesByYearsAgo(items, day);
      expect(years.keys, [1, 3]);
      expect(years[1]!.map((m) => m.id), ['y1', 'y1b']);
    });

    testWidgets('strip above the photos opens the day\'s photos', (
      tester,
    ) async {
      await tester.pumpWidget(
        testApp(
          home: Scaffold(
            body: MemoriesStrip(items: items, now: day),
          ),
          library: FakePhoneLibrary(items: items),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('On this day'), findsOneWidget);
      expect(find.text('1 year ago'), findsOneWidget);
      expect(find.text('3 years ago'), findsOneWidget);
      // The title sits above its tiles.
      final title = tester.getRect(find.text('On this day'));
      final tile = tester.getRect(find.byKey(const ValueKey('memory_1')));
      expect(title.bottom, lessThanOrEqualTo(tile.top));

      await tester.tap(find.byKey(const ValueKey('memory_3')));
      await tester.pumpAndSettle();
      expect(find.byType(MemoriesPage), findsOneWidget);
      expect(find.byKey(const ValueKey('tile_y1')), findsOneWidget);
      expect(find.byKey(const ValueKey('tile_y3')), findsOneWidget);
      expect(find.byKey(const ValueKey('tile_other')), findsNothing);
    });

    testWidgets('no strip on a day without memories', (tester) async {
      await tester.pumpWidget(
        testApp(
          home: Scaffold(
            body: MemoriesStrip(items: items, now: DateTime(2026, 5, 1)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('On this day'), findsNothing);
    });
  });

  group('screens', () {
    testWidgets('the heart in the viewer marks a favourite; it shows on '
        'the grid and under Favourites', (tester) async {
      final lib = library();
      await tester.pumpWidget(testApp(home: const PhotosPage(), library: lib));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('favouriteBadge')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('tile_b')));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Add to favourites'), findsOneWidget);
      await tester.tap(find.byKey(const Key('viewerFavourite')));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove from favourites'), findsOneWidget);
      // The buttons sit in one row at the bottom, the heart first.
      final heart = tester.getRect(find.byKey(const Key('viewerFavourite')));
      final edit = tester.getRect(find.byKey(const Key('viewerEdit')));
      final bin = tester.getRect(find.byKey(const Key('viewerDelete')));
      expect(heart.center.dy, edit.center.dy);
      expect(heart.left, lessThan(edit.left));
      expect(edit.left, lessThan(bin.left));
      expect(heart.top, greaterThan(400));

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('favouriteBadge')), findsOneWidget);
      // The heart sits inside its photo.
      final badge = tester.getRect(find.byKey(const Key('favouriteBadge')));
      final tile = tester.getRect(find.byKey(const ValueKey('tile_b')));
      expect(tile.contains(badge.center), isTrue);
    });

    testWidgets('Favourites lists only favourites; selection can remove '
        'them', (tester) async {
      final lib = library();
      await tester.pumpWidget(
        testApp(
          home: const FoldersPage(extra: [LibraryShortcuts()]),
          library: lib,
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(FoldersPage)),
      );
      await container.read(favouritesProvider.notifier).setAll([
        'a',
        'c',
      ], favourite: true);
      await tester.pumpAndSettle();
      // Favourites and Trash side by side, above the folders.
      final fav = tester.getRect(find.byKey(const Key('openFavourites')));
      final trash = tester.getRect(find.byKey(const Key('openTrash')));
      expect(fav.center.dy, trash.center.dy);
      expect(fav.right, lessThanOrEqualTo(trash.left));
      expect(fav.bottom, lessThan(tester.getRect(find.text('Camera')).top));
      expect(find.text('2 items'), findsOneWidget);

      await tester.tap(find.byKey(const Key('openFavourites')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tile_a')), findsOneWidget);
      expect(find.byKey(const ValueKey('tile_c')), findsOneWidget);
      expect(find.byKey(const ValueKey('tile_b')), findsNothing);

      await tester.longPress(find.byKey(const ValueKey('tile_a')));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove from favourites'), findsOneWidget);
      await tester.tap(find.byKey(const Key('selectionFavourite')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tile_a')), findsNothing);
      expect(find.byKey(const ValueKey('tile_c')), findsOneWidget);
    });

    testWidgets('no favourites yet: says how to add one', (tester) async {
      await tester.pumpWidget(
        testApp(home: const FavouritesPage(), library: library()),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('No favourites yet'), findsOneWidget);
    });

    testWidgets('the trash: days left, restore, delete forever, empty', (
      tester,
    ) async {
      final lib = library();
      final dir = tempTrashDir();
      await tester.pumpWidget(
        testApp(home: const TrashPage(), library: lib, trashDir: dir),
      );
      Future<void> settle() => settleFiles(tester);

      await settle();
      expect(find.text('The trash is empty'), findsOneWidget);
      expect(find.byKey(const Key('emptyTrash')), findsNothing);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(TrashPage)),
      );
      await tester.runAsync(
        () => container
            .read(trashProvider.notifier)
            .moveToTrash(lib.items.toList()),
      );
      await settle();
      expect(find.text('30 days left'), findsNWidgets(3));
      expect(find.byKey(const Key('emptyTrash')), findsOneWidget);
      final items = container.read(trashProvider).value!;

      // Long-press selects; Restore puts it back.
      await tester.longPress(find.byKey(ValueKey('trash_${items[0].id}')));
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
      await tester.tap(find.byKey(const Key('trashRestore')));
      await settle();
      expect(lib.restored.single.$1, 'IMG_a.jpg');
      expect(find.text('Put back on the phone'), findsOneWidget);
      expect(find.text('30 days left'), findsNWidgets(2));

      // Delete forever asks first.
      await tester.longPress(find.byKey(ValueKey('trash_${items[1].id}')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('trashDeleteForever')));
      await tester.pumpAndSettle();
      expect(find.text('Delete forever?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirmDeleteForever')));
      await settle();
      expect(find.text('30 days left'), findsOneWidget);
      expect(lib.restored, hasLength(1));

      // Empty trash asks too.
      await tester.tap(find.byKey(const Key('emptyTrash')));
      await tester.pumpAndSettle();
      expect(find.textContaining("can't be undone"), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirmDeleteForever')));
      await settle();
      expect(find.text('The trash is empty'), findsOneWidget);
    });

    testWidgets('a trashed photo opens with Restore and Delete forever', (
      tester,
    ) async {
      final lib = library();
      await tester.pumpWidget(
        testApp(
          home: const TrashPage(),
          library: lib,
          trashDir: tempTrashDir(),
        ),
      );
      Future<void> settle() => settleFiles(tester);

      await settle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TrashPage)),
      );
      await tester.runAsync(
        () =>
            container.read(trashProvider.notifier).moveToTrash([lib.items[0]]),
      );
      await settle();
      final item = container.read(trashProvider).value!.single;
      await tester.tap(find.byKey(ValueKey('trash_${item.id}')));
      await settle();
      expect(find.byType(ViewerPage), findsOneWidget);
      expect(find.byKey(const Key('viewerRestore')), findsOneWidget);
      expect(find.byKey(const Key('viewerDeleteForever')), findsOneWidget);
      expect(find.byKey(const Key('viewerFavourite')), findsNothing);

      await tester.tap(find.byKey(const Key('viewerRestore')));
      await settle();
      // The only one went back: the viewer closes on an empty trash.
      expect(find.byType(ViewerPage), findsNothing);
      expect(find.text('The trash is empty'), findsOneWidget);
      expect(lib.restored.single.$1, 'IMG_a.jpg');
    });

    testWidgets('Hebrew: favourites and trash, right to left', (tester) async {
      await tester.pumpWidget(
        testApp(
          home: const FoldersPage(extra: [LibraryShortcuts()]),
          library: library(),
          locale: hebrew,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('מועדפים'), findsOneWidget);
      expect(find.text('אשפה'), findsOneWidget);
      final fav = tester.getRect(find.byKey(const Key('openFavourites')));
      final trash = tester.getRect(find.byKey(const Key('openTrash')));
      expect(fav.left, greaterThan(trash.left));
    });
  });
}
