import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:zero_trust_core/zero_trust_core.dart';
import 'package:zt_sharing_ui/zt_sharing_ui.dart';
import 'package:zerotrust_gallery/account/account_photos.dart';
import 'package:zerotrust_gallery/account/camera_media.dart';
import 'package:zerotrust_gallery/app/account.dart';
import 'package:zerotrust_gallery/app/gallery_config.dart';
import 'package:zerotrust_gallery/l10n/l10n.dart';
import 'package:zerotrust_gallery/library/trash.dart';
import 'package:zerotrust_gallery/phone/phone_library.dart';
import 'package:zerotrust_gallery/places/place_index.dart';
import 'package:zerotrust_gallery/places/place_names.dart';
import 'package:zerotrust_gallery/shared/shared_album.dart';
import 'package:zerotrust_gallery/shared/shared_albums.dart';
import 'package:zerotrust_gallery/shared/shared_files.dart';
import 'package:zerotrust_gallery/viewer/share_out.dart';

/// A small real PNG, so pictures render in tests.
final Uint8List testPng = Uint8List.fromList(
  img.encodePng(
    img.Image(width: 4, height: 4)..clear(img.ColorRgb8(120, 90, 200)),
  ),
);

/// A small real JPEG.
final Uint8List testJpeg = Uint8List.fromList(
  img.encodeJpg(
    img.Image(width: 8, height: 8)..clear(img.ColorRgb8(10, 200, 30)),
  ),
);

/// A real file holding a small JPEG, as a phone photo's file.
File tempPhotoFile() => File(
  '${Directory.systemTemp.createTempSync('zt_gallery_photo').path}/p.jpg',
)..writeAsBytesSync(testJpeg);

/// Lets work on real files finish in a widget test: file reads and
/// writes only move on in real time, and what follows each of them only
/// when the test pumps, so both take turns until things are still.
Future<void> settleFiles(WidgetTester tester) async {
  for (var i = 0; i < 80; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 4)),
    );
    await tester.pump(const Duration(milliseconds: 10));
  }
  await tester.pumpAndSettle();
}

/// A new empty folder for a test's trash.
Directory tempTrashDir() => Directory.systemTemp.createTempSync('zt_trash');

class FakePhoneLibrary implements PhoneLibrary {
  FakePhoneLibrary({this.items = const [], this.granted = PhoneAccess.all});

  List<PhoneMedia> items;
  PhoneAccess granted;
  PhoneAccess afterAsking = PhoneAccess.all;
  int asked = 0;
  int settingsOpened = 0;
  final deleted = <String>[];
  final saved = <String>[];
  final _changes = StreamController<void>.broadcast();

  @override
  Future<PhoneAccess> access() async => granted;

  @override
  Future<PhoneAccess> requestAccess() async {
    asked++;
    granted = afterAsking;
    return granted;
  }

  @override
  Future<List<PhoneFolder>> folders() async {
    final byFolder = <String, int>{};
    for (final m in items) {
      byFolder[m.folder ?? ''] = (byFolder[m.folder ?? ''] ?? 0) + 1;
    }
    return [
      PhoneFolder(id: 'all', name: 'All', count: items.length, isAll: true),
      for (final e in byFolder.entries)
        PhoneFolder(id: e.key, name: e.key, count: e.value),
    ];
  }

  @override
  Future<List<PhoneMedia>> media({PhoneFolder? folder}) async => [
    for (final m in items)
      if (folder == null || folder.isAll || m.folder == folder.id) m,
  ];

  @override
  ImageProvider thumbnail(PhoneMedia m, {int size = 256}) =>
      MemoryImage(testPng);

  @override
  ImageProvider image(PhoneMedia m) => MemoryImage(testPng);

  @override
  Future<Uint8List?> thumbnailBytes(PhoneMedia m, {int size = 512}) async =>
      testJpeg;

  /// A video's file; null: none can be read.
  File? videoFile;

  /// Every photo and video reads as this file (the trash copies it).
  File? anyFile;

  /// Whether Android's "delete these?" is answered with no.
  bool refuseDelete = false;

  @override
  Future<File?> file(PhoneMedia m) async => anyFile ?? videoFile;

  @override
  Future<Uint8List?> bytes(PhoneMedia m) async => testJpeg;

  @override
  Future<Uint8List?> plainJpeg(PhoneMedia m) async => testJpeg;

  @override
  Future<Set<String>> delete(List<PhoneMedia> list) async {
    if (refuseDelete) return {};
    deleted.addAll(list.map((m) => m.id));
    items = [
      for (final m in items)
        if (!deleted.contains(m.id)) m,
    ];
    _changes.add(null);
    return {for (final m in list) m.id};
  }

  /// The names and sizes of the photos saved with a name (edited copies).
  final savedNames = <String>[];
  final savedBytes = <Uint8List>[];

  @override
  Future<void> savePhoto(
    Uint8List jpeg, {
    required DateTime takenAt,
    String? name,
  }) async {
    saved.add('photo');
    savedBytes.add(jpeg);
    if (name != null) savedNames.add(name);
  }

  /// What came back from the trash: (name, folder).
  final restored = <(String, String?)>[];

  /// Whether putting files back fails.
  bool restoreFails = false;

  @override
  Future<void> restore(
    File file, {
    required String name,
    required bool isVideo,
    required DateTime takenAt,
    String? relativePath,
  }) async {
    if (restoreFails || !file.existsSync()) throw StateError('no');
    restored.add((name, relativePath));
    items = [
      ...items,
      PhoneMedia(
        id: 'restored_${restored.length}',
        isVideo: isVideo,
        takenAt: takenAt,
        name: name,
        relativePath: relativePath,
      ),
    ];
    _changes.add(null);
  }

  @override
  Future<void> saveVideo(File file, {required DateTime takenAt}) async =>
      saved.add('video');

  /// Where photos were taken, by id.
  Map<String, (double, double)> locations = {};

  /// Whether the person lets the app read the place inside photos.
  bool placeGranted = false;
  bool placeAfterAsking = true;
  int placeAsked = 0;

  @override
  Future<bool> placeAccess() async => placeGranted;

  @override
  Future<bool> requestPlaceAccess() async {
    placeAsked++;
    return placeGranted = placeAfterAsking;
  }

  /// How many photos were asked for their place.
  int locationReads = 0;

  @override
  Future<(double, double)?> location(PhoneMedia m) async {
    locationReads++;
    return placeGranted ? locations[m.id] : null;
  }

  @override
  Future<void> pickMore() async {}

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Stream<void> get changes => _changes.stream;
}

class FakeAccountStore implements AccountPhotoStore {
  FakeAccountStore({this.items = const [], this.albumList = const []});

  List<CameraMedia> items;
  List<CameraAlbum> albumList;
  final reads = <String>[];

  @override
  Future<List<CameraMedia>> media() async => [...items];

  @override
  Future<List<CameraAlbum>> albums() async => [...albumList];

  @override
  Future<Uint8List> read(ZtAttachmentRef ref) async {
    reads.add(ref.id);
    return testPng;
  }

  @override
  Stream<void> get changes => const Stream.empty();
}

ZtAttachmentRef fileRef(String id) =>
    ZtAttachmentRef(id: id, key: Uint8List(32), size: testPng.length);

CameraMedia cameraMedia(
  String id,
  DateTime takenAt, {
  bool video = false,
  List<String> albums = const [],
}) => CameraMedia(
  id: id,
  type: video ? 'video' : 'photo',
  mime: video ? 'video/mp4' : 'image/jpeg',
  takenAt: takenAt,
  size: 2500000,
  file: fileRef('f$id'),
  thumb: fileRef('t$id'),
  albums: albums,
);

PhoneMedia phoneMedia(
  String id,
  DateTime takenAt, {
  bool video = false,
  String folder = 'Camera',
}) => PhoneMedia(
  id: id,
  isVideo: video,
  takenAt: takenAt,
  width: 4000,
  height: 3000,
  name: video ? 'VID_$id.mp4' : 'IMG_$id.jpg',
  folder: folder,
  relativePath: 'DCIM/$folder/',
  duration: video ? const Duration(seconds: 7) : Duration.zero,
);

const me = '00000000-0000-4000-8000-00000000000a';
const friend = '00000000-0000-4000-8000-00000000000b';

/// A member of a shared album (the identity is never checked here).
SpaceMember member(String userId, String name, {bool admin = false}) =>
    SpaceMember(
      userId: userId,
      name: name,
      identity: ZtPublicIdentity(
        dhPublic: Uint8List(32),
        signPublic: Uint8List(32),
      ),
      role: admin ? SpaceRole.admin : SpaceRole.member,
    );

SharedPhoto sharedPhoto(
  String id,
  String owner,
  DateTime takenAt, {
  bool video = false,
}) => SharedPhoto(
  id: id,
  owner: owner,
  isVideo: video,
  mime: video ? 'video/mp4' : 'image/jpeg',
  takenAt: takenAt,
  addedAt: takenAt,
  size: 1200000,
  files: [fileRef('f$id')],
  thumb: fileRef('t$id'),
  width: 4000,
  height: 3000,
  duration: video ? const Duration(seconds: 12) : Duration.zero,
);

SharedAlbum sharedAlbum(
  String spaceId,
  String name, {
  List<SharedPhoto> photos = const [],
  bool admin = true,
  bool waiting = false,
  String? joinCode,
}) => SharedAlbum(
  spaceId: spaceId,
  name: name,
  isAdmin: admin,
  members: waiting
      ? const []
      : [member(me, 'Me', admin: admin), member(friend, 'Dana')],
  photos: photos,
  waiting: waiting,
  joinCode: joinCode,
);

/// Shared albums without spaces or a server: records what the screens ask.
class FakeSharedAlbums extends SharedAlbumsController {
  FakeSharedAlbums([this.initial = const SharedAlbumsState()]);

  final SharedAlbumsState initial;
  final added = <(String, int, int)>[];
  final deleted = <String>[];
  final renamed = <String>[];
  final stopped = <String>[];
  final createdNames = <(String, String)>[];

  @override
  SharedAlbumsState build() => initial;

  @override
  Future<void> reload() async {}

  @override
  Future<String> create({required String name, required String myName}) async {
    createdNames.add((name, myName));
    const id = 'new-album';
    state = SharedAlbumsState(
      albums: [...state.albums, sharedAlbum(id, name)],
      available: true,
      ready: true,
      myUserId: me,
    );
    return id;
  }

  @override
  Future<void> rename(String spaceId, String name) async => renamed.add(name);

  @override
  Future<int> addPhotos(String spaceId, List<NewSharedPhoto> photos) async {
    added.add((spaceId, photos.length, photos.where((p) => p.isVideo).length));
    return 0;
  }

  @override
  Future<void> deletePhoto(String spaceId, SharedPhoto photo) async =>
      deleted.add(photo.id);

  @override
  Future<void> stopWaiting(String spaceId) async => stopped.add(spaceId);
}

/// Every shared file reads as a small picture.
class FakeSharedFiles implements SharedFiles {
  final reads = <String>[];

  @override
  Future<ZtAttachmentRef> put(
    String spaceId,
    Uint8List bytes, {
    String? mime,
  }) async => fileRef('put${bytes.length}');

  @override
  Future<void> flush(String spaceId) async {}

  @override
  Future<Uint8List> read(
    String spaceId,
    String owner,
    ZtAttachmentRef ref,
  ) async {
    reads.add(ref.id);
    return testPng;
  }

  @override
  Future<void> delete(String spaceId, Iterable<ZtAttachmentRef> refs) async {}

  @override
  Future<void> sweep(String spaceId) async {}
}

/// Signed in with shared albums up, holding [albums].
SharedAlbumsState albumsState(List<SharedAlbum> albums) => SharedAlbumsState(
  albums: albums,
  available: true,
  ready: true,
  myUserId: me,
);

/// The name shown to others, kept in memory.
class FakeSharingName extends ZtSharingName {
  FakeSharingName(super.ref);

  String name = '';

  @override
  Future<String> read() async => name;

  @override
  Future<void> save(String name) async => this.name = name;
}

/// Nobody is signed in, which is how Gallery starts.
class SignedOutBackend implements AccountBackend {
  @override
  String? get currentUserId => null;
  @override
  String? get currentEmail => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const hebrew = Locale('he');

/// A few cities, in the format of the bundled list.
final PlaceNames testPlaces = PlaceNames.parse(
  utf8.encode(
    [
      'Haifa\tחיפה\t\tIL\t32.8130\t34.9993\t0',
      'Tel Aviv\tתל אביב-יפו\t\tIL\t32.0809\t34.7806\t1',
      'Ramat Gan\tרמת גן\t\tIL\t32.0823\t34.8107\t0',
      'Paris\tפריז\t\tFR\t48.8534\t2.3488\t1',
      'Yoqne‘am ‘Illit\tיוקנעם עילית\tyoqneam illit\tIL\t32.6594\t35.1050\t0',
      '#',
      'FR\tFrance\tצרפת',
      'IL\tIsrael\tישראל',
    ].join('\n'),
  ),
);

/// The trash of the tests that don't bring their own: an empty folder.
final Directory _trashDir = Directory.systemTemp.createTempSync(
  'zt_gallery_trash',
);

/// One screen inside the app's theme and languages, on fakes.
Widget testApp({
  required Widget home,
  FakePhoneLibrary? library,
  FakeAccountStore? account,
  bool signedIn = false,
  Locale? locale,
  List<Override> overrides = const [],
  List<List<String>>? shared,
  FakeSharedAlbums? albums,
  Directory? trashDir,
  File? placeFile,
}) => ProviderScope(
  overrides: [
    ...overrides,
    sharedAlbumsProvider.overrideWith(() => albums ?? FakeSharedAlbums()),
    sharedFilesProvider.overrideWithValue(FakeSharedFiles()),
    ztSharingNameProvider.overrideWith(FakeSharingName.new),
    ztAppConfigProvider.overrideWithValue(galleryAppConfig),
    ztPreferencesStoreProvider.overrideWithValue(InMemoryPreferencesStore()),
    accountServiceProvider.overrideWithValue(
      AccountService(SignedOutBackend()),
    ),
    phoneLibraryProvider.overrideWithValue(library ?? FakePhoneLibrary()),
    accountPhotoStoreProvider.overrideWithValue(account ?? FakeAccountStore()),
    signedInProvider.overrideWithValue(signedIn),
    accountOpenProvider.overrideWithValue(signedIn),
    shareFilesProvider.overrideWithValue((paths) async => shared?.add(paths)),
    outgoingDirProvider.overrideWithValue(
      () async => Directory.systemTemp.createTempSync('zt_gallery_share'),
    ),
    trashDirProvider.overrideWithValue(() async => trashDir ?? _trashDir),
    placeNamesProvider.overrideWith((ref) async => testPlaces),
    placeFileProvider.overrideWithValue(
      () async =>
          placeFile ?? File('${_trashDir.path}/../zt_places_unused.json'),
    ),
  ],
  child: MaterialApp(
    theme: ZtTheme.light(accent: galleryAccent),
    locale: locale,
    supportedLocales: ZtLanguages.supported,
    localizationsDelegates: const [AppL10n.delegate, ...ZtLanguages.delegates],
    home: home,
  ),
);
