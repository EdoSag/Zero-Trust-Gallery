// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_l10n.dart';

// ignore_for_file: type=lint

/// The translations for Hebrew (`he`).
class AppL10nHe extends AppL10n {
  AppL10nHe([String locale = 'he']) : super(locale);

  @override
  String get appTitle => 'ZT גלריה';

  @override
  String get settings => 'הגדרות';

  @override
  String get photosTab => 'תמונות';

  @override
  String get albumsTab => 'אלבומים';

  @override
  String get accountTab => 'חשבון';

  @override
  String get today => 'היום';

  @override
  String get yesterday => 'אתמול';

  @override
  String get photo => 'תמונה';

  @override
  String get video => 'סרטון';

  @override
  String get share => 'שיתוף';

  @override
  String get delete => 'מחיקה';

  @override
  String get cancel => 'ביטול';

  @override
  String get details => 'פרטים';

  @override
  String get play => 'הפעלה';

  @override
  String get pause => 'השהיה';

  @override
  String get signIn => 'כניסה או יצירת חשבון';

  @override
  String selectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'נבחרו $count',
      one: 'נבחר פריט אחד',
    );
    return '$_temp0';
  }

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count פריטים',
      one: 'פריט אחד',
      zero: 'ריק',
    );
    return '$_temp0';
  }

  @override
  String megabytes(String amount) {
    return '$amount MB';
  }

  @override
  String get accessTitle => 'התמונות שלך, כאן';

  @override
  String get accessBody =>
      'ZT גלריה מציגה את התמונות והסרטונים שבטלפון. הם נשארים בטלפון: שום דבר לא עולה לרשת אלא אם בחרת בכך.';

  @override
  String get allowAccess => 'מתן גישה';

  @override
  String get somePhotosTitle => 'רק חלק מהתמונות';

  @override
  String get somePhotosBody => 'נתת ל-ZT גלריה לראות רק את התמונות שבחרת.';

  @override
  String get pickMore => 'בחירת עוד';

  @override
  String get noPhotos => 'עדיין אין תמונות או סרטונים בטלפון.';

  @override
  String get photosCantLoad =>
      'לא ניתן היה לקרוא את התמונות. כדאי לנסות שוב בעוד רגע.';

  @override
  String get onThisPhone => 'בטלפון הזה';

  @override
  String get inYourAccount => 'בחשבון שלך';

  @override
  String get inYourAccountEncrypted => 'בחשבון שלך, בהצפנה מקצה לקצה';

  @override
  String get untitledAlbum => 'אלבום ללא שם';

  @override
  String get detailName => 'שם';

  @override
  String get detailSize => 'מידות';

  @override
  String get detailLength => 'אורך';

  @override
  String get detailFolder => 'תיקייה';

  @override
  String get detailWhere => 'שמור';

  @override
  String get detailFileSize => 'גודל הקובץ';

  @override
  String get detailCopy => 'עותק';

  @override
  String get spaceSaverCopy => 'עותק קטן יותר (חיסכון במקום)';

  @override
  String get videoCantPlay => 'לא ניתן להפעיל את הסרטון הזה.';

  @override
  String get shareFailed => 'לא ניתן היה לשתף דבר.';

  @override
  String get shareVideoTitle => 'לשתף את הסרטון כמו שהוא?';

  @override
  String get shareVideoBody =>
      'תמונות משותפות בלי המקום, הזמן והטלפון שבו צולמו. סרטונים משותפים כמו שהם, כך שייתכן שעדיין יופיע בהם איפה צולמו.';

  @override
  String get shareAnyway => 'שיתוף';

  @override
  String get saveToPhone => 'שמירה בטלפון';

  @override
  String get savedToPhone => 'נשמר בטלפון הזה (בתיקייה ZT Gallery).';

  @override
  String get saveFailed => 'לא ניתן היה לשמור בטלפון הזה.';

  @override
  String get accountSignedOutTitle => 'התמונות המוצפנות שלך';

  @override
  String get accountSignedOutBody =>
      'אפשר להיכנס עם חשבון Zero-Trust כדי לראות את התמונות שגיבית עם ZT מצלמה. הן מוצפנות בטלפון לפני שהן יוצאות ממנו: אף אחד אחר לא יכול לראות אותן, גם לא אנחנו.';

  @override
  String get accountEmptyTitle => 'עדיין אין כלום בחשבון';

  @override
  String get accountEmptyBody =>
      'תמונות שגיבית מהכספת הפרטית של ZT מצלמה יופיעו כאן, בכל טלפון שנכנסת בו.';

  @override
  String get accountCantLoadTitle => 'לא ניתן היה לקרוא את התמונות שבחשבון';

  @override
  String get accountCantLoadBody => 'כדאי לבדוק את החיבור ולנסות שוב.';

  @override
  String get photoAccess => 'גישה לתמונות';

  @override
  String get photoAccessAll => 'כל התמונות והסרטונים';

  @override
  String get photoAccessSome => 'רק התמונות שבחרת';

  @override
  String get photoAccessNone => 'לא ניתנה';

  @override
  String get cleanShareTitle => 'שיתוף נקי';

  @override
  String get cleanShareBody =>
      'תמונות שמשתפים יוצאות בלי המקום, הזמן והטלפון שבו צולמו.';

  @override
  String get sharingTab => 'שיתוף';

  @override
  String get sharedSignedOutTitle => 'אלבומים משותפים';

  @override
  String get sharedSignedOutBody =>
      'אפשר להיכנס עם חשבון Zero-Trust כדי לשתף אלבומים עם משפחה וחברים. אלבומים משותפים מוצפנים מקצה לקצה: רק האנשים שבאלבום יכולים לראות את התמונות שבו, גם לא אנחנו.';

  @override
  String get sharedUnavailable =>
      'אין גישה לאלבומים המשותפים כרגע. כדאי לבדוק את החיבור ולנסות שוב.';

  @override
  String get sharedEmptyTitle => 'עדיין אין אלבומים משותפים';

  @override
  String get sharedEmptyBody =>
      'אפשר ליצור אלבום ולהזמין אנשים בקישור או בקוד QR. כל מי שבאלבום רואה את התמונות שבו ויכול להוסיף משלו.';

  @override
  String get newSharedAlbum => 'אלבום משותף חדש';

  @override
  String get joinSharedAlbum => 'הצטרפות בקישור';

  @override
  String get albumNameTitle => 'שם לאלבום';

  @override
  String get albumNameHint => 'שם האלבום';

  @override
  String get create => 'יצירה';

  @override
  String get save => 'שמירה';

  @override
  String get rename => 'שינוי שם';

  @override
  String get people => 'אנשים';

  @override
  String get addPhotos => 'הוספת תמונות';

  @override
  String get fromThisPhone => 'מהטלפון הזה';

  @override
  String get fromYourAccount => 'מהחשבון שלך';

  @override
  String addSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'הוספת $count',
      zero: 'הוספה',
    );
    return '$_temp0';
  }

  @override
  String addingPhotos(int done, int total) {
    return 'מוסיפים $done מתוך $total…';
  }

  @override
  String photosAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count פריטים נוספו לאלבום',
      one: 'פריט אחד נוסף לאלבום',
    );
    return '$_temp0';
  }

  @override
  String someNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'לא ניתן היה להוסיף $count פריטים. אפשר לנסות שוב.',
      one: 'לא ניתן היה להוסיף פריט אחד. אפשר לנסות שוב.',
    );
    return '$_temp0';
  }

  @override
  String get addVideoTitle => 'להוסיף את הסרטון כמו שהוא?';

  @override
  String get addVideoBody =>
      'תמונות נוספות בלי המקום, הזמן והטלפון שבו צולמו. סרטונים נוספים כמו שהם, כך שייתכן שעדיין יופיע בהם איפה צולמו.';

  @override
  String get addAnyway => 'הוספה';

  @override
  String get waitingTitle => 'ממתינים לאישור';

  @override
  String get waitingBody =>
      'צריך לבקש ממי שהזמין אותך לאשר את ההצטרפות. קודם כדאי להשוות את הקוד הזה לקוד שבטלפון שלו:';

  @override
  String get stopWaiting => 'הפסקת ההמתנה';

  @override
  String get albumEmptyTitle => 'עדיין אין כאן כלום';

  @override
  String get albumEmptyBody =>
      'אפשר להוסיף תמונות מהטלפון הזה או מהחשבון, ולהזמין אנשים להוסיף משלהם.';

  @override
  String get invitePeople => 'הזמנת אנשים';

  @override
  String get sharedAlbumDescription =>
      'כל מי שבאלבום רואה את כל התמונות שבו ויכול להוסיף משלו. רק מי שהוסיף תמונה יכול להסיר אותה. כשמישהו עוזב, מה שהוסיף עוזב איתו.';

  @override
  String memberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count אנשים',
      one: 'אדם אחד',
    );
    return '$_temp0';
  }

  @override
  String get detailAddedBy => 'נוסף על ידי';

  @override
  String get detailAdded => 'נוסף';

  @override
  String get inSharedAlbumEncrypted => 'באלבום משותף, מוצפן מקצה לקצה';

  @override
  String get removeFromAlbum => 'הסרה מהאלבום';

  @override
  String get removePhotoTitle => 'להסיר מהאלבום?';

  @override
  String get removePhotoBody =>
      'הפריט יוסר אצל כל מי שבאלבום. עותק בטלפון או בחשבון שלך נשאר.';

  @override
  String get remove => 'הסרה';

  @override
  String get removedFromAlbum => 'הוסר מהאלבום.';

  @override
  String get chooseSharedAlbum => 'הוספה לאלבום משותף';

  @override
  String get addToSharedAlbum => 'הוספה לאלבום משותף';

  @override
  String get signInToShare =>
      'כדי לשתף אלבומים צריך להיכנס עם חשבון Zero-Trust.';

  @override
  String get someone => 'מישהו';

  @override
  String get nothingToPick => 'אין כאן מה לבחור.';

  @override
  String get favourites => 'מועדפים';

  @override
  String get addToFavourites => 'הוספה למועדפים';

  @override
  String get removeFromFavourites => 'הסרה מהמועדפים';

  @override
  String get noFavourites =>
      'אין עדיין מועדפים. הקישו על הלב בתמונה כדי לשמור אותה כאן.';

  @override
  String get trash => 'אשפה';

  @override
  String get moveToTrash => 'העברה לאשפה';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count הועברו לאשפה. יישארו שם 30 יום.',
      one: 'הועבר לאשפה. יישאר שם 30 יום.',
    );
    return '$_temp0';
  }

  @override
  String trashSomeFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count פריטים לא הועברו לאשפה ונשארו בטלפון.',
      one: 'פריט אחד לא הועבר לאשפה ונשאר בטלפון.',
    );
    return '$_temp0';
  }

  @override
  String get trashEmpty => 'האשפה ריקה';

  @override
  String get trashInfo =>
      'תמונות וסרטונים שמחקתם ממתינים כאן 30 יום, ואז נמחקים לצמיתות. האשפה נשמרת בטלפון הזה בלבד.';

  @override
  String get restore => 'שחזור';

  @override
  String get restored => 'הוחזר לטלפון';

  @override
  String restoreFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count פריטים לא הוחזרו. נסו שוב.',
      one: 'פריט אחד לא הוחזר. נסו שוב.',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'מחיקה לצמיתות';

  @override
  String get deleteForeverTitle => 'למחוק לצמיתות?';

  @override
  String deleteForeverBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'לא ניתן יהיה לשחזר את $count הפריטים האלה.',
      one: 'לא ניתן יהיה לשחזר את הפריט הזה.',
    );
    return '$_temp0';
  }

  @override
  String get emptyTrash => 'ריקון האשפה';

  @override
  String get emptyTrashBody =>
      'כל מה שבאשפה יימחק לצמיתות. אי אפשר לבטל את הפעולה.';

  @override
  String daysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'נותרו $count ימים',
      one: 'נותר יום אחד',
      zero: 'יום אחרון',
    );
    return '$_temp0';
  }

  @override
  String get inTrash => 'באשפה';

  @override
  String get onThisDay => 'ביום הזה';

  @override
  String yearsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'לפני $count שנים',
      two: 'לפני שנתיים',
      one: 'לפני שנה',
    );
    return '$_temp0';
  }

  @override
  String get edit => 'עריכה';

  @override
  String get editCrop => 'חיתוך';

  @override
  String get editLight => 'אור';

  @override
  String get editRotate => 'סיבוב';

  @override
  String get editStraighten => 'יישור';

  @override
  String get editBrightness => 'בהירות';

  @override
  String get editContrast => 'ניגודיות';

  @override
  String get editSaturation => 'צבע';

  @override
  String get editReset => 'איפוס';

  @override
  String get editSaveCopy => 'שמירת עותק';

  @override
  String get editSaved => 'נשמר כתמונה חדשה. המקור לא השתנה.';

  @override
  String get editSaveFailed => 'לא ניתן היה לשמור את התמונה. נסו שוב.';

  @override
  String get editCantOpen => 'לא ניתן לערוך את התמונה הזאת.';

  @override
  String get aspectFree => 'חופשי';

  @override
  String get aspectOriginal => 'מקורי';

  @override
  String get aspectSquare => 'ריבוע';

  @override
  String get search => 'חיפוש';

  @override
  String get searchHint => 'חיפוש בתמונות';

  @override
  String get searchClear => 'ניקוי';

  @override
  String get searchDates => 'בחירת תאריכים';

  @override
  String get searchNothing => 'לא נמצא דבר. נסו שנה, חודש, אלבום או שם קובץ.';

  @override
  String searchFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'נמצאו $count',
      one: 'נמצא אחד',
    );
    return '$_temp0';
  }

  @override
  String get searchTips =>
      'חפשו לפי תאריך, אלבום, שם קובץ או מקום, למשל \"2024\", \"אוגוסט 2023\", \"21 בנובמבר\" או \"screenshots\". החיפוש נעשה בטלפון הזה; דבר לא נשלח לשום מקום.';

  @override
  String get searchKinds => 'סוג';

  @override
  String get searchVideos => 'סרטונים';

  @override
  String get searchVideosWord => 'סרטונים';

  @override
  String get searchFavouritesWord => 'מועדפים';

  @override
  String get searchYears => 'שנים';

  @override
  String get searchPlaces => 'מקומות';

  @override
  String get detailPlace => 'מקום';

  @override
  String get placeSearchTitle => 'חיפוש לפי מקום';

  @override
  String get placeSearchBody =>
      'ZT Gallery יכולה לקרוא היכן צולמו התמונות ולתת שם לעיר, כך שאפשר לחפש \"חיפה\" או \"איטליה\". Android תבקש רשות לקרוא את המקום שבתוך התמונות. המקומות מחושבים מרשימת ערים שבתוך האפליקציה ונשמרים בטלפון הזה בלבד; דבר לא נשלח לשום מקום.';

  @override
  String get placeSearchOn => 'הפעלה';

  @override
  String get placeSearchRefused =>
      'בלי גישה למקום שבתוך התמונות, החיפוש לפי מקום נשאר כבוי.';

  @override
  String get placeSearchSetting =>
      'קוראת היכן צולמו התמונות, בטלפון הזה בלבד. כיבוי מוחק את המקומות שנקראו.';

  @override
  String placesReading(int read, int total) {
    return 'קוראת מקומות: $read מתוך $total';
  }

  @override
  String get placesNone =>
      'עדיין לא נמצאו מקומות. לתמונה יש מקום רק אם המצלמה שמרה אותו.';
}
