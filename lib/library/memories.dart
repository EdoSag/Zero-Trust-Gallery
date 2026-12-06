import '../phone/phone_library.dart';

/// "On this day": what was taken on today's date in earlier years,
/// newest first. Worked out on the phone from the photos' own dates.
List<PhoneMedia> onThisDay(Iterable<PhoneMedia> items, DateTime now) {
  final today = now.toLocal();
  return [
    for (final m in items)
      if (_sameDay(m.takenAt.toLocal(), today)) m,
  ]..sort((a, b) => b.takenAt.compareTo(a.takenAt));
}

bool _sameDay(DateTime taken, DateTime today) =>
    taken.month == today.month &&
    taken.day == today.day &&
    taken.year < today.year;

/// The memories by how many years ago they were taken, nearest first.
Map<int, List<PhoneMedia>> memoriesByYearsAgo(
  Iterable<PhoneMedia> items,
  DateTime now,
) {
  final out = <int, List<PhoneMedia>>{};
  for (final m in onThisDay(items, now)) {
    (out[now.toLocal().year - m.takenAt.toLocal().year] ??= []).add(m);
  }
  return out;
}
