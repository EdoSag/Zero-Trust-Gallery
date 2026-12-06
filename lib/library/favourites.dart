import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

/// The phone photos marked as favourites, by their id on this phone. Kept
/// on the phone only: Android's own favourite flag would ask to confirm
/// every single change, so the app keeps its own list.
final favouritesProvider = NotifierProvider<Favourites, Set<String>>(
  Favourites.new,
);

class Favourites extends Notifier<Set<String>> {
  static const _key = 'gallery_favourites';

  late Future<void> _loaded;

  @override
  Set<String> build() {
    _loaded = _load();
    return const {};
  }

  Future<void> _load() async {
    try {
      final raw = await ref.read(ztPreferencesStoreProvider).read(_key);
      if (raw == null || raw.isEmpty) return;
      state = {for (final id in jsonDecode(raw) as List) id as String};
    } on Object {
      // Nothing stored, or unreadable: no favourites.
    }
  }

  Future<void> _save() => ref
      .read(ztPreferencesStoreProvider)
      .write(_key, jsonEncode(state.toList()));

  /// Marks [ids] as favourites, or not.
  Future<void> setAll(Iterable<String> ids, {required bool favourite}) async {
    await _loaded;
    final next = {...state};
    favourite ? next.addAll(ids) : next.removeAll(ids);
    if (next.length == state.length && next.containsAll(state)) return;
    state = next;
    await _save();
  }

  /// Turns one on or off; returns whether it is a favourite now.
  Future<bool> toggle(String id) async {
    await _loaded;
    final now = !state.contains(id);
    await setAll([id], favourite: now);
    return now;
  }

  /// Photos that left the phone are no favourites any more.
  Future<void> forget(Iterable<String> ids) => setAll(ids, favourite: false);
}
