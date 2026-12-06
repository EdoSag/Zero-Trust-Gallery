import '../phone/phone_library.dart';

/// Search over the phone's photos, worked out on the phone from what the
/// phone already knows about them: when they were taken, the folder they
/// are in, their file name, whether they are videos or favourites and,
/// when the person turned that on, the place they were taken at.
///
/// Every word of the query has to fit a photo. A word fits when it is:
/// - a year ("2024"), a month in English or Hebrew ("aug", "august",
///   "אוגוסט", "באוגוסט"), or a day of the month next to a month
///   ("21 nov");
/// - "today" or "yesterday" ("היום", "אתמול");
/// - "video(s)", "photo(s)", "favourite(s)" (and their Hebrew words);
/// - part of the folder's name, the file's name, or the place.
class PhotoSearch {
  const PhotoSearch({this.favourites = const {}, this.placeOf, DateTime? now})
    : _now = now;

  final Set<String> favourites;

  /// The place a photo was taken at ("Haifa, Israel"), when known.
  final String? Function(PhoneMedia m)? placeOf;
  final DateTime? _now;

  static const _english = [
    'january',
    'february',
    'march',
    'april',
    'may',
    'june',
    'july',
    'august',
    'september',
    'october',
    'november',
    'december',
  ];

  static const _hebrew = [
    ['ינואר'],
    ['פברואר'],
    ['מרץ', 'מרס', 'מארס'],
    ['אפריל'],
    ['מאי'],
    ['יוני'],
    ['יולי'],
    ['אוגוסט'],
    ['ספטמבר'],
    ['אוקטובר'],
    ['נובמבר'],
    ['דצמבר'],
  ];

  static const _videoWords = {'video', 'videos', 'וידאו', 'סרטון', 'סרטונים'};
  static const _photoWords = {'photo', 'photos', 'תמונה', 'תמונות'};
  static const _favouriteWords = {
    'favourite',
    'favourites',
    'favorite',
    'favorites',
    'מועדף',
    'מועדפים',
  };
  static const _todayWords = {'today', 'היום'};
  static const _yesterdayWords = {'yesterday', 'אתמול'};

  /// The query's words, lower case.
  static List<String> words(String query) => [
    for (final w in query.toLowerCase().split(RegExp(r'[\s,;]+')))
      if (w.isNotEmpty) w,
  ];

  /// The month (1 to 12) a word names, or null.
  static int? month(String word) {
    if (word.length >= 3) {
      for (var i = 0; i < 12; i++) {
        if (_english[i].startsWith(word)) return i + 1;
      }
    }
    // "באוגוסט" (in August) is the month with a letter in front.
    final bare = word.length > 2 && word.startsWith('ב')
        ? word.substring(1)
        : null;
    for (var i = 0; i < 12; i++) {
      if (_hebrew[i].contains(word) || _hebrew[i].contains(bare)) {
        return i + 1;
      }
    }
    return null;
  }

  static int? _year(String word) {
    if (!RegExp(r'^\d{4}$').hasMatch(word)) return null;
    final y = int.parse(word);
    return y >= 1970 && y <= 2100 ? y : null;
  }

  static int? _day(String word) {
    if (!RegExp(r'^\d{1,2}$').hasMatch(word)) return null;
    final d = int.parse(word);
    return d >= 1 && d <= 31 ? d : null;
  }

  /// What fits [query] (and, when given, was taken from [from] to [to],
  /// both days included), in the order of [items].
  List<PhoneMedia> run(
    Iterable<PhoneMedia> items,
    String query, {
    DateTime? from,
    DateTime? to,
  }) {
    final tokens = words(query);
    final hasMonth = tokens.any((t) => month(t) != null);
    final n = (_now ?? DateTime.now()).toLocal();
    final today = DateTime(n.year, n.month, n.day);
    final start = from == null
        ? null
        : DateTime(from.year, from.month, from.day);
    final end = to == null ? null : DateTime(to.year, to.month, to.day + 1);

    bool fits(PhoneMedia m, String t) {
      final taken = m.takenAt.toLocal();
      final year = _year(t);
      if (year != null) return taken.year == year;
      final mo = month(t);
      if (mo != null && taken.month == mo) return true;
      if (hasMonth) {
        final day = _day(t);
        if (day != null) return taken.day == day;
      }
      final date = DateTime(taken.year, taken.month, taken.day);
      if (_todayWords.contains(t)) return date == today;
      if (_yesterdayWords.contains(t)) {
        return date == DateTime(today.year, today.month, today.day - 1);
      }
      if (_videoWords.contains(t)) return m.isVideo;
      if (_photoWords.contains(t)) return !m.isVideo;
      if (_favouriteWords.contains(t)) return favourites.contains(m.id);
      if ((m.folder ?? '').toLowerCase().contains(t)) return true;
      if ((m.name ?? '').toLowerCase().contains(t)) return true;
      final place = placeOf?.call(m);
      return place != null && place.toLowerCase().contains(t);
    }

    return [
      for (final m in items)
        if ((start == null || !m.takenAt.toLocal().isBefore(start)) &&
            (end == null || m.takenAt.toLocal().isBefore(end)) &&
            tokens.every((t) => fits(m, t)))
          m,
    ];
  }

  /// The years that have photos, newest first.
  static List<int> years(Iterable<PhoneMedia> items) =>
      {for (final m in items) m.takenAt.toLocal().year}.toList()
        ..sort((a, b) => b.compareTo(a));

  /// The most used values of [of] (folders, places), most photos first.
  static List<String> top(
    Iterable<PhoneMedia> items,
    String? Function(PhoneMedia m) of, {
    int limit = 12,
  }) {
    final counts = <String, int>{};
    for (final m in items) {
      final v = of(m);
      if (v != null && v.isNotEmpty) counts[v] = (counts[v] ?? 0) + 1;
    }
    final names = counts.keys.toList()
      ..sort((a, b) {
        final byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });
    return names.take(limit).toList();
  }
}
