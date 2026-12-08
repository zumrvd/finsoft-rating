import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_az.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('az')];

  /// Product name (DESIGN.md Step 1); window and task bar title.
  ///
  /// In az, this message translates to:
  /// **'FinSoft Reytinq'**
  String get appTitle;

  /// No description provided for @navRating.
  ///
  /// In az, this message translates to:
  /// **'Bugün'**
  String get navRating;

  /// No description provided for @navEmployees.
  ///
  /// In az, this message translates to:
  /// **'İşçilər'**
  String get navEmployees;

  /// No description provided for @navHistory.
  ///
  /// In az, this message translates to:
  /// **'Tarixçə'**
  String get navHistory;

  /// Placeholder text in the sidebar logo circle (DESIGN.md Step 6).
  ///
  /// In az, this message translates to:
  /// **'LOGO'**
  String get shellLogo;

  /// No description provided for @shellUserName.
  ///
  /// In az, this message translates to:
  /// **'İstifadəçi adı'**
  String get shellUserName;

  /// No description provided for @shellUserRole.
  ///
  /// In az, this message translates to:
  /// **'Satış şöbəsinin rəisi'**
  String get shellUserRole;

  /// Today as DD-MM-YYYY.
  ///
  /// In az, this message translates to:
  /// **'İş günü: {date}'**
  String shellWorkDay(String date);

  /// No description provided for @shellGroup.
  ///
  /// In az, this message translates to:
  /// **'Gündəlik reytinq'**
  String get shellGroup;

  /// No description provided for @shellExit.
  ///
  /// In az, this message translates to:
  /// **'Çıxış'**
  String get shellExit;

  /// No description provided for @shellExitLocked.
  ///
  /// In az, this message translates to:
  /// **'Çıxış bu mərhələdə bağlıdır'**
  String get shellExitLocked;

  /// Header bar title; page is a navigation label.
  ///
  /// In az, this message translates to:
  /// **'Gündəlik reytinq · {page}'**
  String headerTitle(String page);

  /// No description provided for @stepFile.
  ///
  /// In az, this message translates to:
  /// **'Fayl'**
  String get stepFile;

  /// No description provided for @stepCheck.
  ///
  /// In az, this message translates to:
  /// **'Yoxlama'**
  String get stepCheck;

  /// No description provided for @stepResult.
  ///
  /// In az, this message translates to:
  /// **'Nəticə'**
  String get stepResult;

  /// Step chip text, for example "1. Fayl".
  ///
  /// In az, this message translates to:
  /// **'{number}. {label}'**
  String stepChip(int number, String label);

  /// No description provided for @gridCreateFilter.
  ///
  /// In az, this message translates to:
  /// **'Filtr yaradın'**
  String get gridCreateFilter;

  /// No description provided for @gridTotalItems.
  ///
  /// In az, this message translates to:
  /// **'Ümumi elementlər: {count}'**
  String gridTotalItems(int count);

  /// No description provided for @employeesLoading.
  ///
  /// In az, this message translates to:
  /// **'Əməkdaş siyahısı yüklənir…'**
  String get employeesLoading;

  /// No description provided for @actionClose.
  ///
  /// In az, this message translates to:
  /// **'Bağla'**
  String get actionClose;

  /// No description provided for @actionCancel.
  ///
  /// In az, this message translates to:
  /// **'Ləğv et'**
  String get actionCancel;

  /// No description provided for @actionRetry.
  ///
  /// In az, this message translates to:
  /// **'Yenidən cəhd et'**
  String get actionRetry;

  /// No description provided for @severityBlocking.
  ///
  /// In az, this message translates to:
  /// **'Bloklayır'**
  String get severityBlocking;

  /// No description provided for @severityNeedsConfirmation.
  ///
  /// In az, this message translates to:
  /// **'Təsdiq tələb edir'**
  String get severityNeedsConfirmation;

  /// No description provided for @severityInfo.
  ///
  /// In az, this message translates to:
  /// **'Məlumat'**
  String get severityInfo;

  /// No description provided for @startupLoading.
  ///
  /// In az, this message translates to:
  /// **'Proqram hazırlanır…'**
  String get startupLoading;

  /// No description provided for @startupErrorTitle.
  ///
  /// In az, this message translates to:
  /// **'Proqram açıla bilmədi'**
  String get startupErrorTitle;

  /// No description provided for @startupErrorHint.
  ///
  /// In az, this message translates to:
  /// **'Məlumatlarınız dəyişdirilməyib. Proqramı bağlayıb yenidən açın. Problem təkrarlanarsa, məlumatları ehtiyat nüsxədən bərpa etmək lazım ola bilər.'**
  String get startupErrorHint;

  /// Shows a machine code only, never data.
  ///
  /// In az, this message translates to:
  /// **'Xəta kodu: {code}'**
  String errorCode(String code);

  /// No description provided for @unexpectedErrorTitle.
  ///
  /// In az, this message translates to:
  /// **'Gözlənilməz xəta baş verdi'**
  String get unexpectedErrorTitle;

  /// No description provided for @unexpectedErrorBody.
  ///
  /// In az, this message translates to:
  /// **'Əməliyyat dayandırıldı. Davam etmək üçün proqramı bağlayıb yenidən açın.'**
  String get unexpectedErrorBody;

  /// No description provided for @unexpectedErrorPanel.
  ///
  /// In az, this message translates to:
  /// **'Bu hissə göstərilə bilmədi.'**
  String get unexpectedErrorPanel;

  /// No description provided for @startupFailureDataFolder.
  ///
  /// In az, this message translates to:
  /// **'Məlumat qovluğu yaradıla və ya açıla bilmədi.'**
  String get startupFailureDataFolder;

  /// No description provided for @startupFailureDatabaseOpen.
  ///
  /// In az, this message translates to:
  /// **'Verilənlər bazası açıla bilmədi.'**
  String get startupFailureDatabaseOpen;

  /// No description provided for @startupFailureDatabaseCorrupt.
  ///
  /// In az, this message translates to:
  /// **'Verilənlər bazası zədələnib: bütövlük yoxlaması keçmədi.'**
  String get startupFailureDatabaseCorrupt;

  /// No description provided for @startupFailureTriggers.
  ///
  /// In az, this message translates to:
  /// **'Verilənlər bazasının qoruma qaydaları natamamdır və ya dəyişdirilib.'**
  String get startupFailureTriggers;

  /// No description provided for @startupFailureAuditChain.
  ///
  /// In az, this message translates to:
  /// **'Audit jurnalının zənciri pozulub.'**
  String get startupFailureAuditChain;

  /// No description provided for @startupFailureSettings.
  ///
  /// In az, this message translates to:
  /// **'Ayarlar oxuna bilmədi.'**
  String get startupFailureSettings;

  /// No description provided for @startupFailureProfile.
  ///
  /// In az, this message translates to:
  /// **'Standart fayl profili hazırlana bilmədi.'**
  String get startupFailureProfile;

  /// No description provided for @startupFailureSeed.
  ///
  /// In az, this message translates to:
  /// **'Nümunə əməkdaş siyahısı əlavə edilə bilmədi.'**
  String get startupFailureSeed;

  /// No description provided for @failureUnknown.
  ///
  /// In az, this message translates to:
  /// **'Gözlənilməz xəta baş verdi. Əməliyyat dayandırıldı.'**
  String get failureUnknown;

  /// No description provided for @failureDatabase.
  ///
  /// In az, this message translates to:
  /// **'Verilənlər bazası ilə işləmək mümkün olmadı. Dəyişiklik yadda saxlanılmadı.'**
  String get failureDatabase;

  /// No description provided for @failureInvalidInput.
  ///
  /// In az, this message translates to:
  /// **'Daxil edilən məlumat düzgün deyil.'**
  String get failureInvalidInput;

  /// No description provided for @failureRosterEmptyName.
  ///
  /// In az, this message translates to:
  /// **'Ad boş ola bilməz.'**
  String get failureRosterEmptyName;

  /// No description provided for @failureRosterNameTooLong.
  ///
  /// In az, this message translates to:
  /// **'Ad çox uzundur.'**
  String get failureRosterNameTooLong;

  /// No description provided for @failureRosterFormulaPrefix.
  ///
  /// In az, this message translates to:
  /// **'Ad =, +, - və ya @ işarəsi ilə başlaya bilməz.'**
  String get failureRosterFormulaPrefix;

  /// No description provided for @failureRosterDuplicateActiveName.
  ///
  /// In az, this message translates to:
  /// **'Bu adda aktiv əməkdaş artıq var.'**
  String get failureRosterDuplicateActiveName;

  /// No description provided for @failureRosterInvalidNameFormat.
  ///
  /// In az, this message translates to:
  /// **'Ad düzgün yazılmayıb. Ad yalnız ingilis əlifbası ilə, kiçik hərflə yazılır: ad. soyad (məsələn: orkhan. hasanov).'**
  String get failureRosterInvalidNameFormat;

  /// No description provided for @failureRosterDuplicateExternalId.
  ///
  /// In az, this message translates to:
  /// **'Bu əməkdaş kodu artıq başqa əməkdaşa verilib.'**
  String get failureRosterDuplicateExternalId;

  /// No description provided for @failureRosterEmployeeNotFound.
  ///
  /// In az, this message translates to:
  /// **'Əməkdaş tapılmadı.'**
  String get failureRosterEmployeeNotFound;

  /// No description provided for @failureRunNotFound.
  ///
  /// In az, this message translates to:
  /// **'Hesablama tapılmadı.'**
  String get failureRunNotFound;

  /// No description provided for @failureRunNotDraft.
  ///
  /// In az, this message translates to:
  /// **'Bu hesablama artıq yekunlaşdırılıb və dəyişdirilə bilməz.'**
  String get failureRunNotDraft;

  /// No description provided for @failureRunVersionConflict.
  ///
  /// In az, this message translates to:
  /// **'Bu tarix üçün həmin versiya artıq mövcuddur.'**
  String get failureRunVersionConflict;

  /// No description provided for @failureRunCorrectionReasonRequired.
  ///
  /// In az, this message translates to:
  /// **'Düzəliş edilmiş versiya üçün səbəb yazılmalıdır.'**
  String get failureRunCorrectionReasonRequired;

  /// No description provided for @failureRunInvalidSupersedes.
  ///
  /// In az, this message translates to:
  /// **'Düzəliş yalnız həmin tarixin son yekun versiyasına edilə bilər.'**
  String get failureRunInvalidSupersedes;

  /// No description provided for @failureRunRankingNotExportable.
  ///
  /// In az, this message translates to:
  /// **'Reytinq ixraca hazır deyil: yoxlamalar tamamlanmayıb.'**
  String get failureRunRankingNotExportable;

  /// No description provided for @failureRunRankingMismatch.
  ///
  /// In az, this message translates to:
  /// **'Reytinq məlumatları hesablama ilə uyğun gəlmir.'**
  String get failureRunRankingMismatch;

  /// No description provided for @failureRunDecisionMissing.
  ///
  /// In az, this message translates to:
  /// **'Təsdiq edilən hər problem üçün qərar və səbəb qeyd olunmalıdır.'**
  String get failureRunDecisionMissing;

  /// No description provided for @failureProfileNotFound.
  ///
  /// In az, this message translates to:
  /// **'Fayl profili tapılmadı.'**
  String get failureProfileNotFound;

  /// No description provided for @failureProfileNoActive.
  ///
  /// In az, this message translates to:
  /// **'Aktiv fayl profili yoxdur.'**
  String get failureProfileNoActive;

  /// No description provided for @failureProfileEmptyName.
  ///
  /// In az, this message translates to:
  /// **'Profil adı boş ola bilməz.'**
  String get failureProfileEmptyName;

  /// No description provided for @failureProfileInvalidConfig.
  ///
  /// In az, this message translates to:
  /// **'Fayl profilinin ayarları düzgün deyil.'**
  String get failureProfileInvalidConfig;

  /// No description provided for @failureSettingsUnknownKey.
  ///
  /// In az, this message translates to:
  /// **'Naməlum ayar.'**
  String get failureSettingsUnknownKey;

  /// No description provided for @failureSettingsInvalidValue.
  ///
  /// In az, this message translates to:
  /// **'Ayarın dəyəri düzgün deyil.'**
  String get failureSettingsInvalidValue;

  /// No description provided for @failureBackupFailed.
  ///
  /// In az, this message translates to:
  /// **'Ehtiyat nüsxə yaradıla bilmədi.'**
  String get failureBackupFailed;

  /// No description provided for @failureBackupSecondaryCopy.
  ///
  /// In az, this message translates to:
  /// **'Əsas ehtiyat nüsxə hazırdır, lakin ikinci qovluğa köçürülə bilmədi.'**
  String get failureBackupSecondaryCopy;

  /// No description provided for @failureBackupInvalid.
  ///
  /// In az, this message translates to:
  /// **'Ehtiyat nüsxə faylı zədələnib və ya yoxlamadan keçmədi.'**
  String get failureBackupInvalid;

  /// No description provided for @failureBackupRestoreFailed.
  ///
  /// In az, this message translates to:
  /// **'Bərpa alınmadı. Verilənlər bazası əvvəlki vəziyyətinə qaytarıldı.'**
  String get failureBackupRestoreFailed;

  /// file = safety copy file name.
  ///
  /// In az, this message translates to:
  /// **'Bərpa alınmadı və əvvəlki vəziyyət avtomatik qaytarıla bilmədi. Təhlükəsizlik nüsxəsi saxlanılıb: {file}'**
  String failureBackupRestoreSafetyCopyKept(String file);

  /// No description provided for @failureExportNotExportable.
  ///
  /// In az, this message translates to:
  /// **'Reytinq ixrac edilə bilməz: yoxlamalar və ya cəmlər uyğun gəlmir.'**
  String get failureExportNotExportable;

  /// No description provided for @failureExportInvalidInput.
  ///
  /// In az, this message translates to:
  /// **'İxrac parametrləri düzgün deyil.'**
  String get failureExportInvalidInput;

  /// No description provided for @failureExportInvalidLabels.
  ///
  /// In az, this message translates to:
  /// **'Fayl üçün vərəq və ya sütun adları düzgün deyil.'**
  String get failureExportInvalidLabels;

  /// No description provided for @failureExportOutputDirMissing.
  ///
  /// In az, this message translates to:
  /// **'Seçilmiş ixrac qovluğu mövcud deyil.'**
  String get failureExportOutputDirMissing;

  /// No description provided for @failureExportWriteFailed.
  ///
  /// In az, this message translates to:
  /// **'Nəticə faylı yazıla bilmədi.'**
  String get failureExportWriteFailed;

  /// No description provided for @failureExportRoundTripMismatch.
  ///
  /// In az, this message translates to:
  /// **'Yazılmış fayl yoxlamadan keçmədi və silindi. Heç bir fayl saxlanılmadı.'**
  String get failureExportRoundTripMismatch;

  /// No description provided for @failureExportRenameFailed.
  ///
  /// In az, this message translates to:
  /// **'Yoxlanılmış fayl son adı ilə saxlanıla bilmədi.'**
  String get failureExportRenameFailed;

  /// No description provided for @failureFileNotXlsx.
  ///
  /// In az, this message translates to:
  /// **'Yalnız .xlsx faylları qəbul olunur.'**
  String get failureFileNotXlsx;

  /// No description provided for @failureFileEmpty.
  ///
  /// In az, this message translates to:
  /// **'Fayl boşdur.'**
  String get failureFileEmpty;

  /// No description provided for @failureFileTooLarge.
  ///
  /// In az, this message translates to:
  /// **'Fayl çox böyükdür.'**
  String get failureFileTooLarge;

  /// No description provided for @failureFilePasswordOrLegacy.
  ///
  /// In az, this message translates to:
  /// **'Fayl parolla qorunub və ya köhnə Excel formatındadır.'**
  String get failureFilePasswordOrLegacy;

  /// No description provided for @failureFileCorrupt.
  ///
  /// In az, this message translates to:
  /// **'Fayl zədələnib və ya düzgün .xlsx faylı deyil.'**
  String get failureFileCorrupt;

  /// No description provided for @failureFileOversized.
  ///
  /// In az, this message translates to:
  /// **'Faylın daxili həcmi icazə veriləndən böyükdür.'**
  String get failureFileOversized;

  /// No description provided for @failureFileMacro.
  ///
  /// In az, this message translates to:
  /// **'Makros olan fayllar qəbul olunmur.'**
  String get failureFileMacro;

  /// No description provided for @failureFileExternalLinks.
  ///
  /// In az, this message translates to:
  /// **'Xarici keçidləri olan fayllar qəbul olunmur.'**
  String get failureFileExternalLinks;

  /// No description provided for @failureFileTimeout.
  ///
  /// In az, this message translates to:
  /// **'Faylın yoxlanması çox uzun çəkdi və dayandırıldı.'**
  String get failureFileTimeout;

  /// No description provided for @failureFileInspectionFailed.
  ///
  /// In az, this message translates to:
  /// **'Fayl yoxlanıla bilmədi.'**
  String get failureFileInspectionFailed;

  /// No description provided for @failureFileStagingFailed.
  ///
  /// In az, this message translates to:
  /// **'Faylın təhlükəsiz surəti çıxarıla bilmədi.'**
  String get failureFileStagingFailed;

  /// No description provided for @failureFileMissing.
  ///
  /// In az, this message translates to:
  /// **'Fayl tapılmadı.'**
  String get failureFileMissing;

  /// No description provided for @failureFileHashMismatch.
  ///
  /// In az, this message translates to:
  /// **'Faylın surəti əslinə uyğun gəlmir.'**
  String get failureFileHashMismatch;

  /// No description provided for @failureFileTooManyRows.
  ///
  /// In az, this message translates to:
  /// **'Faylda icazə veriləndən çox sətir var.'**
  String get failureFileTooManyRows;

  /// No description provided for @failureFileReadFailed.
  ///
  /// In az, this message translates to:
  /// **'Faylı oxumaq alınmadı. Faylı yenidən seçin.'**
  String get failureFileReadFailed;

  /// No description provided for @failureLayoutSheetNotFound.
  ///
  /// In az, this message translates to:
  /// **'Format tanınmadı: profildə göstərilən vərəq faylda yoxdur.'**
  String get failureLayoutSheetNotFound;

  /// No description provided for @failureLayoutNoVisibleSheet.
  ///
  /// In az, this message translates to:
  /// **'Format tanınmadı: faylda görünən vərəq yoxdur.'**
  String get failureLayoutNoVisibleSheet;

  /// No description provided for @failureLayoutRequiredColumns.
  ///
  /// In az, this message translates to:
  /// **'Format tanınmadı: tələb olunan sütunlar tapılmadı.'**
  String get failureLayoutRequiredColumns;

  /// No description provided for @failureLayoutAmbiguousColumn.
  ///
  /// In az, this message translates to:
  /// **'Format tanınmadı: sütunlardan biri birdən çox başlığa uyğun gəlir.'**
  String get failureLayoutAmbiguousColumn;

  /// Locked by D-035 and the golden export; changing any export* value changes the golden file.
  ///
  /// In az, this message translates to:
  /// **'Reytinq'**
  String get exportRatingSheetName;

  /// No description provided for @exportCheckSheetName.
  ///
  /// In az, this message translates to:
  /// **'Yoxlama'**
  String get exportCheckSheetName;

  /// No description provided for @exportTitle.
  ///
  /// In az, this message translates to:
  /// **'Günlük satış reytinqi'**
  String get exportTitle;

  /// No description provided for @exportDateLabel.
  ///
  /// In az, this message translates to:
  /// **'Tarix'**
  String get exportDateLabel;

  /// No description provided for @exportColRank.
  ///
  /// In az, this message translates to:
  /// **'Sıra'**
  String get exportColRank;

  /// No description provided for @exportColEmployee.
  ///
  /// In az, this message translates to:
  /// **'Əməkdaş'**
  String get exportColEmployee;

  /// No description provided for @exportColSalesCount.
  ///
  /// In az, this message translates to:
  /// **'Satış sayı'**
  String get exportColSalesCount;

  /// No description provided for @exportColAmount.
  ///
  /// In az, this message translates to:
  /// **'Məbləğ'**
  String get exportColAmount;

  /// No description provided for @exportTotalLabel.
  ///
  /// In az, this message translates to:
  /// **'Cəmi'**
  String get exportTotalLabel;

  /// No description provided for @exportCheckMetricHeader.
  ///
  /// In az, this message translates to:
  /// **'Göstərici'**
  String get exportCheckMetricHeader;

  /// No description provided for @exportCheckValueHeader.
  ///
  /// In az, this message translates to:
  /// **'Dəyər'**
  String get exportCheckValueHeader;

  /// No description provided for @exportCheckRunDate.
  ///
  /// In az, this message translates to:
  /// **'Tarix'**
  String get exportCheckRunDate;

  /// No description provided for @exportCheckRunVersion.
  ///
  /// In az, this message translates to:
  /// **'Versiya'**
  String get exportCheckRunVersion;

  /// No description provided for @exportCheckRowsRead.
  ///
  /// In az, this message translates to:
  /// **'Oxunan sətirlər'**
  String get exportCheckRowsRead;

  /// No description provided for @exportCheckApproved.
  ///
  /// In az, this message translates to:
  /// **'Təsdiqlənmiş sətirlər'**
  String get exportCheckApproved;

  /// No description provided for @exportCheckExcludedStatus.
  ///
  /// In az, this message translates to:
  /// **'Statusa görə çıxarılan sətirlər'**
  String get exportCheckExcludedStatus;

  /// No description provided for @exportCheckExcludedDate.
  ///
  /// In az, this message translates to:
  /// **'Tarixə görə çıxarılan sətirlər'**
  String get exportCheckExcludedDate;

  /// No description provided for @exportCheckExcludedUser.
  ///
  /// In az, this message translates to:
  /// **'İstifadəçinin çıxardığı sətirlər'**
  String get exportCheckExcludedUser;

  /// No description provided for @exportCheckBlank.
  ///
  /// In az, this message translates to:
  /// **'Boş sətirlər'**
  String get exportCheckBlank;

  /// No description provided for @exportCheckRejected.
  ///
  /// In az, this message translates to:
  /// **'Rədd edilən sətirlər'**
  String get exportCheckRejected;

  /// No description provided for @exportCheckTotalRows.
  ///
  /// In az, this message translates to:
  /// **'Cəmi sətirləri'**
  String get exportCheckTotalRows;

  /// No description provided for @exportCheckGrandTotal.
  ///
  /// In az, this message translates to:
  /// **'Ümumi məbləğ'**
  String get exportCheckGrandTotal;

  /// No description provided for @exportCheckUserExcludedAmount.
  ///
  /// In az, this message translates to:
  /// **'İstifadəçinin çıxardığı məbləğ'**
  String get exportCheckUserExcludedAmount;

  /// No description provided for @exportCheckSourceSha256.
  ///
  /// In az, this message translates to:
  /// **'Mənbə faylın SHA-256 kodu'**
  String get exportCheckSourceSha256;

  /// No description provided for @exportCheckStatusBreakdown.
  ///
  /// In az, this message translates to:
  /// **'Statusa görə bölgü'**
  String get exportCheckStatusBreakdown;

  /// No description provided for @exportCheckNotes.
  ///
  /// In az, this message translates to:
  /// **'Təsdiq qeydləri'**
  String get exportCheckNotes;

  /// A-004 result file name prefix: <prefix>_YYYY-MM-DD[_vN].xlsx. Must stay a safe file name part.
  ///
  /// In az, this message translates to:
  /// **'Reytinq'**
  String get exportFileNamePrefix;

  /// No description provided for @failureMappingRequiredMissing.
  ///
  /// In az, this message translates to:
  /// **'Mütləq sütunların hamısı üçün başlıq seçin: əməkdaş adı, məbləğ və tarix.'**
  String get failureMappingRequiredMissing;

  /// No description provided for @failureMappingDuplicateHeader.
  ///
  /// In az, this message translates to:
  /// **'Eyni başlıq iki sütun üçün seçilə bilməz.'**
  String get failureMappingDuplicateHeader;

  /// No description provided for @failureImportDateNotInFile.
  ///
  /// In az, this message translates to:
  /// **'Seçilən tarix faylda yoxdur.'**
  String get failureImportDateNotInFile;

  /// No description provided for @failureImportInvalidSettings.
  ///
  /// In az, this message translates to:
  /// **'Ayarlar və fayl profili bir-birinə uyğun gəlmir.'**
  String get failureImportInvalidSettings;

  /// No description provided for @ratingDropHint.
  ///
  /// In az, this message translates to:
  /// **'Faylı bura sürüşdürüb buraxın'**
  String get ratingDropHint;

  /// No description provided for @ratingOr.
  ///
  /// In az, this message translates to:
  /// **'və ya'**
  String get ratingOr;

  /// No description provided for @ratingPickFile.
  ///
  /// In az, this message translates to:
  /// **'Fayl seç'**
  String get ratingPickFile;

  /// No description provided for @ratingFormatHint.
  ///
  /// In az, this message translates to:
  /// **'Yalnız .xlsx · fayl bu kompüterdən kənara çıxmır'**
  String get ratingFormatHint;

  /// No description provided for @ratingDropInvalid.
  ///
  /// In az, this message translates to:
  /// **'Bir dəfəyə yalnız bir .xlsx faylı əlavə edin.'**
  String get ratingDropInvalid;

  /// No description provided for @ratingNoFinalYet.
  ///
  /// In az, this message translates to:
  /// **'Hələ yekunlaşdırılmış reytinq yoxdur.'**
  String get ratingNoFinalYet;

  /// Date of the latest finalized run, YYYY-MM-DD.
  ///
  /// In az, this message translates to:
  /// **'Son iş: {date}'**
  String ratingLastWork(String date);

  /// No description provided for @statusApproved.
  ///
  /// In az, this message translates to:
  /// **'Təsdiqlənib'**
  String get statusApproved;

  /// No description provided for @statusNotApproved.
  ///
  /// In az, this message translates to:
  /// **'Təsdiqlənməyib'**
  String get statusNotApproved;

  /// No description provided for @previewTitle.
  ///
  /// In az, this message translates to:
  /// **'Bu düzgün fayldır?'**
  String get previewTitle;

  /// No description provided for @previewDate.
  ///
  /// In az, this message translates to:
  /// **'Tarix: {date}'**
  String previewDate(String date);

  /// No description provided for @previewRows.
  ///
  /// In az, this message translates to:
  /// **'{count} sətir'**
  String previewRows(int count);

  /// Found columns joined with " · ".
  ///
  /// In az, this message translates to:
  /// **'Tapıldı: {columns}'**
  String previewFound(String columns);

  /// Number of hidden columns in the file.
  ///
  /// In az, this message translates to:
  /// **'+{count} gizlədilib'**
  String previewHidden(int count);

  /// No description provided for @previewWrongFile.
  ///
  /// In az, this message translates to:
  /// **'Yanlış fayl'**
  String get previewWrongFile;

  /// No description provided for @previewContinue.
  ///
  /// In az, this message translates to:
  /// **'Düzgün fayl — davam et'**
  String get previewContinue;

  /// No description provided for @loadingReadFile.
  ///
  /// In az, this message translates to:
  /// **'Fayl oxunur'**
  String get loadingReadFile;

  /// No description provided for @loadingMatchNames.
  ///
  /// In az, this message translates to:
  /// **'Adlar uyğunlaşdırılır'**
  String get loadingMatchNames;

  /// No description provided for @loadingCheckTotals.
  ///
  /// In az, this message translates to:
  /// **'Cəmlər yoxlanılır'**
  String get loadingCheckTotals;

  /// Above the output file name. The guide says "Yekun fayl hazırdır"; the file is written only by the export step (S25), see NOTES.md.
  ///
  /// In az, this message translates to:
  /// **'Yekun faylın adı'**
  String get resultFileLabel;

  /// No description provided for @resultFileName.
  ///
  /// In az, this message translates to:
  /// **'{name}.xlsx'**
  String resultFileName(String name);

  /// No description provided for @resultExtension.
  ///
  /// In az, this message translates to:
  /// **'.xlsx'**
  String get resultExtension;

  /// Tooltip of the pen button.
  ///
  /// In az, this message translates to:
  /// **'Adı dəyiş'**
  String get resultRename;

  /// Tooltip of the check button while renaming.
  ///
  /// In az, this message translates to:
  /// **'Adı saxla'**
  String get resultRenameSave;

  /// No description provided for @resultSummary.
  ///
  /// In az, this message translates to:
  /// **'{count} işçi · Cəmi {total}'**
  String resultSummary(int count, String total);

  /// No description provided for @resultNotComputed.
  ///
  /// In az, this message translates to:
  /// **'Reytinq bloklayan xətalar həll olunandan sonra hesablanacaq'**
  String get resultNotComputed;

  /// No description provided for @resultBlockingCount.
  ///
  /// In az, this message translates to:
  /// **'{count}'**
  String resultBlockingCount(int count);

  /// No description provided for @resultWarnCount.
  ///
  /// In az, this message translates to:
  /// **'{count}'**
  String resultWarnCount(int count);

  /// No description provided for @resultOpenExcel.
  ///
  /// In az, this message translates to:
  /// **'Excel-də aç (yalnız oxu)'**
  String get resultOpenExcel;

  /// No description provided for @resultEditExcel.
  ///
  /// In az, this message translates to:
  /// **'Excel-də redaktə et'**
  String get resultEditExcel;

  /// No description provided for @resultShareLocked.
  ///
  /// In az, this message translates to:
  /// **'Paylaş · yoxlamadan sonra aktiv olur'**
  String get resultShareLocked;

  /// No description provided for @reviewTitle.
  ///
  /// In az, this message translates to:
  /// **'Sürətli yoxlama'**
  String get reviewTitle;

  /// No description provided for @reviewHeading.
  ///
  /// In az, this message translates to:
  /// **'Sürətli yoxlama · {date}'**
  String reviewHeading(String date);

  /// No description provided for @reviewBack.
  ///
  /// In az, this message translates to:
  /// **'Geri'**
  String get reviewBack;

  /// No description provided for @failureImportStagedCopyChanged.
  ///
  /// In az, this message translates to:
  /// **'Fayl önizləmədən sonra dəyişib. Təhlükəsizlik üçün yoxlama dayandırıldı. Faylı yenidən seçin.'**
  String get failureImportStagedCopyChanged;

  /// No description provided for @ratingChecking.
  ///
  /// In az, this message translates to:
  /// **'Fayl yoxlanılır…'**
  String get ratingChecking;

  /// No description provided for @ratingCheckingDetail.
  ///
  /// In az, this message translates to:
  /// **'{fileName} oxunur. Bu bir neçə saniyə çəkə bilər.'**
  String ratingCheckingDetail(String fileName);

  /// No description provided for @ratingFileLabel.
  ///
  /// In az, this message translates to:
  /// **'Fayl: {fileName}'**
  String ratingFileLabel(String fileName);

  /// No description provided for @ratingFailedTitle.
  ///
  /// In az, this message translates to:
  /// **'Fayl qəbul edilmədi'**
  String get ratingFailedTitle;

  /// No description provided for @ratingChooseAnother.
  ///
  /// In az, this message translates to:
  /// **'Başqa fayl seç'**
  String get ratingChooseAnother;

  /// No description provided for @ratingDateTitle.
  ///
  /// In az, this message translates to:
  /// **'Tarixi seçin'**
  String get ratingDateTitle;

  /// No description provided for @ratingDatePrompt.
  ///
  /// In az, this message translates to:
  /// **'Faylda bir neçə tarix var. Reytinq hansı gün üçün hesablansın?'**
  String get ratingDatePrompt;

  /// No description provided for @ratingLayoutTitle.
  ///
  /// In az, this message translates to:
  /// **'Format tanınmadı'**
  String get ratingLayoutTitle;

  /// No description provided for @ratingLayoutBody.
  ///
  /// In az, this message translates to:
  /// **'Fayldakı başlıqlar fayl profilinə uyğun gəlmir. Proqram sütunları təxmin etmir: uyğun başlıqları özünüz seçin.'**
  String get ratingLayoutBody;

  /// No description provided for @ratingLayoutSheet.
  ///
  /// In az, this message translates to:
  /// **'Vərəq: {sheet}'**
  String ratingLayoutSheet(String sheet);

  /// No description provided for @ratingLayoutFoundHeaders.
  ///
  /// In az, this message translates to:
  /// **'Faylda tapılan başlıqlar'**
  String get ratingLayoutFoundHeaders;

  /// No description provided for @ratingLayoutExpected.
  ///
  /// In az, this message translates to:
  /// **'Gözlənilən sütunlar'**
  String get ratingLayoutExpected;

  /// No description provided for @ratingLayoutRow.
  ///
  /// In az, this message translates to:
  /// **'Sətir {row}'**
  String ratingLayoutRow(int row);

  /// No description provided for @ratingLayoutMissing.
  ///
  /// In az, this message translates to:
  /// **'Tapılmadı: {columns}'**
  String ratingLayoutMissing(String columns);

  /// No description provided for @ratingLayoutAmbiguous.
  ///
  /// In az, this message translates to:
  /// **'Birdən çox başlığa uyğun gəlir: {columns}'**
  String ratingLayoutAmbiguous(String columns);

  /// No description provided for @ratingMapColumns.
  ///
  /// In az, this message translates to:
  /// **'Sütunları uyğunlaşdır'**
  String get ratingMapColumns;

  /// No description provided for @columnEmployeeName.
  ///
  /// In az, this message translates to:
  /// **'İşçi'**
  String get columnEmployeeName;

  /// No description provided for @columnAmount.
  ///
  /// In az, this message translates to:
  /// **'Məbləğ'**
  String get columnAmount;

  /// No description provided for @columnDate.
  ///
  /// In az, this message translates to:
  /// **'Tarix'**
  String get columnDate;

  /// No description provided for @columnStatus.
  ///
  /// In az, this message translates to:
  /// **'Status'**
  String get columnStatus;

  /// No description provided for @columnEmployeeId.
  ///
  /// In az, this message translates to:
  /// **'Əməkdaş ID'**
  String get columnEmployeeId;

  /// No description provided for @columnSaleId.
  ///
  /// In az, this message translates to:
  /// **'Satış ID'**
  String get columnSaleId;

  /// No description provided for @columnRequiredSuffix.
  ///
  /// In az, this message translates to:
  /// **'{column} (mütləq)'**
  String columnRequiredSuffix(String column);

  /// No description provided for @columnOptionalSuffix.
  ///
  /// In az, this message translates to:
  /// **'{column} (istəyə bağlı)'**
  String columnOptionalSuffix(String column);

  /// No description provided for @columnNone.
  ///
  /// In az, this message translates to:
  /// **'Yoxdur'**
  String get columnNone;

  /// No description provided for @columnHeaderOption.
  ///
  /// In az, this message translates to:
  /// **'{header} ({column} sütunu, sətir {row})'**
  String columnHeaderOption(String header, String column, int row);

  /// No description provided for @mappingHint.
  ///
  /// In az, this message translates to:
  /// **'Hər sütun üçün fayldakı uyğun başlığı seçin. Seçiminiz fayl profilinin yeni versiyası kimi saxlanılacaq və fayl yenidən yoxlanılacaq.'**
  String get mappingHint;

  /// No description provided for @mappingSave.
  ///
  /// In az, this message translates to:
  /// **'Yadda saxla və yenidən yoxla'**
  String get mappingSave;

  /// No description provided for @ratingExistingFinal.
  ///
  /// In az, this message translates to:
  /// **'{date} üçün artıq yekun reytinq var (versiya {version}). Yeni hesablama düzəliş edilmiş versiya kimi saxlanılacaq.'**
  String ratingExistingFinal(String date, int version);

  /// No description provided for @ratingNewFile.
  ///
  /// In az, this message translates to:
  /// **'Yeni fayl'**
  String get ratingNewFile;

  /// No description provided for @failureImportNothingToConfirm.
  ///
  /// In az, this message translates to:
  /// **'Təsdiq ediləcək problem qalmayıb.'**
  String get failureImportNothingToConfirm;

  /// No description provided for @failureImportNotExcludable.
  ///
  /// In az, this message translates to:
  /// **'Bu sətri reytinqdən çıxarmaq olmur.'**
  String get failureImportNotExcludable;

  /// No description provided for @failureImportStatusNotAddable.
  ///
  /// In az, this message translates to:
  /// **'Bu status siyahıya əlavə edilə bilmir.'**
  String get failureImportStatusNotAddable;

  /// No description provided for @failureAuditWrite.
  ///
  /// In az, this message translates to:
  /// **'Qərar jurnala yazıla bilmədi, ona görə tətbiq olunmadı. Yenidən cəhd edin.'**
  String get failureAuditWrite;

  /// No description provided for @issuesIntro.
  ///
  /// In az, this message translates to:
  /// **'Müqayisədən əvvəl bu məsələlər həll olunmalıdır.'**
  String get issuesIntro;

  /// No description provided for @issuesBlockingHeading.
  ///
  /// In az, this message translates to:
  /// **'Bloklayan problemlər ({count})'**
  String issuesBlockingHeading(int count);

  /// No description provided for @issuesConfirmHeading.
  ///
  /// In az, this message translates to:
  /// **'Təsdiq tələb edənlər ({count})'**
  String issuesConfirmHeading(int count);

  /// No description provided for @issueLocation.
  ///
  /// In az, this message translates to:
  /// **'Səhifə: {sheet} · Sətir: {row}'**
  String issueLocation(String sheet, int row);

  /// No description provided for @issueLocationColumn.
  ///
  /// In az, this message translates to:
  /// **'Səhifə: {sheet} · Sətir: {row} · Sütun: {column}'**
  String issueLocationColumn(String sheet, int row, String column);

  /// No description provided for @issueDetailName.
  ///
  /// In az, this message translates to:
  /// **'Ad: {name}'**
  String issueDetailName(String name);

  /// No description provided for @issueDetailAmount.
  ///
  /// In az, this message translates to:
  /// **'Məbləğ: {amount}'**
  String issueDetailAmount(String amount);

  /// No description provided for @issueDetailStatus.
  ///
  /// In az, this message translates to:
  /// **'Status: “{status}” · {count} sətir'**
  String issueDetailStatus(String status, int count);

  /// No description provided for @issueDetailBlankStatus.
  ///
  /// In az, this message translates to:
  /// **'Status boşdur · {count} sətir'**
  String issueDetailBlankStatus(int count);

  /// No description provided for @issueFixFile.
  ///
  /// In az, this message translates to:
  /// **'Faylı düzəldib yenidən yükləyin.'**
  String get issueFixFile;

  /// No description provided for @issueExcludeHint.
  ///
  /// In az, this message translates to:
  /// **'Sətri çıxarmaqla davam etmək olar.'**
  String get issueExcludeHint;

  /// No description provided for @issueActionConfirm.
  ///
  /// In az, this message translates to:
  /// **'Təsdiqlə'**
  String get issueActionConfirm;

  /// No description provided for @issueActionExclude.
  ///
  /// In az, this message translates to:
  /// **'Sətri çıxar'**
  String get issueActionExclude;

  /// No description provided for @issueActionAddApproved.
  ///
  /// In az, this message translates to:
  /// **'Təsdiqlənmiş statuslara əlavə et'**
  String get issueActionAddApproved;

  /// No description provided for @issueActionAddExcluded.
  ///
  /// In az, this message translates to:
  /// **'Xaric edilən statuslara əlavə et'**
  String get issueActionAddExcluded;

  /// No description provided for @sureTitle.
  ///
  /// In az, this message translates to:
  /// **'Əminsiniz?'**
  String get sureTitle;

  /// No description provided for @sureContinue.
  ///
  /// In az, this message translates to:
  /// **'Bəli, davam et'**
  String get sureContinue;

  /// No description provided for @sureConfirmBody.
  ///
  /// In az, this message translates to:
  /// **'“{title}” təsdiqlənəcək və yoxlama davam edəcək. Davam edilsin?'**
  String sureConfirmBody(String title);

  /// No description provided for @sureExcludeBody.
  ///
  /// In az, this message translates to:
  /// **'Sətir {row} reytinqdən çıxarılacaq. Davam edilsin?'**
  String sureExcludeBody(int row);

  /// No description provided for @sureAddApprovedBody.
  ///
  /// In az, this message translates to:
  /// **'“{status}” statusu ({count} sətir) təsdiqlənmiş statuslara əlavə olunacaq. Davam edilsin?'**
  String sureAddApprovedBody(String status, int count);

  /// No description provided for @sureAddExcludedBody.
  ///
  /// In az, this message translates to:
  /// **'“{status}” statusu ({count} sətir) xaric edilən statuslara əlavə olunacaq. Davam edilsin?'**
  String sureAddExcludedBody(String status, int count);

  /// No description provided for @issueUnreadableFile.
  ///
  /// In az, this message translates to:
  /// **'Fayl oxuna bilmədi'**
  String get issueUnreadableFile;

  /// No description provided for @issueMissingRequiredColumn.
  ///
  /// In az, this message translates to:
  /// **'Vacib sütun tapılmadı'**
  String get issueMissingRequiredColumn;

  /// No description provided for @issueMissingDateSelection.
  ///
  /// In az, this message translates to:
  /// **'Tarix seçilməyib'**
  String get issueMissingDateSelection;

  /// No description provided for @issueMultipleDatesPresent.
  ///
  /// In az, this message translates to:
  /// **'Faylda bir neçə tarix var'**
  String get issueMultipleDatesPresent;

  /// No description provided for @issueUnparseableAmount.
  ///
  /// In az, this message translates to:
  /// **'Məbləğ oxuna bilmədi'**
  String get issueUnparseableAmount;

  /// No description provided for @issueUnparseableDate.
  ///
  /// In az, this message translates to:
  /// **'Tarix oxuna bilmədi'**
  String get issueUnparseableDate;

  /// No description provided for @issueUncachedFormula.
  ///
  /// In az, this message translates to:
  /// **'Düsturun hesablanmış dəyəri yoxdur'**
  String get issueUncachedFormula;

  /// No description provided for @issueInvalidRowStructure.
  ///
  /// In az, this message translates to:
  /// **'Sətrin quruluşu oxuna bilmir'**
  String get issueInvalidRowStructure;

  /// No description provided for @issueMissingEmployeeName.
  ///
  /// In az, this message translates to:
  /// **'İşçinin adı boşdur'**
  String get issueMissingEmployeeName;

  /// No description provided for @issueEmployeeNameTooLong.
  ///
  /// In az, this message translates to:
  /// **'İşçinin adı çox uzundur'**
  String get issueEmployeeNameTooLong;

  /// No description provided for @issueUnresolvedEmployee.
  ///
  /// In az, this message translates to:
  /// **'Ad işçi siyahısında tapılmadı'**
  String get issueUnresolvedEmployee;

  /// No description provided for @issueAmbiguousEmployeeMatch.
  ///
  /// In az, this message translates to:
  /// **'Ad bir neçə işçiyə uyğun gəlir'**
  String get issueAmbiguousEmployeeMatch;

  /// No description provided for @issueRepeatedSaleId.
  ///
  /// In az, this message translates to:
  /// **'Satış nömrəsi təkrarlanır'**
  String get issueRepeatedSaleId;

  /// No description provided for @issueReconciliationMismatch.
  ///
  /// In az, this message translates to:
  /// **'Yoxlama hesablamaları uyğun gəlmir'**
  String get issueReconciliationMismatch;

  /// No description provided for @issueTotalRowMismatch.
  ///
  /// In az, this message translates to:
  /// **'Faylın “Cəmi” sətri detallarla uyğun gəlmir'**
  String get issueTotalRowMismatch;

  /// No description provided for @issueUnknownStatus.
  ///
  /// In az, this message translates to:
  /// **'Naməlum status'**
  String get issueUnknownStatus;

  /// No description provided for @issueNoRowsForSelectedDate.
  ///
  /// In az, this message translates to:
  /// **'Seçilmiş tarix üçün sətir yoxdur'**
  String get issueNoRowsForSelectedDate;

  /// No description provided for @issueNegativeEmployeeTotal.
  ///
  /// In az, this message translates to:
  /// **'İşçinin cəmi mənfidir'**
  String get issueNegativeEmployeeTotal;

  /// No description provided for @issueNegativeAmount.
  ///
  /// In az, this message translates to:
  /// **'Mənfi məbləğ'**
  String get issueNegativeAmount;

  /// No description provided for @issueZeroAmount.
  ///
  /// In az, this message translates to:
  /// **'Sıfır məbləğ'**
  String get issueZeroAmount;

  /// No description provided for @issueOverRowCeiling.
  ///
  /// In az, this message translates to:
  /// **'Məbləğ icazə verilən həddən böyükdür'**
  String get issueOverRowCeiling;

  /// No description provided for @issuePossibleDuplicateRow.
  ///
  /// In az, this message translates to:
  /// **'Təkrar sətir ola bilər'**
  String get issuePossibleDuplicateRow;

  /// No description provided for @issueHiddenStructure.
  ///
  /// In az, this message translates to:
  /// **'Faylda gizlədilmiş sətir, sütun və ya səhifə var'**
  String get issueHiddenStructure;

  /// No description provided for @issueActiveFilterOrMergedCells.
  ///
  /// In az, this message translates to:
  /// **'Faylda filtr və ya birləşdirilmiş xanalar var'**
  String get issueActiveFilterOrMergedCells;

  /// No description provided for @issueEmptyDataFile.
  ///
  /// In az, this message translates to:
  /// **'Faylda məlumat sətri yoxdur'**
  String get issueEmptyDataFile;

  /// No description provided for @issueMissingStatusColumn.
  ///
  /// In az, this message translates to:
  /// **'Status sütunu tapılmadı'**
  String get issueMissingStatusColumn;

  /// No description provided for @issueNoApprovedRows.
  ///
  /// In az, this message translates to:
  /// **'Seçilmiş tarixdə təsdiqlənmiş satış yoxdur'**
  String get issueNoApprovedRows;

  /// No description provided for @issueInactiveEmployeeWithSales.
  ///
  /// In az, this message translates to:
  /// **'Aktiv olmayan işçinin satışı var'**
  String get issueInactiveEmployeeWithSales;

  /// No description provided for @issueUserExcludedRow.
  ///
  /// In az, this message translates to:
  /// **'Sətir istifadəçi tərəfindən çıxarılıb'**
  String get issueUserExcludedRow;

  /// No description provided for @issueExcludedByStatus.
  ///
  /// In az, this message translates to:
  /// **'Statusa görə çıxarılan sətirlər'**
  String get issueExcludedByStatus;

  /// No description provided for @issueExcludedByDate.
  ///
  /// In az, this message translates to:
  /// **'Başqa tarixli sətirlər'**
  String get issueExcludedByDate;

  /// No description provided for @issueBlankRowsIgnored.
  ///
  /// In az, this message translates to:
  /// **'Boş sətirlər'**
  String get issueBlankRowsIgnored;

  /// No description provided for @issueTotalRowsExcluded.
  ///
  /// In az, this message translates to:
  /// **'Cəmi sətirləri'**
  String get issueTotalRowsExcluded;

  /// No description provided for @reviewProgress.
  ///
  /// In az, this message translates to:
  /// **'{done} / {total} yoxlanılıb'**
  String reviewProgress(int done, int total);

  /// No description provided for @reviewAllowedPill.
  ///
  /// In az, this message translates to:
  /// **'{count} icazəli'**
  String reviewAllowedPill(int count);

  /// No description provided for @reviewApproveAll.
  ///
  /// In az, this message translates to:
  /// **'Hamısını təsdiqlə ({count})'**
  String reviewApproveAll(int count);

  /// No description provided for @reviewDiff.
  ///
  /// In az, this message translates to:
  /// **'Fərq '**
  String get reviewDiff;

  /// No description provided for @reviewPosition.
  ///
  /// In az, this message translates to:
  /// **'{position} / {total}'**
  String reviewPosition(int position, int total);

  /// No description provided for @reviewNoDiff.
  ///
  /// In az, this message translates to:
  /// **'Fərq yoxdur'**
  String get reviewNoDiff;

  /// No description provided for @reasonRed.
  ///
  /// In az, this message translates to:
  /// **'Rəqəm uyğunsuzluğu'**
  String get reasonRed;

  /// No description provided for @reasonAllowedRed.
  ///
  /// In az, this message translates to:
  /// **'Rəqəm uyğunsuzluğu · icazə verilib'**
  String get reasonAllowedRed;

  /// No description provided for @reasonNoSales.
  ///
  /// In az, this message translates to:
  /// **'Satış yoxdur'**
  String get reasonNoSales;

  /// No description provided for @reasonOtherDate.
  ///
  /// In az, this message translates to:
  /// **'Digər tarix'**
  String get reasonOtherDate;

  /// No description provided for @reviewApprove.
  ///
  /// In az, this message translates to:
  /// **'Təsdiqlə'**
  String get reviewApprove;

  /// No description provided for @reviewAllow.
  ///
  /// In az, this message translates to:
  /// **'İcazə ver'**
  String get reviewAllow;

  /// No description provided for @reviewApproveGroup.
  ///
  /// In az, this message translates to:
  /// **'Qrupu təsdiqlə Ctrl'**
  String get reviewApproveGroup;

  /// No description provided for @reviewRevoke.
  ///
  /// In az, this message translates to:
  /// **'İcazəni ləğv et'**
  String get reviewRevoke;

  /// No description provided for @reviewPrevious.
  ///
  /// In az, this message translates to:
  /// **'Əvvəlki fərq'**
  String get reviewPrevious;

  /// No description provided for @reviewNext.
  ///
  /// In az, this message translates to:
  /// **'Növbəti fərq'**
  String get reviewNext;

  /// No description provided for @reviewTagOriginal.
  ///
  /// In az, this message translates to:
  /// **'Orijinal · yalnız oxu'**
  String get reviewTagOriginal;

  /// No description provided for @reviewTagFinal.
  ///
  /// In az, this message translates to:
  /// **'Yekun · redaktə olunur'**
  String get reviewTagFinal;

  /// No description provided for @reviewColRank.
  ///
  /// In az, this message translates to:
  /// **'Sıra'**
  String get reviewColRank;

  /// No description provided for @reviewColTotal.
  ///
  /// In az, this message translates to:
  /// **'Cəmi'**
  String get reviewColTotal;

  /// No description provided for @reviewFooterExpected.
  ///
  /// In az, this message translates to:
  /// **'Cəmi (təsdiqlənmiş satışlar)'**
  String get reviewFooterExpected;

  /// No description provided for @reviewFooterShown.
  ///
  /// In az, this message translates to:
  /// **'Cəmi'**
  String get reviewFooterShown;

  /// No description provided for @reviewAllowedRowPill.
  ///
  /// In az, this message translates to:
  /// **'İCAZƏ VERİLİB'**
  String get reviewAllowedRowPill;

  /// No description provided for @reviewNotInOriginal.
  ///
  /// In az, this message translates to:
  /// **'Orijinalda yoxdur ∅'**
  String get reviewNotInOriginal;

  /// No description provided for @dialogAllowTitle.
  ///
  /// In az, this message translates to:
  /// **'Qırmızı sətrə icazə verilsin?'**
  String get dialogAllowTitle;

  /// No description provided for @dialogAllowBody.
  ///
  /// In az, this message translates to:
  /// **'{name}: orijinal fayl {expected}, yekun fayl {shown}, fərq {diff}. Rəqəmlər uyğun gəlmir. Əmin deyilsinizsə, əvvəlcə F2 ilə düzəldin.'**
  String dialogAllowBody(
    String name,
    String expected,
    String shown,
    String diff,
  );

  /// No description provided for @dialogAllowYes.
  ///
  /// In az, this message translates to:
  /// **'Bəli, icazə verirəm'**
  String get dialogAllowYes;

  /// No description provided for @reviewToastAllowed.
  ///
  /// In az, this message translates to:
  /// **'Qırmızı sətrə icazə verildi'**
  String get reviewToastAllowed;

  /// No description provided for @reviewToastEdited.
  ///
  /// In az, this message translates to:
  /// **'Xana dəyişdirildi — yoxlama yeniləndi'**
  String get reviewToastEdited;

  /// No description provided for @reviewToastFinished.
  ///
  /// In az, this message translates to:
  /// **'Yoxlama tamamlandı'**
  String get reviewToastFinished;

  /// No description provided for @reviewKeyEnter.
  ///
  /// In az, this message translates to:
  /// **'Enter'**
  String get reviewKeyEnter;

  /// No description provided for @reviewKeyEnterHint.
  ///
  /// In az, this message translates to:
  /// **'Təsdiqlə'**
  String get reviewKeyEnterHint;

  /// No description provided for @reviewKeyCtrlEnter.
  ///
  /// In az, this message translates to:
  /// **'Ctrl+Enter'**
  String get reviewKeyCtrlEnter;

  /// No description provided for @reviewKeyCtrlEnterHint.
  ///
  /// In az, this message translates to:
  /// **'Qrupu təsdiqlə'**
  String get reviewKeyCtrlEnterHint;

  /// No description provided for @reviewKeyArrows.
  ///
  /// In az, this message translates to:
  /// **'↑ ↓'**
  String get reviewKeyArrows;

  /// No description provided for @reviewKeyArrowsHint.
  ///
  /// In az, this message translates to:
  /// **'Fərqlər arasında'**
  String get reviewKeyArrowsHint;

  /// No description provided for @reviewKeyF2.
  ///
  /// In az, this message translates to:
  /// **'F2'**
  String get reviewKeyF2;

  /// No description provided for @reviewKeyF2Hint.
  ///
  /// In az, this message translates to:
  /// **'Xananı redaktə et'**
  String get reviewKeyF2Hint;

  /// No description provided for @reviewKeyUndo.
  ///
  /// In az, this message translates to:
  /// **'Ctrl+Z'**
  String get reviewKeyUndo;

  /// No description provided for @reviewKeyUndoHint.
  ///
  /// In az, this message translates to:
  /// **'Geri al'**
  String get reviewKeyUndoHint;

  /// No description provided for @reviewKeySpace.
  ///
  /// In az, this message translates to:
  /// **'Space'**
  String get reviewKeySpace;

  /// No description provided for @reviewKeySpaceHint.
  ///
  /// In az, this message translates to:
  /// **'Mərkəzə qaytar'**
  String get reviewKeySpaceHint;

  /// No description provided for @reviewStatusRed.
  ///
  /// In az, this message translates to:
  /// **'Həll olunmamış {count} qırmızı sətir var — F2 ilə düzəldin və ya icazə verin'**
  String reviewStatusRed(int count);

  /// No description provided for @reviewStatusWarn.
  ///
  /// In az, this message translates to:
  /// **'{count} sətir gözləyir'**
  String reviewStatusWarn(int count);

  /// No description provided for @reviewStatusAllowed.
  ///
  /// In az, this message translates to:
  /// **'{count} icazəli qırmızı sətir'**
  String reviewStatusAllowed(int count);

  /// No description provided for @reviewStatusDone.
  ///
  /// In az, this message translates to:
  /// **'Hamısı yoxlanılıb'**
  String get reviewStatusDone;

  /// No description provided for @reviewFinish.
  ///
  /// In az, this message translates to:
  /// **'Bitir'**
  String get reviewFinish;

  /// No description provided for @dialogFinishTitle.
  ///
  /// In az, this message translates to:
  /// **'İcazə verilmiş qırmızı sətirlər var'**
  String get dialogFinishTitle;

  /// No description provided for @dialogFinishBody.
  ///
  /// In az, this message translates to:
  /// **'Aşağıdakı sətirlərdə rəqəmlər uyğun gəlmir, amma sizin icazənizlə davam edir:'**
  String get dialogFinishBody;

  /// No description provided for @dialogFinishLine.
  ///
  /// In az, this message translates to:
  /// **'• {name}: {expected} → {shown}'**
  String dialogFinishLine(String name, String expected, String shown);

  /// No description provided for @dialogFinishBack.
  ///
  /// In az, this message translates to:
  /// **'Geri qayıt'**
  String get dialogFinishBack;

  /// No description provided for @dialogFinishContinue.
  ///
  /// In az, this message translates to:
  /// **'Davam et'**
  String get dialogFinishContinue;

  /// No description provided for @resultViewReview.
  ///
  /// In az, this message translates to:
  /// **'Yoxlamaya bax'**
  String get resultViewReview;

  /// No description provided for @resultAllowedPill.
  ///
  /// In az, this message translates to:
  /// **'{count} icazəli qırmızı sətir'**
  String resultAllowedPill(int count);

  /// No description provided for @failureImportNoCorrectionNeeded.
  ///
  /// In az, this message translates to:
  /// **'Düzəliş edilmiş versiyanı təsdiqləməyə ehtiyac yoxdur.'**
  String get failureImportNoCorrectionNeeded;

  /// No description provided for @failureImportCorrectionTargetMissing.
  ///
  /// In az, this message translates to:
  /// **'Bu tarixin yekun reytinqi tapılmadı. Düzəliş edilmiş versiya yaradıla bilməz.'**
  String get failureImportCorrectionTargetMissing;

  /// No description provided for @correctionTitle.
  ///
  /// In az, this message translates to:
  /// **'Bu tarix üçün yekun reytinq var'**
  String get correctionTitle;

  /// No description provided for @correctionBody.
  ///
  /// In az, this message translates to:
  /// **'{date} üçün yekun reytinq (versiya {version}) artıq təsdiqlənib və dəyişdirilə bilməz. Davam etsəniz, düzəliş edilmiş versiya (v{next}) yaradılacaq, köhnə versiya olduğu kimi qalacaq. Davam edilsin?'**
  String correctionBody(String date, int version, int next);

  /// No description provided for @correctionCreate.
  ///
  /// In az, this message translates to:
  /// **'Düzəliş edilmiş versiya yarat (v{next})'**
  String correctionCreate(int next);

  /// No description provided for @correctionCancel.
  ///
  /// In az, this message translates to:
  /// **'İmtina et'**
  String get correctionCancel;

  /// No description provided for @correctionToast.
  ///
  /// In az, this message translates to:
  /// **'Düzəliş edilmiş versiya yaradıldı'**
  String get correctionToast;

  /// No description provided for @resultCorrectionPill.
  ///
  /// In az, this message translates to:
  /// **'v{next} — Düzəliş'**
  String resultCorrectionPill(int next);

  /// No description provided for @summaryTitle.
  ///
  /// In az, this message translates to:
  /// **'Nəzarət xülasəsi'**
  String get summaryTitle;

  /// No description provided for @summaryIntro.
  ///
  /// In az, this message translates to:
  /// **'Təsdiqləməzdən əvvəl rəqəmləri yoxlayın.'**
  String get summaryIntro;

  /// No description provided for @summaryDate.
  ///
  /// In az, this message translates to:
  /// **'Tarix: {date} · versiya {version}'**
  String summaryDate(String date, int version);

  /// No description provided for @summaryRowsRead.
  ///
  /// In az, this message translates to:
  /// **'Oxunan sətirlər: {count}'**
  String summaryRowsRead(int count);

  /// No description provided for @summaryApproved.
  ///
  /// In az, this message translates to:
  /// **'Təsdiqlənmiş sətirlər: {count}'**
  String summaryApproved(int count);

  /// No description provided for @summaryExcludedStatus.
  ///
  /// In az, this message translates to:
  /// **'Statusa görə çıxarılan: {count}'**
  String summaryExcludedStatus(int count);

  /// No description provided for @summaryStatusLine.
  ///
  /// In az, this message translates to:
  /// **'{status}: {count}'**
  String summaryStatusLine(String status, int count);

  /// No description provided for @summaryExcludedDate.
  ///
  /// In az, this message translates to:
  /// **'Başqa tarixli sətirlər: {count}'**
  String summaryExcludedDate(int count);

  /// No description provided for @summaryBlank.
  ///
  /// In az, this message translates to:
  /// **'Boş sətirlər: {count}'**
  String summaryBlank(int count);

  /// No description provided for @summaryUserExcluded.
  ///
  /// In az, this message translates to:
  /// **'Sizin çıxardığınız sətirlər: {count}'**
  String summaryUserExcluded(int count);

  /// No description provided for @summaryRejected.
  ///
  /// In az, this message translates to:
  /// **'Rədd edilən sətirlər: {count}'**
  String summaryRejected(int count);

  /// No description provided for @summaryRowsBalanced.
  ///
  /// In az, this message translates to:
  /// **'Sətir hesabı uyğundur'**
  String get summaryRowsBalanced;

  /// No description provided for @summaryRowsUnbalanced.
  ///
  /// In az, this message translates to:
  /// **'Sətir hesabı uyğun gəlmir'**
  String get summaryRowsUnbalanced;

  /// No description provided for @summaryMoney.
  ///
  /// In az, this message translates to:
  /// **'Təsdiqlənmiş məbləğ {approved} = reytinq cəmi {ranking} + çıxarılan {excluded}'**
  String summaryMoney(String approved, String ranking, String excluded);

  /// No description provided for @summaryMoneyUnbalanced.
  ///
  /// In az, this message translates to:
  /// **'Məbləğ hesabı uyğun gəlmir'**
  String get summaryMoneyUnbalanced;

  /// No description provided for @summaryFileTotalMatched.
  ///
  /// In az, this message translates to:
  /// **'Faylın cəm sətri uyğundur: {total}'**
  String summaryFileTotalMatched(String total);

  /// No description provided for @summaryFileTotalMismatch.
  ///
  /// In az, this message translates to:
  /// **'Faylın cəm sətri uyğun gəlmir: {total}'**
  String summaryFileTotalMismatch(String total);

  /// No description provided for @summaryFileTotalAbsent.
  ///
  /// In az, this message translates to:
  /// **'Faylda cəm sətri yoxdur'**
  String get summaryFileTotalAbsent;

  /// No description provided for @summaryDualPath.
  ///
  /// In az, this message translates to:
  /// **'İkiqat hesablama uyğundur'**
  String get summaryDualPath;

  /// No description provided for @summaryDualPathFailed.
  ///
  /// In az, this message translates to:
  /// **'İkiqat hesablama uyğun gəlmir'**
  String get summaryDualPathFailed;

  /// No description provided for @summaryInvariants.
  ///
  /// In az, this message translates to:
  /// **'Reytinq qaydaları yoxlanıldı'**
  String get summaryInvariants;

  /// No description provided for @summaryInvariantsFailed.
  ///
  /// In az, this message translates to:
  /// **'Reytinq qaydaları pozulub'**
  String get summaryInvariantsFailed;

  /// No description provided for @summaryShownTotal.
  ///
  /// In az, this message translates to:
  /// **'Yekun fayldakı cəm (icazəli qırmızı sətirlərlə): {total}'**
  String summaryShownTotal(String total);

  /// No description provided for @summarySource.
  ///
  /// In az, this message translates to:
  /// **'Mənbə faylın SHA-256: {hash}…'**
  String summarySource(String hash);

  /// No description provided for @summaryConfirm.
  ///
  /// In az, this message translates to:
  /// **'Təsdiqlə'**
  String get summaryConfirm;

  /// No description provided for @failureExportFileMismatch.
  ///
  /// In az, this message translates to:
  /// **'Yekun fayl gözlənilən məzmunla uyğun gəlmir. Təsdiq dayandırıldı.'**
  String get failureExportFileMismatch;

  /// No description provided for @failureFlowNotReady.
  ///
  /// In az, this message translates to:
  /// **'Gün hələ təsdiqə hazır deyil. Əvvəlcə bütün xətaları həll edin.'**
  String get failureFlowNotReady;

  /// No description provided for @failureFlowCorrectionPending.
  ///
  /// In az, this message translates to:
  /// **'Əvvəlcə düzəliş edilmiş versiyanı təsdiqləyin.'**
  String get failureFlowCorrectionPending;

  /// No description provided for @failureFlowDraftMissing.
  ///
  /// In az, this message translates to:
  /// **'Qaralama iş tapılmadı. Faylı yenidən seçin.'**
  String get failureFlowDraftMissing;

  /// No description provided for @failureFlowOutputChanged.
  ///
  /// In az, this message translates to:
  /// **'Yekun fayl yazıldıqdan sonra dəyişib və ya silinib. Təsdiq dayandırıldı.'**
  String get failureFlowOutputChanged;

  /// No description provided for @failureFlowArchiveMismatch.
  ///
  /// In az, this message translates to:
  /// **'Arxiv nüsxəsi faylın özü ilə uyğun gəlmir. Təsdiq dayandırıldı.'**
  String get failureFlowArchiveMismatch;

  /// No description provided for @resultFileReady.
  ///
  /// In az, this message translates to:
  /// **'Yekun fayl hazırdır'**
  String get resultFileReady;

  /// No description provided for @resultFileWriting.
  ///
  /// In az, this message translates to:
  /// **'Yekun fayl yazılır…'**
  String get resultFileWriting;

  /// No description provided for @resultFileWriteFailed.
  ///
  /// In az, this message translates to:
  /// **'Yekun fayl yazılmadı: {reason}'**
  String resultFileWriteFailed(String reason);

  /// No description provided for @resultRetryWrite.
  ///
  /// In az, this message translates to:
  /// **'Yenidən yaz'**
  String get resultRetryWrite;

  /// No description provided for @resultBackupWarning.
  ///
  /// In az, this message translates to:
  /// **'Fayl təsdiqləndi, amma ehtiyat nüsxə alınmadı. Proqram növbəti açılışda yenidən cəhd edəcək.'**
  String get resultBackupWarning;

  /// No description provided for @reviewApproving.
  ///
  /// In az, this message translates to:
  /// **'Fayl təsdiqlənir…'**
  String get reviewApproving;

  /// No description provided for @toastFileApproved.
  ///
  /// In az, this message translates to:
  /// **'Fayl təsdiqləndi — indi paylaşmaq olar'**
  String get toastFileApproved;

  /// No description provided for @exportNoteConfirmed.
  ///
  /// In az, this message translates to:
  /// **'İstifadəçi təsdiqlədi'**
  String get exportNoteConfirmed;

  /// No description provided for @exportNoteExcluded.
  ///
  /// In az, this message translates to:
  /// **'Sətir istifadəçi tərəfindən çıxarıldı'**
  String get exportNoteExcluded;

  /// No description provided for @recoveryTitle.
  ///
  /// In az, this message translates to:
  /// **'Əvvəlki iş tamamlanmayıb'**
  String get recoveryTitle;

  /// No description provided for @recoveryBody.
  ///
  /// In az, this message translates to:
  /// **'Təsdiqlənməmiş iş bağlandı: {dates}. Faylı yenidən seçin.'**
  String recoveryBody(String dates);

  /// No description provided for @recoveryRemoved.
  ///
  /// In az, this message translates to:
  /// **'Silinən qaralama fayllar: {files}'**
  String recoveryRemoved(String files);

  /// No description provided for @recoveryKept.
  ///
  /// In az, this message translates to:
  /// **'Dəyişdirilmiş fayllar yerində saxlanıldı: {files}'**
  String recoveryKept(String files);

  /// No description provided for @recoveryFailed.
  ///
  /// In az, this message translates to:
  /// **'Bərpa tamamlanmadı. Proqram növbəti açılışda yenidən cəhd edəcək.'**
  String get recoveryFailed;

  /// No description provided for @recoveryOk.
  ///
  /// In az, this message translates to:
  /// **'Aydındır'**
  String get recoveryOk;

  /// No description provided for @failureEditedUnreadable.
  ///
  /// In az, this message translates to:
  /// **'Excel-də dəyişdirilmiş faylı oxumaq olmur. Faylı Excel-də yadda saxlayıb bağlayın və yenidən cəhd edin.'**
  String get failureEditedUnreadable;

  /// No description provided for @failureEditedTimeout.
  ///
  /// In az, this message translates to:
  /// **'Dəyişdirilmiş faylın oxunması çox uzun çəkdi. Yenidən cəhd edin.'**
  String get failureEditedTimeout;

  /// No description provided for @failureEditedSheetMissing.
  ///
  /// In az, this message translates to:
  /// **'Faylda reytinq vərəqi tapılmadı. Vərəqin adını dəyişməyin.'**
  String get failureEditedSheetMissing;

  /// No description provided for @failureEditedNameChanged.
  ///
  /// In az, this message translates to:
  /// **'{cell} xanasında işçi adı dəyişib və ya sətir əlavə edilib, ya da silinib. Adlara və sətirlərə toxunmayın, yalnız məbləğləri dəyişin.'**
  String failureEditedNameChanged(String cell);

  /// No description provided for @failureEditedNameRepeated.
  ///
  /// In az, this message translates to:
  /// **'{cell} xanasındakı işçi adı faylda ikinci dəfə yazılıb.'**
  String failureEditedNameRepeated(String cell);

  /// No description provided for @failureEditedAmountNotNumber.
  ///
  /// In az, this message translates to:
  /// **'{cell} xanasında məbləğ boşdur və ya rəqəm deyil.'**
  String failureEditedAmountNotNumber(String cell);

  /// No description provided for @failureEditedAmountNegative.
  ///
  /// In az, this message translates to:
  /// **'{cell} xanasında məbləğ mənfidir.'**
  String failureEditedAmountNegative(String cell);

  /// No description provided for @failureEditedAmountInvalid.
  ///
  /// In az, this message translates to:
  /// **'{cell} xanasında məbləğ düzgün deyil (vergüldən sonra ən çoxu 2 rəqəm).'**
  String failureEditedAmountInvalid(String cell);

  /// No description provided for @failureShareLaunch.
  ///
  /// In az, this message translates to:
  /// **'Lazımi proqramı açmaq olmadı.'**
  String get failureShareLaunch;

  /// No description provided for @failureShareAction.
  ///
  /// In az, this message translates to:
  /// **'Əməliyyat alınmadı. Excel-in quraşdırıldığını və faylın yerində olduğunu yoxlayın.'**
  String get failureShareAction;

  /// No description provided for @resultShare.
  ///
  /// In az, this message translates to:
  /// **'Paylaş'**
  String get resultShare;

  /// No description provided for @shareReveal.
  ///
  /// In az, this message translates to:
  /// **'Qovluqda göstər'**
  String get shareReveal;

  /// No description provided for @shareCopyFile.
  ///
  /// In az, this message translates to:
  /// **'Faylı kopyala'**
  String get shareCopyFile;

  /// No description provided for @shareEmail.
  ///
  /// In az, this message translates to:
  /// **'E-poçt qaralaması'**
  String get shareEmail;

  /// No description provided for @toastOpenReadOnly.
  ///
  /// In az, this message translates to:
  /// **'Excel-də açılır (yalnız oxu)...'**
  String get toastOpenReadOnly;

  /// No description provided for @toastOpenEdit.
  ///
  /// In az, this message translates to:
  /// **'Excel-də redaktə rejimində açılır...'**
  String get toastOpenEdit;

  /// No description provided for @toastRevealed.
  ///
  /// In az, this message translates to:
  /// **'Qovluqda göstərilir'**
  String get toastRevealed;

  /// No description provided for @toastFileCopied.
  ///
  /// In az, this message translates to:
  /// **'Fayl kopyalandı — WhatsApp-a yapışdırın'**
  String get toastFileCopied;

  /// No description provided for @toastEmailDraft.
  ///
  /// In az, this message translates to:
  /// **'E-poçt qaralaması açılır — faylı Ctrl+V ilə əlavə edin'**
  String get toastEmailDraft;

  /// No description provided for @toastFileReread.
  ///
  /// In az, this message translates to:
  /// **'Excel-dəki dəyişikliklər oxundu: {count} məbləğ fərqlidir'**
  String toastFileReread(int count);

  /// No description provided for @emailSubject.
  ///
  /// In az, this message translates to:
  /// **'Gündəlik satış reytinqi — {date}'**
  String emailSubject(String date);

  /// No description provided for @emailBody.
  ///
  /// In az, this message translates to:
  /// **'Salam,\n\n{date} tarixli gündəlik satış reytinqi əlavədədir ({file}).\n\nHörmətlə'**
  String emailBody(String date, String file);

  /// No description provided for @employeesSearchHint.
  ///
  /// In az, this message translates to:
  /// **'Ada görə axtar'**
  String get employeesSearchHint;

  /// No description provided for @employeesActiveCount.
  ///
  /// In az, this message translates to:
  /// **'{count} aktiv'**
  String employeesActiveCount(int count);

  /// No description provided for @employeesInfo.
  ///
  /// In az, this message translates to:
  /// **'Siyahı başqa mənbədən gəlir və buradan dəyişdirilmir. Adlar yalnız ingilis əlifbası ilə, kiçik hərflə yazılır: ad. soyad (məsələn: orkhan. hasanov).'**
  String get employeesInfo;

  /// No description provided for @employeesColNumber.
  ///
  /// In az, this message translates to:
  /// **'№'**
  String get employeesColNumber;

  /// No description provided for @employeesColName.
  ///
  /// In az, this message translates to:
  /// **'Ad (yekun faylda görünən)'**
  String get employeesColName;

  /// No description provided for @employeesColStatus.
  ///
  /// In az, this message translates to:
  /// **'Status'**
  String get employeesColStatus;

  /// No description provided for @employeesStatusActive.
  ///
  /// In az, this message translates to:
  /// **'Aktiv'**
  String get employeesStatusActive;

  /// No description provided for @employeesEmpty.
  ///
  /// In az, this message translates to:
  /// **'Siyahıda hələ aktiv işçi yoxdur.'**
  String get employeesEmpty;

  /// No description provided for @gridNoResults.
  ///
  /// In az, this message translates to:
  /// **'Nəticə tapılmadı'**
  String get gridNoResults;

  /// No description provided for @historyLoading.
  ///
  /// In az, this message translates to:
  /// **'Tarixçə yüklənir…'**
  String get historyLoading;

  /// No description provided for @historyEmpty.
  ///
  /// In az, this message translates to:
  /// **'Hələ təsdiqlənmiş reytinq yoxdur.'**
  String get historyEmpty;

  /// No description provided for @historyOnlyDifferences.
  ///
  /// In az, this message translates to:
  /// **'Yalnız fərqi olanlar'**
  String get historyOnlyDifferences;

  /// No description provided for @historyOnlyAllowedRed.
  ///
  /// In az, this message translates to:
  /// **'Yalnız icazəli qırmızı'**
  String get historyOnlyAllowedRed;

  /// No description provided for @historyDateHint.
  ///
  /// In az, this message translates to:
  /// **'məs. 2026-11'**
  String get historyDateHint;

  /// No description provided for @historyColDate.
  ///
  /// In az, this message translates to:
  /// **'Tarix'**
  String get historyColDate;

  /// No description provided for @historyColFile.
  ///
  /// In az, this message translates to:
  /// **'Fayl'**
  String get historyColFile;

  /// No description provided for @historyColTotal.
  ///
  /// In az, this message translates to:
  /// **'Cəmi'**
  String get historyColTotal;

  /// No description provided for @historyColWarn.
  ///
  /// In az, this message translates to:
  /// **'Fərq'**
  String get historyColWarn;

  /// No description provided for @historyColFixed.
  ///
  /// In az, this message translates to:
  /// **'Düzəldilib'**
  String get historyColFixed;

  /// No description provided for @historyColAllowed.
  ///
  /// In az, this message translates to:
  /// **'İcazəli'**
  String get historyColAllowed;

  /// No description provided for @historyColStatus.
  ///
  /// In az, this message translates to:
  /// **'Status'**
  String get historyColStatus;

  /// No description provided for @historyColOpen.
  ///
  /// In az, this message translates to:
  /// **''**
  String get historyColOpen;

  /// No description provided for @historyStatusAll.
  ///
  /// In az, this message translates to:
  /// **'Hamısı'**
  String get historyStatusAll;

  /// No description provided for @historyStatusApproved.
  ///
  /// In az, this message translates to:
  /// **'Təsdiqlənib'**
  String get historyStatusApproved;

  /// No description provided for @historyStatusWithNotes.
  ///
  /// In az, this message translates to:
  /// **'Qeydlərlə təsdiqlənib'**
  String get historyStatusWithNotes;

  /// No description provided for @historyStatusAllowedRed.
  ///
  /// In az, this message translates to:
  /// **'İcazəli qırmızı ilə'**
  String get historyStatusAllowedRed;

  /// No description provided for @historyStatusCorrection.
  ///
  /// In az, this message translates to:
  /// **'Düzəliş (v2)'**
  String get historyStatusCorrection;

  /// No description provided for @historyStatusCorrectionVersion.
  ///
  /// In az, this message translates to:
  /// **'Düzəliş (v{version})'**
  String historyStatusCorrectionVersion(int version);

  /// No description provided for @historyNoCount.
  ///
  /// In az, this message translates to:
  /// **'—'**
  String get historyNoCount;

  /// No description provided for @historyOpen.
  ///
  /// In az, this message translates to:
  /// **'Faylı yalnız oxu rejimində aç'**
  String get historyOpen;

  /// No description provided for @failureImportCorrectionDateMismatch.
  ///
  /// In az, this message translates to:
  /// **'Bu fayl düzəliş üçün seçilmiş tarixə aid deyil. Həmin tarixin faylını seçin.'**
  String get failureImportCorrectionDateMismatch;

  /// No description provided for @failureImportCorrectionTargetChanged.
  ///
  /// In az, this message translates to:
  /// **'Bu tarix üçün artıq daha yeni yekun versiya var. Düzəlişi Tarixçədən yenidən başladın.'**
  String get failureImportCorrectionTargetChanged;

  /// No description provided for @historyVerify.
  ///
  /// In az, this message translates to:
  /// **'Bütövlüyü yoxla'**
  String get historyVerify;

  /// No description provided for @historyVerifying.
  ///
  /// In az, this message translates to:
  /// **'Yoxlanılır…'**
  String get historyVerifying;

  /// No description provided for @historyCorrection.
  ///
  /// In az, this message translates to:
  /// **'Düzəliş edilmiş versiya yarat'**
  String get historyCorrection;

  /// No description provided for @historyCorrectionHint.
  ///
  /// In az, this message translates to:
  /// **'Cədvəldən tarixin son yekun versiyasını seçin'**
  String get historyCorrectionHint;

  /// No description provided for @historyCorrectionBusy.
  ///
  /// In az, this message translates to:
  /// **'Bugün səhifəsində fayl hələ işlənir. Bir az sonra yenidən cəhd edin.'**
  String get historyCorrectionBusy;

  /// No description provided for @historyCorrectionCloseBody.
  ///
  /// In az, this message translates to:
  /// **'Bugün səhifəsindəki açıq fayl bağlanacaq və təsdiqlənməmiş qaralama silinəcək. Davam edilsin?'**
  String get historyCorrectionCloseBody;

  /// No description provided for @correctionBanner.
  ///
  /// In az, this message translates to:
  /// **'Düzəliş rejimi: {date} üçün v{next} hazırlanır. Yalnız bu tarixin faylını seçin. v{version} dəyişmədən qalır.'**
  String correctionBanner(String date, int version, int next);

  /// No description provided for @correctionBannerCancel.
  ///
  /// In az, this message translates to:
  /// **'Düzəliş rejimindən çıx'**
  String get correctionBannerCancel;

  /// No description provided for @integrityTitlePassed.
  ///
  /// In az, this message translates to:
  /// **'Bütövlük yoxlanıldı: hər şey qaydasındadır'**
  String get integrityTitlePassed;

  /// No description provided for @integrityTitleFailed.
  ///
  /// In az, this message translates to:
  /// **'Bütövlük yoxlanışı: problem tapıldı'**
  String get integrityTitleFailed;

  /// No description provided for @integrityBody.
  ///
  /// In az, this message translates to:
  /// **'Verilənlər bazası, audit jurnalı və arxiv faylları yenidən yoxlanıldı. Heç nə dəyişdirilmədi.'**
  String get integrityBody;

  /// No description provided for @integrityDatabaseOk.
  ///
  /// In az, this message translates to:
  /// **'Verilənlər bazası: qaydasındadır'**
  String get integrityDatabaseOk;

  /// No description provided for @integrityDatabaseBad.
  ///
  /// In az, this message translates to:
  /// **'Verilənlər bazası: zədələnib (kod: {code})'**
  String integrityDatabaseBad(String code);

  /// No description provided for @integrityTriggersOk.
  ///
  /// In az, this message translates to:
  /// **'Dəyişməzlik qorunması: qaydasındadır'**
  String get integrityTriggersOk;

  /// No description provided for @integrityTriggersBad.
  ///
  /// In az, this message translates to:
  /// **'Dəyişməzlik qorunması: pozulub (kod: {code})'**
  String integrityTriggersBad(String code);

  /// No description provided for @integrityAuditOk.
  ///
  /// In az, this message translates to:
  /// **'Audit jurnalı: {count} qeyd, zəncir qırılmayıb'**
  String integrityAuditOk(int count);

  /// No description provided for @integrityAuditBroken.
  ///
  /// In az, this message translates to:
  /// **'Audit jurnalı: zəncir {seq} nömrəli qeyddə qırılıb'**
  String integrityAuditBroken(int seq);

  /// No description provided for @integrityAuditTail.
  ///
  /// In az, this message translates to:
  /// **'Audit jurnalı: son qeydlər silinib və ya dəyişdirilib'**
  String get integrityAuditTail;

  /// No description provided for @integrityAuditUnreadable.
  ///
  /// In az, this message translates to:
  /// **'Audit jurnalı oxunmadı (kod: {code})'**
  String integrityAuditUnreadable(String code);

  /// No description provided for @integrityArchivesOk.
  ///
  /// In az, this message translates to:
  /// **'Arxiv: {count} yekun reytinqin faylları dəyişməyib'**
  String integrityArchivesOk(int count);

  /// No description provided for @integrityArchivesBad.
  ///
  /// In az, this message translates to:
  /// **'Arxiv: {count} yekun reytinqdən {failed} problemlidir'**
  String integrityArchivesBad(int failed, int count);

  /// No description provided for @integrityRunsUnreadable.
  ///
  /// In az, this message translates to:
  /// **'Arxiv: reytinqlərin siyahısı oxunmadı, fayllar yoxlanılmadı'**
  String get integrityRunsUnreadable;

  /// No description provided for @integrityRunLine.
  ///
  /// In az, this message translates to:
  /// **'{date} v{version}: mənbə faylı — {source}, nəticə faylı — {output}'**
  String integrityRunLine(
    String date,
    int version,
    String source,
    String output,
  );

  /// No description provided for @integrityStateOk.
  ///
  /// In az, this message translates to:
  /// **'qaydasındadır'**
  String get integrityStateOk;

  /// No description provided for @integrityStateMissing.
  ///
  /// In az, this message translates to:
  /// **'tapılmadı'**
  String get integrityStateMissing;

  /// No description provided for @integrityStateChanged.
  ///
  /// In az, this message translates to:
  /// **'dəyişdirilib'**
  String get integrityStateChanged;

  /// No description provided for @integrityStateUnreadable.
  ///
  /// In az, this message translates to:
  /// **'oxunmadı'**
  String get integrityStateUnreadable;

  /// No description provided for @integrityStateNotRecorded.
  ///
  /// In az, this message translates to:
  /// **'yolu saxlanmayıb'**
  String get integrityStateNotRecorded;

  /// No description provided for @integrityExportTitle.
  ///
  /// In az, this message translates to:
  /// **'Məlumat üçün (xəta deyil): ixrac qovluğundakı iş faylları'**
  String get integrityExportTitle;

  /// No description provided for @integrityExportLine.
  ///
  /// In az, this message translates to:
  /// **'{date} v{version}: {state}'**
  String integrityExportLine(String date, int version, String state);

  /// No description provided for @integrityNotLogged.
  ///
  /// In az, this message translates to:
  /// **'Diqqət: yoxlamanın nəticəsi audit jurnalına yazılmadı.'**
  String get integrityNotLogged;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['az'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'az':
      return AppLocalizationsAz();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
