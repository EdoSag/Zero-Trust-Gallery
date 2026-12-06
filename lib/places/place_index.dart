import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

import '../phone/phone_library.dart';
import 'place_names.dart';

/// The bundled city list, read once.
final placeNamesProvider = FutureProvider<PlaceNames>((ref) async {
  final data = await rootBundle.load('assets/places/places.tsv.gz');
  return compute(
    PlaceNames.parse,
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
  );
});

/// The file that remembers where each photo was taken (so photos are
/// read only once). In the app's own storage.
final placeFileProvider = Provider<Future<File> Function()>(
  (ref) =>
      () async =>
          File('${(await getApplicationSupportDirectory()).path}/places.json'),
);

/// Search by place: off until the person turns it on.
class PlaceSearchState {
  const PlaceSearchState({
    this.enabled = false,
    this.places = const {},
    this.read = 0,
    this.total = 0,
    this.reading = false,
  });

  final bool enabled;

  /// The place of each photo that has one, by the photo's id.
  final Map<String, Place> places;

  /// How many of [total] photos have been looked at.
  final int read;
  final int total;
  final bool reading;

  PlaceSearchState copyWith({
    bool? enabled,
    Map<String, Place>? places,
    int? read,
    int? total,
    bool? reading,
  }) => PlaceSearchState(
    enabled: enabled ?? this.enabled,
    places: places ?? this.places,
    read: read ?? this.read,
    total: total ?? this.total,
    reading: reading ?? this.reading,
  );
}

/// Search by place. Opt-in: turning it on asks Android for the place
/// inside photos, then reads each photo's place once and names it from
/// the bundled city list. The places stay in a file in the app's own
/// storage; turning it off deletes that file. Nothing leaves the phone.
final placeSearchProvider = NotifierProvider<PlaceSearch, PlaceSearchState>(
  PlaceSearch.new,
);

class PlaceSearch extends Notifier<PlaceSearchState> {
  static const _key = 'gallery_place_search';

  /// Where each photo looked at so far was taken, to about 100 m:
  /// `[lat, lng]`, or null when it carries no place.
  final Map<String, List<double>?> _seen = {};
  bool _running = false;
  bool _again = false;
  late Future<void> _loaded;

  @override
  PlaceSearchState build() {
    _seen.clear();
    _loaded = _load();
    // New photos get their place too.
    ref.listen(phoneMediaProvider, (_, next) {
      if (state.enabled && next.hasValue) unawaited(_read());
    });
    return const PlaceSearchState();
  }

  Future<void> _load() async {
    try {
      final on = await ref.read(ztPreferencesStoreProvider).read(_key) == '1';
      if (!on) return;
      // Access taken away in the phone's settings: off again.
      if (!await ref.read(phoneLibraryProvider).placeAccess()) return;
      final file = await ref.read(placeFileProvider)();
      if (await file.exists()) {
        final raw = jsonDecode(await file.readAsString()) as Map;
        for (final e in raw.entries) {
          final v = e.value;
          _seen[e.key as String] = v is List
              ? [(v[0] as num).toDouble(), (v[1] as num).toDouble()]
              : null;
        }
      }
    } on Object {
      // An unreadable file: the photos are read again.
      _seen.clear();
    }
    state = state.copyWith(enabled: true);
    await _name();
    unawaited(_read());
  }

  Future<void> _save() async {
    try {
      final file = await ref.read(placeFileProvider)();
      await file.parent.create(recursive: true);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(jsonEncode(_seen), flush: true);
      await tmp.rename(file.path);
    } on Object {
      // Kept in memory; written the next time.
    }
  }

  /// Names what has been read so far.
  Future<void> _name() async {
    final names = await ref.read(placeNamesProvider.future);
    final places = <String, Place>{};
    for (final e in _seen.entries) {
      final at = e.value;
      if (at == null) continue;
      final place = names.at(at[0], at[1]);
      if (place != null) places[e.key] = place;
    }
    state = state.copyWith(places: places);
  }

  /// Looks at the photos not looked at yet.
  Future<void> _read() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        final library = ref.read(phoneLibraryProvider);
        final List<PhoneMedia> media;
        try {
          media = await ref.read(phoneMediaProvider.future);
        } on Object {
          return;
        }
        final live = {for (final m in media) m.id};
        _seen.removeWhere((id, _) => !live.contains(id));
        final todo = [
          for (final m in media)
            if (!_seen.containsKey(m.id)) m,
        ];
        state = state.copyWith(
          total: media.length,
          read: media.length - todo.length,
          reading: todo.isNotEmpty,
        );
        var since = 0;
        for (final m in todo) {
          if (!state.enabled) return;
          (double, double)? at;
          try {
            at = await library.location(m);
          } on Object {
            at = null;
          }
          _seen[m.id] = at == null ? null : [_round(at.$1), _round(at.$2)];
          if (++since >= 100) {
            since = 0;
            await _name();
            state = state.copyWith(read: state.read + 100);
            await _save();
          }
        }
        await _name();
        state = state.copyWith(read: media.length, reading: false);
        await _save();
      } while (_again && state.enabled);
    } finally {
      _running = false;
      if (state.reading) state = state.copyWith(reading: false);
    }
  }

  static double _round(double v) => (v * 1000).roundToDouble() / 1000;

  /// Turns search by place on: asks Android for the place inside photos
  /// and starts reading. False when the person said no.
  Future<bool> enable() async {
    await _loaded;
    if (state.enabled) return true;
    if (!await ref.read(phoneLibraryProvider).requestPlaceAccess()) {
      return false;
    }
    await ref.read(ztPreferencesStoreProvider).write(_key, '1');
    state = state.copyWith(enabled: true);
    unawaited(_read());
    return true;
  }

  /// Turns it off and forgets every place that was read.
  Future<void> disable() async {
    await _loaded;
    state = const PlaceSearchState();
    _seen.clear();
    await ref.read(ztPreferencesStoreProvider).write(_key, '0');
    try {
      final file = await ref.read(placeFileProvider)();
      if (await file.exists()) await file.delete();
    } on Object {
      // Nothing to delete.
    }
  }
}
