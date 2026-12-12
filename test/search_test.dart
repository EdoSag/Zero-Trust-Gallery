import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerotrust_gallery/library/favourites.dart';
import 'package:zerotrust_gallery/phone/phone_library.dart';
import 'package:zerotrust_gallery/phone/phone_pages.dart';
import 'package:zerotrust_gallery/search/photo_search.dart';
import 'package:zerotrust_gallery/search/search_page.dart';
import 'package:zerotrust_gallery/viewer/viewer_page.dart';

import 'support/fakes.dart';

void main() {
  final now = DateTime(2026, 12, 6, 15);
  final items = [
    phoneMedia('today', DateTime(2026, 12, 6, 9)),
    phoneMedia('yesterday', DateTime(2026, 12, 5, 9), folder: 'Screenshots'),
    phoneMedia('aug24', DateTime(2024, 8, 21, 12)),
    phoneMedia('aug24v', DateTime(2024, 8, 3, 12), video: true),
    phoneMedia('nov23', DateTime(2023, 11, 21, 12), folder: 'WhatsApp Images'),
    phoneMedia('mar23', DateTime(2023, 3, 2, 12), folder: 'Screenshots'),
  ];

  List<String> find_(
    String query, {
    Set<String> favourites = const {},
    DateTime? from,
    DateTime? to,
    String? Function(PhoneMedia)? placeOf,
  }) => PhotoSearch(
    favourites: favourites,
    now: now,
    placeOf: placeOf,
  ).run(items, query, from: from, to: to).map((m) => m.id).toList();

  group('search', () {
    test('a year', () {
      expect(find_('2024'), ['aug24', 'aug24v']);
      expect(find_('2019'), isEmpty);
    });

    test('a month, in English (short or whole) and in Hebrew', () {
      expect(find_('august'), ['aug24', 'aug24v']);
      expect(find_('Aug'), ['aug24', 'aug24v']);
      expect(find_('אוגוסט'), ['aug24', 'aug24v']);
      expect(find_('באוגוסט'), ['aug24', 'aug24v']);
      expect(find_('מרץ'), ['mar23']);
      expect(find_('מרס'), ['mar23']);
      expect(PhotoSearch.month('au'), isNull);
      expect(PhotoSearch.month('dec'), 12);
    });

    test('a month with a year, and with a day', () {
      expect(find_('august 2024'), ['aug24', 'aug24v']);
      expect(find_('august 2023'), isEmpty);
      expect(find_('21 nov'), ['nov23']);
      expect(find_('21 בנובמבר 2023'), ['nov23']);
      expect(find_('3 aug 2024'), ['aug24v']);
    });

    test('today and yesterday', () {
      expect(find_('today'), ['today']);
      expect(find_('היום'), ['today']);
      expect(find_('yesterday'), ['yesterday']);
      expect(find_('אתמול'), ['yesterday']);
    });

    test('an album (the folder), any case, part of the name', () {
      expect(find_('screenshots'), ['yesterday', 'mar23']);
      expect(find_('SCREEN'), ['yesterday', 'mar23']);
      expect(find_('whatsapp images'), ['nov23']);
      expect(find_('screenshots 2023'), ['mar23']);
    });

    test('a file name', () {
      expect(find_('img_nov'), ['nov23']);
      expect(find_('VID_'), ['aug24v']);
    });

    test('videos, photos and favourites', () {
      expect(find_('videos'), ['aug24v']);
      expect(find_('סרטונים'), ['aug24v']);
      expect(find_('photos 2024'), ['aug24']);
      expect(find_('favourites', favourites: {'nov23', 'x'}), ['nov23']);
      expect(find_('favorites', favourites: {'nov23'}), ['nov23']);
    });

    test('between two days, both included', () {
      expect(
        find_('', from: DateTime(2023, 11, 21), to: DateTime(2024, 8, 3)),
        ['aug24v', 'nov23'],
      );
      expect(
        find_('videos', from: DateTime(2023, 11, 21), to: DateTime(2024, 8, 3)),
        ['aug24v'],
      );
    });

    test('a place, when places are known', () {
      String? place(PhoneMedia m) => m.id == 'aug24' ? 'Haifa, Israel' : null;
      expect(find_('haifa', placeOf: place), ['aug24']);
      expect(find_('israel 2024', placeOf: place), ['aug24']);
      expect(find_('haifa'), isEmpty);
    });

    test('suggestions: the years and the fullest folders', () {
      expect(PhotoSearch.years(items), [2026, 2024, 2023]);
      expect(PhotoSearch.top(items, (m) => m.folder), [
        'Camera',
        'Screenshots',
        'WhatsApp Images',
      ]);
    });
  });

  group('screen', () {
    testWidgets('the magnifier opens search; suggestions fill the field', (
      tester,
    ) async {
      await tester.pumpWidget(
        testApp(
          home: const PhotosPage(),
          library: FakePhoneLibrary(items: items),
        ),
      );
      await tester.pumpAndSettle();
      // The magnifier sits in the bar, before Settings.
      final search = tester.getRect(find.byKey(const Key('openSearch')));
      expect(search.top, lessThan(80));
      expect(search.left, greaterThan(600));
      await tester.tap(find.byKey(const Key('openSearch')));
      await tester.pumpAndSettle();
      expect(find.byType(SearchPage), findsOneWidget);

      // Years, then albums, one under the other.
      final years = tester.getRect(find.text('Years'));
      final albums = tester.getRect(find.text('Albums'));
      expect(years.bottom, lessThan(albums.top));
      expect(find.byKey(const ValueKey('suggest_2024')), findsOneWidget);
      expect(find.byKey(const ValueKey('suggest_Screenshots')), findsOneWidget);
      expect(find.byKey(const ValueKey('suggest_videos')), findsOneWidget);
      // No favourites yet: no chip for them.
      expect(find.byKey(const ValueKey('suggest_favourites')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('suggest_2024')));
      await tester.pumpAndSettle();
      expect(find.text('2 found'), findsOneWidget);
      expect(find.byKey(const ValueKey('tile_aug24')), findsOneWidget);
      expect(find.byKey(const ValueKey('tile_aug24v')), findsOneWidget);
      expect(find.byKey(const ValueKey('tile_today')), findsNothing);
      // The count sits above the photos.
      expect(
        tester.getRect(find.byKey(const Key('searchFound'))).bottom,
        lessThan(tester.getRect(find.byKey(const ValueKey('tile_aug24'))).top),
      );

      // Typing narrows it; clearing brings the suggestions back.
      await tester.enterText(
        find.byKey(const Key('searchField')),
        '2024 videos',
      );
      await tester.pumpAndSettle();
      expect(find.text('1 found'), findsOneWidget);
      expect(find.byKey(const ValueKey('tile_aug24')), findsNothing);
      await tester.tap(find.byKey(const Key('searchClear')));
      await tester.pumpAndSettle();
      expect(find.text('Years'), findsOneWidget);
    });

    testWidgets('nothing found says what to try; a result opens in the '
        'viewer and can be selected', (tester) async {
      await tester.pumpWidget(
        testApp(
          home: SearchPage(now: now),
          library: FakePhoneLibrary(items: items),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('searchField')), 'zebra');
      await tester.pumpAndSettle();
      expect(find.textContaining('Nothing found'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('searchField')), 'nov');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tile_nov23')));
      await tester.pumpAndSettle();
      expect(find.byType(ViewerPage), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.longPress(find.byKey(const ValueKey('tile_nov23')));
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
      await tester.tap(find.byKey(const Key('selectionFavourite')));
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SearchPage)),
      );
      expect(container.read(favouritesProvider), {'nov23'});
      expect(find.byKey(const Key('favouriteBadge')), findsOneWidget);
    });

    testWidgets('picked dates show as a chip that can be removed', (
      tester,
    ) async {
      await tester.pumpWidget(
        testApp(
          home: SearchPage(now: now),
          library: FakePhoneLibrary(items: items),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('searchDates')));
      await tester.pumpAndSettle();
      expect(find.byType(DateRangePickerDialog), findsOneWidget);
      // Dec 1 to Dec 5, 2026 (the picker opens on the last month).
      await tester.tap(find.text('1').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('5').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('searchDatesChip')), findsOneWidget);
      expect(find.text('1 found'), findsOneWidget);
      expect(find.byKey(const ValueKey('tile_yesterday')), findsOneWidget);
      // The chip sits above the results.
      expect(
        tester.getRect(find.byKey(const Key('searchDatesChip'))).bottom,
        lessThan(
          tester.getRect(find.byKey(const ValueKey('tile_yesterday'))).top,
        ),
      );

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('searchDatesChip')),
          matching: find.byIcon(Icons.close),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('searchDatesChip')), findsNothing);
      expect(find.text('Years'), findsOneWidget);
    });

    testWidgets('Hebrew: search right to left', (tester) async {
      await tester.pumpWidget(
        testApp(
          home: SearchPage(now: now),
          library: FakePhoneLibrary(items: items),
          locale: hebrew,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('שנים'), findsOneWidget);
      expect(find.text('חיפוש בתמונות'), findsOneWidget);
      // Headings start at the right.
      expect(tester.getRect(find.text('שנים')).right, greaterThan(700));
      await tester.tap(find.byKey(const ValueKey('suggest_סרטונים')));
      await tester.pumpAndSettle();
      expect(find.text('נמצא אחד'), findsOneWidget);
    });
  });
}
