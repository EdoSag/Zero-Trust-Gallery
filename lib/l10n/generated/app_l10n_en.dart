// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppL10nEn extends AppL10n {
  AppL10nEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'ZT Gallery';

  @override
  String get settings => 'Settings';

  @override
  String get photosTab => 'Photos';

  @override
  String get albumsTab => 'Albums';

  @override
  String get accountTab => 'Account';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get photo => 'Photo';

  @override
  String get video => 'Video';

  @override
  String get share => 'Share';

  @override
  String get delete => 'Delete';

  @override
  String get cancel => 'Cancel';

  @override
  String get details => 'Details';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get signIn => 'Sign in or create an account';

  @override
  String selectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '1 selected',
    );
    return '$_temp0';
  }

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'Empty',
    );
    return '$_temp0';
  }

  @override
  String megabytes(String amount) {
    return '$amount MB';
  }

  @override
  String get accessTitle => 'See your photos here';

  @override
  String get accessBody =>
      'ZT Gallery shows the photos and videos on this phone. They stay on the phone: nothing is uploaded unless you choose to.';

  @override
  String get allowAccess => 'Allow access';

  @override
  String get somePhotosTitle => 'Only some photos';

  @override
  String get somePhotosBody =>
      'You let ZT Gallery see only the photos you picked.';

  @override
  String get pickMore => 'Pick more';

  @override
  String get noPhotos => 'No photos or videos on this phone yet.';

  @override
  String get photosCantLoad =>
      'The photos couldn\'t be read. Try again in a moment.';

  @override
  String get onThisPhone => 'On this phone';

  @override
  String get inYourAccount => 'In your account';

  @override
  String get inYourAccountEncrypted => 'In your account, end-to-end encrypted';

  @override
  String get untitledAlbum => 'Untitled album';

  @override
  String get detailName => 'Name';

  @override
  String get detailSize => 'Size';

  @override
  String get detailLength => 'Length';

  @override
  String get detailFolder => 'Folder';

  @override
  String get detailWhere => 'Kept';

  @override
  String get detailFileSize => 'File size';

  @override
  String get detailCopy => 'Copy';

  @override
  String get spaceSaverCopy => 'Smaller copy (space saver)';

  @override
  String get videoCantPlay => 'This video can\'t be played.';

  @override
  String get shareFailed => 'Nothing could be shared.';

  @override
  String get shareVideoTitle => 'Share the video as it is?';

  @override
  String get shareVideoBody =>
      'Photos are shared without where, when and on which phone they were taken. Videos are shared as they are, so they may still say where they were filmed.';

  @override
  String get shareAnyway => 'Share';

  @override
  String get saveToPhone => 'Save to phone';

  @override
  String get savedToPhone => 'Saved to this phone (ZT Gallery folder).';

  @override
  String get saveFailed => 'It couldn\'t be saved to this phone.';

  @override
  String get accountSignedOutTitle => 'Your encrypted photos';

  @override
  String get accountSignedOutBody =>
      'Sign in with your Zero-Trust account to see the photos you back up with ZT Camera. They are encrypted on your phone before they leave it: nobody else can see them, not even us.';

  @override
  String get accountEmptyTitle => 'Nothing in your account yet';

  @override
  String get accountEmptyBody =>
      'Photos you back up from ZT Camera\'s Private vault show here, on every phone you sign in on.';

  @override
  String get accountCantLoadTitle => 'Your account\'s photos couldn\'t be read';

  @override
  String get accountCantLoadBody => 'Check the connection and try again.';

  @override
  String get photoAccess => 'Photo access';

  @override
  String get photoAccessAll => 'All photos and videos';

  @override
  String get photoAccessSome => 'Only the photos you picked';

  @override
  String get photoAccessNone => 'Not allowed';

  @override
  String get cleanShareTitle => 'Clean sharing';

  @override
  String get cleanShareBody =>
      'Photos you share leave without where, when and on which phone they were taken.';

  @override
  String get sharingTab => 'Sharing';

  @override
  String get sharedSignedOutTitle => 'Shared albums';

  @override
  String get sharedSignedOutBody =>
      'Sign in with your Zero-Trust account to share albums with family and friends. Shared albums are end-to-end encrypted: only the people in an album can see its photos, not even us.';

  @override
  String get sharedUnavailable =>
      'Shared albums can\'t be reached right now. Check the connection and try again.';

  @override
  String get sharedEmptyTitle => 'No shared albums yet';

  @override
  String get sharedEmptyBody =>
      'Make an album and invite people with a link or a QR code. Everyone in it sees its photos and can add their own.';

  @override
  String get newSharedAlbum => 'New shared album';

  @override
  String get joinSharedAlbum => 'Join with a link';

  @override
  String get albumNameTitle => 'Name the album';

  @override
  String get albumNameHint => 'Album name';

  @override
  String get create => 'Create';

  @override
  String get save => 'Save';

  @override
  String get rename => 'Rename';

  @override
  String get people => 'People';

  @override
  String get addPhotos => 'Add photos';

  @override
  String get fromThisPhone => 'From this phone';

  @override
  String get fromYourAccount => 'From your account';

  @override
  String addSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count',
      zero: 'Add',
    );
    return '$_temp0';
  }

  @override
  String addingPhotos(int done, int total) {
    return 'Adding $done of $total…';
  }

  @override
  String photosAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count added to the album',
      one: '1 added to the album',
    );
    return '$_temp0';
  }

  @override
  String someNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count couldn\'t be added. Try them again.',
      one: '1 couldn\'t be added. Try it again.',
    );
    return '$_temp0';
  }

  @override
  String get addVideoTitle => 'Add the video as it is?';

  @override
  String get addVideoBody =>
      'Photos are added without where, when and on which phone they were taken. Videos are added as they are, so they may still say where they were filmed.';

  @override
  String get addAnyway => 'Add';

  @override
  String get waitingTitle => 'Waiting to be let in';

  @override
  String get waitingBody =>
      'Ask the person who invited you to let you in. First compare this code with the one on their phone:';

  @override
  String get stopWaiting => 'Stop waiting';

  @override
  String get albumEmptyTitle => 'Nothing here yet';

  @override
  String get albumEmptyBody =>
      'Add photos from this phone or your account, and invite people to add theirs.';

  @override
  String get invitePeople => 'Invite people';

  @override
  String get sharedAlbumDescription =>
      'Everyone in this album sees all its photos and can add their own. Only whoever added a photo can remove it. When someone leaves, what they added leaves with them.';

  @override
  String memberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String get detailAddedBy => 'Added by';

  @override
  String get detailAdded => 'Added';

  @override
  String get inSharedAlbumEncrypted =>
      'In a shared album, end-to-end encrypted';

  @override
  String get removeFromAlbum => 'Remove from album';

  @override
  String get removePhotoTitle => 'Remove it from the album?';

  @override
  String get removePhotoBody =>
      'It is removed for everyone in the album. A copy on your phone or in your account stays.';

  @override
  String get remove => 'Remove';

  @override
  String get removedFromAlbum => 'Removed from the album.';

  @override
  String get chooseSharedAlbum => 'Add to a shared album';

  @override
  String get addToSharedAlbum => 'Add to shared album';

  @override
  String get signInToShare =>
      'Sign in with your Zero-Trust account to share albums.';

  @override
  String get someone => 'Someone';

  @override
  String get nothingToPick => 'Nothing to pick here.';

  @override
  String get favourites => 'Favourites';

  @override
  String get addToFavourites => 'Add to favourites';

  @override
  String get removeFromFavourites => 'Remove from favourites';

  @override
  String get noFavourites =>
      'No favourites yet. Tap the heart on a photo to keep it here.';

  @override
  String get trash => 'Trash';

  @override
  String get moveToTrash => 'Move to trash';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count moved to the trash. They stay there for 30 days.',
      one: 'Moved to the trash. It stays there for 30 days.',
    );
    return '$_temp0';
  }

  @override
  String trashSomeFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count items couldn\'t be moved to the trash and stayed on the phone.',
      one: '1 item couldn\'t be moved to the trash and stayed on the phone.',
    );
    return '$_temp0';
  }

  @override
  String get trashEmpty => 'The trash is empty';

  @override
  String get trashInfo =>
      'Photos and videos you delete wait here for 30 days, then they are deleted for good. The trash is kept on this phone only.';

  @override
  String get restore => 'Restore';

  @override
  String get restored => 'Put back on the phone';

  @override
  String restoreFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items couldn\'t be put back. Try again.',
      one: '1 item couldn\'t be put back. Try again.',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'Delete forever';

  @override
  String get deleteForeverTitle => 'Delete forever?';

  @override
  String deleteForeverBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'These $count items can\'t be brought back afterwards.',
      one: 'This item can\'t be brought back afterwards.',
    );
    return '$_temp0';
  }

  @override
  String get emptyTrash => 'Empty trash';

  @override
  String get emptyTrashBody =>
      'Everything in the trash is deleted for good. This can\'t be undone.';

  @override
  String daysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
      zero: 'Last day',
    );
    return '$_temp0';
  }

  @override
  String get inTrash => 'In the trash';

  @override
  String get onThisDay => 'On this day';

  @override
  String yearsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years ago',
      one: '1 year ago',
    );
    return '$_temp0';
  }

  @override
  String get edit => 'Edit';

  @override
  String get editCrop => 'Crop';

  @override
  String get editLight => 'Light';

  @override
  String get editRotate => 'Rotate';

  @override
  String get editStraighten => 'Straighten';

  @override
  String get editBrightness => 'Brightness';

  @override
  String get editContrast => 'Contrast';

  @override
  String get editSaturation => 'Colour';

  @override
  String get editReset => 'Reset';

  @override
  String get editSaveCopy => 'Save copy';

  @override
  String get editSaved => 'Saved as a new photo. The original is unchanged.';

  @override
  String get editSaveFailed => 'The photo couldn\'t be saved. Try again.';

  @override
  String get editCantOpen => 'This photo can\'t be edited.';

  @override
  String get aspectFree => 'Free';

  @override
  String get aspectOriginal => 'Original';

  @override
  String get aspectSquare => 'Square';

  @override
  String get search => 'Search';

  @override
  String get searchHint => 'Search your photos';

  @override
  String get searchClear => 'Clear';

  @override
  String get searchDates => 'Pick dates';

  @override
  String get searchNothing =>
      'Nothing found. Try a year, a month, an album or a file name.';

  @override
  String searchFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count found',
      one: '1 found',
    );
    return '$_temp0';
  }

  @override
  String get searchTips =>
      'Search by date, album, file name or place, for example \"2024\", \"august 2023\", \"21 nov\" or \"screenshots\". The search runs on this phone; nothing is sent anywhere.';

  @override
  String get searchKinds => 'Kind';

  @override
  String get searchVideos => 'Videos';

  @override
  String get searchVideosWord => 'videos';

  @override
  String get searchFavouritesWord => 'favourites';

  @override
  String get searchYears => 'Years';

  @override
  String get searchPlaces => 'Places';

  @override
  String get detailPlace => 'Place';

  @override
  String get placeSearchTitle => 'Search by place';

  @override
  String get placeSearchBody =>
      'ZT Gallery can read where your photos were taken and name the city, so you can search for \"Haifa\" or \"Italy\". Android will ask to let it read the place inside photos. The places are worked out from a city list inside the app and kept on this phone only; nothing is sent anywhere.';

  @override
  String get placeSearchOn => 'Turn on';

  @override
  String get placeSearchRefused =>
      'Without access to the place inside photos, search by place stays off.';

  @override
  String get placeSearchSetting =>
      'Reads where photos were taken, on this phone only. Turning it off forgets the places.';

  @override
  String placesReading(int read, int total) {
    return 'Reading places: $read of $total';
  }

  @override
  String get placesNone =>
      'No places found yet. Photos carry a place only when the camera saved one.';
}
