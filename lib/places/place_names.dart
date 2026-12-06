import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// A place a photo was taken at: the nearest city, the large city next
/// to it when there is one, and the country.
class Place {
  const Place({
    required this.city,
    required this.cityHebrew,
    required this.country,
    required this.countryHebrew,
    this.near,
    this.nearHebrew,
    this.search = '',
  });

  final String city;
  final String cityHebrew;
  final String country;
  final String countryHebrew;

  /// The large city close by ("Paris" for a photo in Boulogne-Billancourt).
  final String? near;
  final String? nearHebrew;

  /// Every name of the place, both languages, lower case: what a search
  /// word is looked for in.
  final String search;

  /// "Haifa, Israel"; in Hebrew where the names are known.
  String label({required bool hebrew}) {
    String pick(String name, String he) => hebrew && he.isNotEmpty ? he : name;
    return '${pick(city, cityHebrew)}, ${pick(country, countryHebrew)}';
  }

  /// The city alone, as a search word and a chip.
  String cityLabel({required bool hebrew}) =>
      hebrew && cityHebrew.isNotEmpty ? cityHebrew : city;
}

/// The bundled city list (GeoNames, CC BY 4.0, see
/// `tool/build_places.py`): names a latitude and longitude on the phone,
/// with no request to anyone.
class PlaceNames {
  PlaceNames._(
    this._names,
    this._hebrew,
    this._folded,
    this._country,
    this._lat,
    this._lng,
    this._large,
    this._countries,
    this._cells,
  );

  /// How far a photo may be from a city's centre and still be "there".
  static const cityKm = 30.0;

  /// How far the large city next to a place may be.
  static const nearKm = 40.0;

  final List<String> _names;
  final List<String> _hebrew;
  final List<String> _folded;
  final List<String> _country;
  final Float32List _lat;
  final Float32List _lng;
  final List<bool> _large;
  final Map<String, (String, String)> _countries;

  /// City numbers by one-degree square.
  final Map<int, List<int>> _cells;

  int get length => _names.length;

  static int _cell(int lat, int lng) => (lat + 90) * 360 + ((lng + 180) % 360);

  /// Reads the list from the asset's bytes (gzip) or its plain text.
  factory PlaceNames.parse(List<int> bytes) {
    final raw = bytes.length > 2 && bytes[0] == 0x1f && bytes[1] == 0x8b
        ? gzip.decode(bytes)
        : bytes;
    final lines = const LineSplitter().convert(utf8.decode(raw));
    final split = lines.indexOf('#');
    final count = split < 0 ? lines.length : split;
    final names = List<String>.filled(count, '');
    final hebrew = List<String>.filled(count, '');
    final folded = List<String>.filled(count, '');
    final country = List<String>.filled(count, '');
    final lat = Float32List(count);
    final lng = Float32List(count);
    final large = List<bool>.filled(count, false);
    final cells = <int, List<int>>{};
    for (var i = 0; i < count; i++) {
      final f = lines[i].split('\t');
      names[i] = f[0];
      hebrew[i] = f[1];
      folded[i] = f[2];
      country[i] = f[3];
      lat[i] = double.parse(f[4]);
      lng[i] = double.parse(f[5]);
      large[i] = f[6] == '1';
      (cells[_cell(lat[i].floor(), lng[i].floor())] ??= []).add(i);
    }
    final countries = <String, (String, String)>{};
    for (var i = count + 1; i < lines.length; i++) {
      final f = lines[i].split('\t');
      if (f.length >= 3) countries[f[0]] = (f[1], f[2]);
    }
    return PlaceNames._(
      names,
      hebrew,
      folded,
      country,
      lat,
      lng,
      large,
      countries,
      cells,
    );
  }

  static double _km(double lat1, double lng1, double lat2, double lng2) {
    const perDegree = 111.32;
    var dLng = (lng2 - lng1).abs();
    if (dLng > 180) dLng = 360 - dLng;
    final x = dLng * math.cos((lat1 + lat2) / 2 * math.pi / 180);
    final y = lat2 - lat1;
    return perDegree * math.sqrt(x * x + y * y);
  }

  /// The nearest city within [within] km (only large ones when
  /// [largeOnly]), or -1.
  int _nearest(
    double lat,
    double lng,
    double within, {
    bool largeOnly = false,
  }) {
    var best = -1;
    var bestKm = within;
    final la = lat.floor(), lo = lng.floor();
    // One degree is at least 111 km north to south, but only a few km
    // east to west near the poles: look further sideways up there.
    final cos = math.cos(lat.abs().clamp(0, 89) * math.pi / 180);
    final reach = math.min(180, (within / (111.32 * cos)).ceil());
    for (var a = la - 1; a <= la + 1; a++) {
      if (a < -90 || a > 89) continue;
      for (var o = lo - reach; o <= lo + reach; o++) {
        final list = _cells[_cell(a, o)];
        if (list == null) continue;
        for (final i in list) {
          if (largeOnly && !_large[i]) continue;
          final km = _km(lat, lng, _lat[i], _lng[i]);
          if (km <= bestKm) {
            best = i;
            bestKm = km;
          }
        }
      }
    }
    return best;
  }

  /// The place at a latitude and longitude, or null far from any city.
  Place? at(double lat, double lng) {
    if (lat.isNaN || lng.isNaN || lat.abs() > 90 || lng.abs() > 180) {
      return null;
    }
    final i = _nearest(lat, lng, cityKm);
    if (i < 0) return null;
    final big = _large[i] ? -1 : _nearest(lat, lng, nearKm, largeOnly: true);
    final (country, countryHebrew) = _countries[_country[i]] ?? ('', '');
    final words = <String>[
      _names[i],
      _hebrew[i],
      _folded[i],
      if (big >= 0) ...[_names[big], _hebrew[big], _folded[big]],
      country,
      countryHebrew,
    ];
    return Place(
      city: _names[i],
      cityHebrew: _hebrew[i],
      country: country,
      countryHebrew: countryHebrew,
      near: big >= 0 ? _names[big] : null,
      nearHebrew: big >= 0 ? _hebrew[big] : null,
      search: words.where((w) => w.isNotEmpty).join(' | ').toLowerCase(),
    );
  }
}
