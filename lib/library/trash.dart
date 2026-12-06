import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../phone/phone_library.dart';
import 'favourites.dart';

/// One photo or video in the trash: a copy inside the app's own storage,
/// with what is needed to put it back where it was.
class TrashedItem {
  const TrashedItem({
    required this.id,
    required this.name,
    required this.isVideo,
    required this.takenAt,
    required this.deletedAt,
    required this.size,
    this.mime,
    this.relativePath,
    this.width = 0,
    this.height = 0,
    this.duration = Duration.zero,
  });

  /// The trash's own id (not the phone's: that one is gone).
  final String id;

  /// The file name it had on the phone.
  final String name;
  final bool isVideo;
  final DateTime takenAt;
  final DateTime deletedAt;

  /// Bytes.
  final int size;
  final String? mime;
  final String? relativePath;
  final int width;
  final int height;
  final Duration duration;

  /// When it is deleted for good.
  DateTime get expiresAt => deletedAt.add(Trash.keepFor);

  /// Days left, a started day counted whole: 30 right after deleting, 1
  /// during the last day, 0 once it is over.
  int daysLeft(DateTime now) {
    final left = expiresAt.difference(now);
    if (left <= Duration.zero) return 0;
    return (left.inMicroseconds / Duration.microsecondsPerDay).ceil();
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'video': isVideo,
    'taken': takenAt.millisecondsSinceEpoch,
    'deleted': deletedAt.millisecondsSinceEpoch,
    'size': size,
    if (mime != null) 'mime': mime,
    if (relativePath != null) 'path': relativePath,
    'w': width,
    'h': height,
    'ms': duration.inMilliseconds,
  };

  static TrashedItem fromJson(Map<String, Object?> j) => TrashedItem(
    id: j['id']! as String,
    name: j['name']! as String,
    isVideo: j['video'] == true,
    takenAt: DateTime.fromMillisecondsSinceEpoch(j['taken']! as int),
    deletedAt: DateTime.fromMillisecondsSinceEpoch(j['deleted']! as int),
    size: (j['size'] as int?) ?? 0,
    mime: j['mime'] as String?,
    relativePath: j['path'] as String?,
    width: (j['w'] as int?) ?? 0,
    height: (j['h'] as int?) ?? 0,
    duration: Duration(milliseconds: (j['ms'] as int?) ?? 0),
  );

  @override
  bool operator ==(Object other) => other is TrashedItem && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// The trash folder inside the app's own storage: one file and one small
/// preview per item, and `index.json` listing them. Other apps can't see
/// it; uninstalling the app removes it.
class TrashStore {
  TrashStore(this.dir);

  final Directory dir;

  File get _index => File('${dir.path}/index.json');

  /// The kept file. It carries the old extension, so Android knows what
  /// it is when it goes back.
  File fileOf(TrashedItem item) => File('${dir.path}/${item.id}${_ext(item)}');

  File thumbOf(TrashedItem item) => File('${dir.path}/${item.id}.thumb');

  static String _ext(TrashedItem item) {
    final dot = item.name.lastIndexOf('.');
    final ext = dot <= 0 ? '' : item.name.substring(dot).toLowerCase();
    return RegExp(r'^\.[a-z0-9]{1,5}$').hasMatch(ext)
        ? ext
        : (item.isVideo ? '.mp4' : '.jpg');
  }

  /// Everything in the trash, most recently deleted first.
  Future<List<TrashedItem>> list() async {
    try {
      if (!await _index.exists()) return [];
      final raw = jsonDecode(await _index.readAsString()) as List;
      return [
        for (final j in raw) TrashedItem.fromJson(j as Map<String, Object?>),
      ]..sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
    } on Object {
      // An unreadable list: the files are still there, but nothing can
      // say what they were. Start again rather than fail every time.
      return [];
    }
  }

  Future<void> _write(List<TrashedItem> items) async {
    await dir.create(recursive: true);
    final tmp = File('${_index.path}.tmp');
    await tmp.writeAsString(
      jsonEncode([for (final i in items) i.toJson()]),
      flush: true,
    );
    await tmp.rename(_index.path);
  }

  /// Copies [source] (and its preview) in. The item is not listed until
  /// [commit].
  Future<void> copyIn(TrashedItem item, File source, Uint8List? thumb) async {
    await dir.create(recursive: true);
    await source.copy(fileOf(item).path);
    if (thumb != null) await thumbOf(item).writeAsBytes(thumb, flush: true);
  }

  /// Lists [items] (already copied in).
  Future<void> commit(List<TrashedItem> items) async {
    if (items.isEmpty) return;
    await _write([...items, ...await list()]);
  }

  /// Removes the files of [items], and their entries.
  Future<void> remove(Iterable<TrashedItem> items) async {
    final gone = {for (final i in items) i.id};
    if (gone.isEmpty) return;
    final listed = await list();
    if (listed.any((i) => gone.contains(i.id))) {
      await _write([
        for (final i in listed)
          if (!gone.contains(i.id)) i,
      ]);
    }
    for (final i in items) {
      await discard(i);
    }
  }

  /// Deletes an item's files (a copy that was never listed, too).
  Future<void> discard(TrashedItem item) async {
    for (final f in [fileOf(item), thumbOf(item)]) {
      try {
        if (await f.exists()) await f.delete();
      } on Object {
        // Already gone.
      }
    }
  }

  /// Deletes what has been in the trash longer than [Trash.keepFor], and
  /// files nothing lists (a copy cut short by the app closing).
  Future<void> purge(DateTime now) async {
    final listed = await list();
    await remove([
      for (final i in listed)
        if (!i.expiresAt.isAfter(now)) i,
    ]);
    if (!await dir.exists()) return;
    final known = <String>{'index.json'};
    for (final i in await list()) {
      known
        ..add(fileOf(i).uri.pathSegments.last)
        ..add(thumbOf(i).uri.pathSegments.last);
    }
    await for (final f in dir.list()) {
      if (f is File && !known.contains(f.uri.pathSegments.last)) {
        try {
          await f.delete();
        } on Object {
          // Left for the next time.
        }
      }
    }
  }
}

/// Where the trash is kept.
final trashDirProvider = Provider<Future<Directory> Function()>(
  (ref) =>
      () async =>
          Directory('${(await getApplicationSupportDirectory()).path}/trash'),
);

/// The time, so tests can move it.
final trashClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// What moving photos to the trash came to.
class TrashResult {
  const TrashResult({required this.moved, required this.failed});

  /// The phone ids that are in the trash now (and off the phone).
  final Set<String> moved;

  /// How many couldn't be copied (unreadable, or no room left), and so
  /// were left on the phone.
  final int failed;
}

/// The trash: deleted phone photos and videos wait here for 30 days and
/// can be put back. Everything stays on the phone.
final trashProvider = AsyncNotifierProvider<Trash, List<TrashedItem>>(
  Trash.new,
);

class Trash extends AsyncNotifier<List<TrashedItem>> {
  static const keepFor = Duration(days: 30);

  late TrashStore _store;
  int _n = 0;

  @override
  Future<List<TrashedItem>> build() async {
    _store = TrashStore(await ref.read(trashDirProvider)());
    try {
      await _store.purge(ref.read(trashClockProvider)());
    } on Object {
      // Tidying can wait for the next start.
    }
    return _store.list();
  }

  Future<TrashStore> store() async {
    await future;
    return _store;
  }

  Future<void> _refresh() async => state = AsyncData(await _store.list());

  /// Moves [items] off the phone and into the trash. Each is copied
  /// first; Android then asks the person to confirm the removal, and a
  /// "no" leaves everything as it was.
  Future<TrashResult> moveToTrash(List<PhoneMedia> items) async {
    final store = await this.store();
    final library = ref.read(phoneLibraryProvider);
    final now = ref.read(trashClockProvider)();
    final copied = <PhoneMedia, TrashedItem>{};
    var failed = 0;
    for (final m in items) {
      final entry = TrashedItem(
        id: '${now.microsecondsSinceEpoch}_${_n++}',
        name: m.name ?? (m.isVideo ? 'video.mp4' : 'photo.jpg'),
        isVideo: m.isVideo,
        takenAt: m.takenAt,
        deletedAt: now,
        size: 0,
        mime: m.mime,
        relativePath: m.relativePath,
        width: m.width,
        height: m.height,
        duration: m.duration,
      );
      try {
        final file = await library.file(m);
        if (file == null) throw StateError('unreadable');
        Uint8List? thumb;
        try {
          thumb = await library.thumbnailBytes(m);
        } on Object {
          // No preview: the trash shows a plain tile.
        }
        await store.copyIn(entry, file, thumb);
        final size = await store.fileOf(entry).length();
        copied[m] = TrashedItem.fromJson({...entry.toJson(), 'size': size});
      } on Object {
        failed++;
        await store.discard(entry);
      }
    }
    if (copied.isEmpty) return TrashResult(moved: const {}, failed: failed);
    // Listed before anything leaves the phone: if the app stops right
    // after Android removed the originals, the copies are still known
    // and stay for their 30 days. (Stopping before the answer leaves a
    // photo both on the phone and in the trash, which loses nothing.)
    try {
      await store.commit(copied.values.toList());
    } on Object {
      for (final item in copied.values) {
        await store.discard(item);
      }
      return TrashResult(moved: const {}, failed: failed + copied.length);
    }
    Set<String> gone;
    try {
      gone = await library.delete(copied.keys.toList());
    } on Object {
      gone = const {};
    }
    // Still on the phone (the person said no): no copy is needed.
    await store.remove([
      for (final e in copied.entries)
        if (!gone.contains(e.key.id)) e.value,
    ]);
    await ref.read(favouritesProvider.notifier).forget(gone);
    await _refresh();
    return TrashResult(moved: gone, failed: failed);
  }

  /// Puts [items] back on the phone; returns how many couldn't be.
  Future<int> restore(List<TrashedItem> items) async {
    final store = await this.store();
    final library = ref.read(phoneLibraryProvider);
    var failed = 0;
    final back = <TrashedItem>[];
    for (final i in items) {
      try {
        await library.restore(
          store.fileOf(i),
          name: i.name,
          isVideo: i.isVideo,
          takenAt: i.takenAt,
          relativePath: i.relativePath,
        );
        back.add(i);
      } on Object {
        failed++;
      }
    }
    await store.remove(back);
    await _refresh();
    return failed;
  }

  /// Deletes [items] for good.
  Future<void> deleteForever(List<TrashedItem> items) async {
    final store = await this.store();
    await store.remove(items);
    await _refresh();
  }

  /// Deletes everything in the trash for good.
  Future<void> empty() async => deleteForever(await (await store()).list());
}
