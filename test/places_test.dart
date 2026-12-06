import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_trust_core/zero_trust_core.dart';
import 'package:zerotrust_gallery/phone/phone_library.dart';
import 'package:zerotrust_gallery/phone/phone_pages.dart';
import 'package:zerotrust_gallery/places/place_index.dart';
import 'package:zerotrust_gallery/places/place_names.dart';
import 'package:zerotrust_gallery/search/search_page.dart';
import 'package:zerotrust_gallery/ui/settings_page.dart';

import 'support/fakes.dart';

void main() {
  final day = DateTime(2026, 5, 4, 10);
  const haifa = (32.8191, 34.9983);
  const ramatGan = (32.0700, 34.8240);
  const paris = (48.8606, 2.3376);
  const sea = (30.0, -40.0);

  FakePhoneLibrary library() => FakePhoneLibrary(
    items: [
      phoneMedia('h', day),
      phoneMedia('r', day.subtract(const Duration(days: 1))),
      phoneMedia('p', day.subtract(const Duration(days: 2))),
      phoneMedia('s', day.subtract(const Duration(days: 3))),
      phoneMedia('none', day.subtract(const Duration(days: 4))),
    ],
  )..locations = {'h': haifa, 'r': ramatGan, 'p': paris, 's': sea};

  File placeFile() =>
      File('${Directory.systemTemp.createTempSync('zt_places').path}/p.json');

  group('city list', () {
    test('names the nearest city and its country, in both languages', () {
      final place = testPlaces.at(haifa.$1, haifa.$2)!;
      expect(place.city, 'Haifa');
      expect(place.near, isNull);
      expect(place.label(hebrew: false), 'Haifa, Israel');
      expect(place.label(hebrew: true), 'חיפה, ישראל');
      expect(place.search, contains('haifa'));
      expect(place.search, contains('חיפה'));
      expect(place.search, contains('israel'));
      expect(place.search, contains('ישראל'));
    });

    test('a town next to a large city is found by both names', () {
      final place = testPlaces.at(ramatGan.$1, ramatGan.$2)!;
      expect(place.city, 'Ramat Gan');
      expect(place.near, 'Tel Aviv');
      expect(place.search, contains('ramat gan'));
      expect(place.search, contains('tel aviv'));
      // A large city has no other large city "next to it".
      expect(testPlaces.at(32.0809, 34.7806)!.near, isNull);
    });

    test('far from any city there is no place', () {
      expect(testPlaces.at(sea.$1, sea.$2), isNull);
      expect(testPlaces.at(double.nan, 0), isNull);
      expect(testPlaces.at(95, 0), isNull);
    });

    test('a name with marks is also found typed plainly', () {
      final place = testPlaces.at(32.66, 35.10)!;
      expect(place.city, 'Yoqne‘am ‘Illit');
      expect(place.search, contains('yoqneam illit'));
    });

    test('the bundled list reads, and knows the world', () {
      final names = PlaceNames.parse(
        File('assets/places/places.tsv.gz').readAsBytesSync(),
      );
      expect(names.length, greaterThan(60000));
      final boulogne = names.at(48.8355, 2.2413)!;
      expect(boulogne.city, 'Boulogne-Billancourt');
      expect(boulogne.near, 'Paris');
      expect(boulogne.country, 'France');
      expect(boulogne.countryHebrew, 'צרפת');
      final tiberias = names.at(32.7940, 35.5315)!;
      expect(tiberias.label(hebrew: true), 'טבריה, ישראל');
      expect(
        names.at(40.7128, -74.0060)!.label(hebrew: true),
        contains('ניו יורק'),
      );
      expect(names.at(-33.8688, 151.2093)!.country, 'Australia');
      // Across the date line.
      expect(names.at(-18.1416, 178.4415)!.country, 'Fiji');
      expect(names.at(0, -150), isNull);
    });
  });

  group('search by place', () {
    ProviderContainer container(
      FakePhoneLibrary lib,
      File file,
      PreferencesStore prefs,
    ) {
      final c = ProviderContainer(
        overrides: [
          phoneLibraryProvider.overrideWithValue(lib),
          placeFileProvider.overrideWithValue(() async => file),
          placeNamesProvider.overrideWith((ref) async => testPlaces),
          ztPreferencesStoreProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    Future<void> idle() =>
        Future<void>.delayed(const Duration(milliseconds: 150));

    test('is off, and reads nothing, until it is turned on', () async {
      final lib = library();
      final c = container(lib, placeFile(), InMemoryPreferencesStore());
      c.read(placeSearchProvider);
      await c.read(phoneMediaProvider.future);
      await idle();
      expect(c.read(placeSearchProvider).enabled, isFalse);
      expect(lib.locationReads, 0);
      expect(lib.placeAsked, 0);
    });

    test('a "no" to Android keeps it off', () async {
      final lib = library()..placeAfterAsking = false;
      final c = container(lib, placeFile(), InMemoryPreferencesStore());
      expect(await c.read(placeSearchProvider.notifier).enable(), isFalse);
      await idle();
      expect(c.read(placeSearchProvider).enabled, isFalse);
      expect(lib.locationReads, 0);
    });

    test('turned on: reads each photo once, names it, and remembers', () async {
      final lib = library();
      final file = placeFile();
      final prefs = InMemoryPreferencesStore();
      final c = container(lib, file, prefs);
      expect(await c.read(placeSearchProvider.notifier).enable(), isTrue);
      await idle();
      final state = c.read(placeSearchProvider);
      expect(state.enabled, isTrue);
      expect(state.reading, isFalse);
      expect((state.read, state.total), (5, 5));
      expect(state.places.keys.toSet(), {'h', 'r', 'p'});
      expect(state.places['p']!.city, 'Paris');
      expect(lib.locationReads, 5);
      // Kept to about 100 m, in the app's own file.
      expect(file.readAsStringSync(), contains('[32.819,34.998]'));

      // The next start reads the file, not the photos.
      final again = container(lib, file, prefs);
      again.read(placeSearchProvider);
      await idle();
      expect(again.read(placeSearchProvider).places.keys.toSet(), {
        'h',
        'r',
        'p',
      });
      expect(lib.locationReads, 5);
    });

    test('turning it off forgets the places', () async {
      final lib = library();
      final file = placeFile();
      final prefs = InMemoryPreferencesStore();
      final c = container(lib, file, prefs);
      await c.read(placeSearchProvider.notifier).enable();
      await idle();
      await c.read(placeSearchProvider.notifier).disable();
      expect(c.read(placeSearchProvider).enabled, isFalse);
      expect(c.read(placeSearchProvider).places, isEmpty);
      expect(file.existsSync(), isFalse);
      final again = container(lib, file, prefs);
      again.read(placeSearchProvider);
      await idle();
      expect(again.read(placeSearchProvider).enabled, isFalse);
    });

    test('access taken away in the phone settings turns it off', () async {
      final lib = library();
      final file = placeFile();
      final prefs = InMemoryPreferencesStore();
      final c = container(lib, file, prefs);
      await c.read(placeSearchProvider.notifier).enable();
      await idle();
      lib.placeGranted = false;
      final again = container(lib, file, prefs);
      again.read(placeSearchProvider);
      await idle();
      expect(again.read(placeSearchProvider).enabled, isFalse);
      expect(again.read(placeSearchProvider).places, isEmpty);
    });
  });

  group('screens', () {
    testWidgets('search offers it; turned on, places are chips and '
        'words', (tester) async {
      final lib = library();
      await tester.pumpWidget(
        testApp(
          home: SearchPage(now: day),
          library: lib,
          placeFile: placeFile(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('placeSearchOffer')), findsOneWidget);
      expect(find.text('Places'), findsNothing);
      // Typing a city finds nothing while it is off.
      await tester.enterText(find.byKey(const Key('searchField')), 'haifa');
      await tester.pumpAndSettle();
      expect(find.textContaining('Nothing found'), findsOneWidget);
      await tester.tap(find.byKey(const Key('searchClear')));
      await tester.pumpAndSettle();

      // The offer sits under the albums; its button inside it.
      final offer = tester.getRect(find.byKey(const Key('placeSearchOffer')));
      final button = tester.getRect(find.byKey(const Key('placeSearchOn')));
      expect(
        offer.top,
        greaterThan(tester.getRect(find.text('Albums')).bottom),
      );
      expect(offer.contains(button.center), isTrue);

      await tester.tap(find.byKey(const Key('placeSearchOn')));
      await settleFiles(tester);
      expect(lib.placeAsked, 1);
      expect(find.byKey(const Key('placeSearchOffer')), findsNothing);
      expect(find.text('Places'), findsOneWidget);
      expect(find.byKey(const ValueKey('suggest_Haifa')), findsOneWidget);
      expect(find.byKey(const ValueKey('suggest_Paris')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('suggest_Ramat Gan')));
      await tester.pumpAndSettle();
      expect(find.text('1 found'), findsOneWidget);
      expect(find.byKey(const ValueKey('tile_r')), findsOneWidget);

      // The country, and Hebrew, work too; and with a date.
      await tester.enterText(find.byKey(const Key('searchField')), 'israel');
      await tester.pumpAndSettle();
      expect(find.text('2 found'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('searchField')), 'פריז 2026');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tile_p')), findsOneWidget);
      expect(find.text('1 found'), findsOneWidget);
    });

    testWidgets('refused: says so and stays off', (tester) async {
      final lib = library()..placeAfterAsking = false;
      await tester.pumpWidget(
        testApp(
          home: SearchPage(now: day),
          library: lib,
          placeFile: placeFile(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('placeSearchOn')));
      await settleFiles(tester);
      expect(find.textContaining('stays off'), findsOneWidget);
      expect(find.byKey(const Key('placeSearchOffer')), findsOneWidget);
    });

    testWidgets('the viewer\'s details show the place', (tester) async {
      final lib = library();
      await tester.pumpWidget(
        testApp(home: const PhotosPage(), library: lib, placeFile: placeFile()),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PhotosPage)),
      );
      await tester.runAsync(
        () => container.read(placeSearchProvider.notifier).enable(),
      );
      await settleFiles(tester);
      await tester.tap(find.byKey(const ValueKey('tile_h')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('viewerDetails')));
      await tester.pumpAndSettle();
      expect(find.text('Haifa, Israel'), findsOneWidget);
      expect(find.text('Place'), findsOneWidget);
    });

    testWidgets('Settings has the switch; off forgets', (tester) async {
      final lib = library();
      final file = placeFile();
      await tester.pumpWidget(
        testApp(
          home: const GallerySettingsPage(),
          library: lib,
          placeFile: file,
        ),
      );
      await tester.pumpAndSettle();
      final tile = find.byKey(const ValueKey('placeSearchSetting'));
      await tester.scrollUntilVisible(tile, 200);
      expect(tester.widget<SwitchListTile>(tile).value, isFalse);
      await tester.tap(tile);
      await settleFiles(tester);
      expect(tester.widget<SwitchListTile>(tile).value, isTrue);
      expect(file.existsSync(), isTrue);
      await tester.tap(tile);
      await settleFiles(tester);
      expect(tester.widget<SwitchListTile>(tile).value, isFalse);
      expect(file.existsSync(), isFalse);
    });

    testWidgets('Hebrew: the offer and the places right to left', (
      tester,
    ) async {
      final lib = library();
      await tester.pumpWidget(
        testApp(
          home: SearchPage(now: day),
          library: lib,
          locale: hebrew,
          placeFile: placeFile(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('חיפוש לפי מקום'), findsOneWidget);
      // The button at the end of the card: on the left in Hebrew.
      final offer = tester.getRect(find.byKey(const Key('placeSearchOffer')));
      final button = tester.getRect(find.byKey(const Key('placeSearchOn')));
      expect(button.center.dx, lessThan(offer.center.dx));
      await tester.tap(find.byKey(const Key('placeSearchOn')));
      await settleFiles(tester);
      expect(find.text('מקומות'), findsOneWidget);
      expect(find.byKey(const ValueKey('suggest_חיפה')), findsOneWidget);
    });
  });
}
