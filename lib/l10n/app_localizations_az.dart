// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Azerbaijani (`az`).
class AppLocalizationsAz extends AppLocalizations {
  AppLocalizationsAz([String locale = 'az']) : super(locale);

  @override
  String get appTitle => 'FinSoft Reytinq';

  @override
  String get navRating => 'Bugün';

  @override
  String get navEmployees => 'İşçilər';

  @override
  String get navHistory => 'Tarixçə';

  @override
  String get shellLogo => 'LOGO';

  @override
  String get shellUserName => 'İstifadəçi adı';

  @override
  String get shellUserRole => 'Satış şöbəsinin rəisi';

  @override
  String shellWorkDay(String date) {
    return 'İş günü: $date';
  }

  @override
  String get shellGroup => 'Gündəlik reytinq';

  @override
  String get shellExit => 'Çıxış';

  @override
  String get shellExitLocked => 'Çıxış bu mərhələdə bağlıdır';

  @override
  String headerTitle(String page) {
    return 'Gündəlik reytinq · $page';
  }

  @override
  String get stepFile => 'Fayl';

  @override
  String get stepCheck => 'Yoxlama';

  @override
  String get stepResult => 'Nəticə';

  @override
  String stepChip(int number, String label) {
    return '$number. $label';
  }

  @override
  String get gridCreateFilter => 'Filtr yaradın';

  @override
  String gridTotalItems(int count) {
    return 'Ümumi elementlər: $count';
  }

  @override
  String employeesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Siyahıda $count əməkdaş var.',
      zero: 'Siyahıda hələ əməkdaş yoxdur.',
    );
    return '$_temp0';
  }

  @override
  String get employeesLoading => 'Əməkdaş siyahısı yüklənir…';

  @override
  String get historyPagePlaceholder =>
      'Burada əvvəlki reytinqlərə baxacaq, onların bütövlüyünü yoxlayacaq və düzəliş edilmiş versiya yaradacaqsınız.';

  @override
  String get actionClose => 'Bağla';

  @override
  String get actionCancel => 'Ləğv et';

  @override
  String get actionConfirm => 'Təsdiqlə';

  @override
  String get actionRetry => 'Yenidən cəhd et';

  @override
  String get severityBlocking => 'Bloklayır';

  @override
  String get severityNeedsConfirmation => 'Təsdiq tələb edir';

  @override
  String get severityInfo => 'Məlumat';

  @override
  String get startupLoading => 'Proqram hazırlanır…';

  @override
  String get startupErrorTitle => 'Proqram açıla bilmədi';

  @override
  String get startupErrorHint =>
      'Məlumatlarınız dəyişdirilməyib. Proqramı bağlayıb yenidən açın. Problem təkrarlanarsa, məlumatları ehtiyat nüsxədən bərpa etmək lazım ola bilər.';

  @override
  String errorCode(String code) {
    return 'Xəta kodu: $code';
  }

  @override
  String get unexpectedErrorTitle => 'Gözlənilməz xəta baş verdi';

  @override
  String get unexpectedErrorBody =>
      'Əməliyyat dayandırıldı. Davam etmək üçün proqramı bağlayıb yenidən açın.';

  @override
  String get unexpectedErrorPanel => 'Bu hissə göstərilə bilmədi.';

  @override
  String get startupFailureDataFolder =>
      'Məlumat qovluğu yaradıla və ya açıla bilmədi.';

  @override
  String get startupFailureDatabaseOpen => 'Verilənlər bazası açıla bilmədi.';

  @override
  String get startupFailureDatabaseCorrupt =>
      'Verilənlər bazası zədələnib: bütövlük yoxlaması keçmədi.';

  @override
  String get startupFailureTriggers =>
      'Verilənlər bazasının qoruma qaydaları natamamdır və ya dəyişdirilib.';

  @override
  String get startupFailureAuditChain => 'Audit jurnalının zənciri pozulub.';

  @override
  String get startupFailureSettings => 'Ayarlar oxuna bilmədi.';

  @override
  String get startupFailureProfile =>
      'Standart fayl profili hazırlana bilmədi.';

  @override
  String get startupFailureSeed =>
      'Nümunə əməkdaş siyahısı əlavə edilə bilmədi.';

  @override
  String get failureUnknown =>
      'Gözlənilməz xəta baş verdi. Əməliyyat dayandırıldı.';

  @override
  String get failureDatabase =>
      'Verilənlər bazası ilə işləmək mümkün olmadı. Dəyişiklik yadda saxlanılmadı.';

  @override
  String get failureInvalidInput => 'Daxil edilən məlumat düzgün deyil.';

  @override
  String get failureRosterEmptyName => 'Ad boş ola bilməz.';

  @override
  String get failureRosterNameTooLong => 'Ad çox uzundur.';

  @override
  String get failureRosterFormulaPrefix =>
      'Ad =, +, - və ya @ işarəsi ilə başlaya bilməz.';

  @override
  String get failureRosterDuplicateActiveName =>
      'Bu adda aktiv əməkdaş artıq var.';

  @override
  String get failureRosterInvalidNameFormat =>
      'Ad düzgün yazılmayıb. Ad yalnız ingilis əlifbası ilə, kiçik hərflə yazılır: ad. soyad (məsələn: orkhan. hasanov).';

  @override
  String get failureRosterDuplicateExternalId =>
      'Bu əməkdaş kodu artıq başqa əməkdaşa verilib.';

  @override
  String get failureRosterEmployeeNotFound => 'Əməkdaş tapılmadı.';

  @override
  String get failureRunNotFound => 'Hesablama tapılmadı.';

  @override
  String get failureRunNotDraft =>
      'Bu hesablama artıq yekunlaşdırılıb və dəyişdirilə bilməz.';

  @override
  String get failureRunVersionConflict =>
      'Bu tarix üçün həmin versiya artıq mövcuddur.';

  @override
  String get failureRunCorrectionReasonRequired =>
      'Düzəliş edilmiş versiya üçün səbəb yazılmalıdır.';

  @override
  String get failureRunInvalidSupersedes =>
      'Düzəliş yalnız həmin tarixin son yekun versiyasına edilə bilər.';

  @override
  String get failureRunRankingNotExportable =>
      'Reytinq ixraca hazır deyil: yoxlamalar tamamlanmayıb.';

  @override
  String get failureRunRankingMismatch =>
      'Reytinq məlumatları hesablama ilə uyğun gəlmir.';

  @override
  String get failureRunDecisionMissing =>
      'Təsdiq edilən hər problem üçün qərar və səbəb qeyd olunmalıdır.';

  @override
  String get failureProfileNotFound => 'Fayl profili tapılmadı.';

  @override
  String get failureProfileNoActive => 'Aktiv fayl profili yoxdur.';

  @override
  String get failureProfileEmptyName => 'Profil adı boş ola bilməz.';

  @override
  String get failureProfileInvalidConfig =>
      'Fayl profilinin ayarları düzgün deyil.';

  @override
  String get failureSettingsUnknownKey => 'Naməlum ayar.';

  @override
  String get failureSettingsInvalidValue => 'Ayarın dəyəri düzgün deyil.';

  @override
  String get failureBackupFailed => 'Ehtiyat nüsxə yaradıla bilmədi.';

  @override
  String get failureBackupSecondaryCopy =>
      'Əsas ehtiyat nüsxə hazırdır, lakin ikinci qovluğa köçürülə bilmədi.';

  @override
  String get failureBackupInvalid =>
      'Ehtiyat nüsxə faylı zədələnib və ya yoxlamadan keçmədi.';

  @override
  String get failureBackupRestoreFailed =>
      'Bərpa alınmadı. Verilənlər bazası əvvəlki vəziyyətinə qaytarıldı.';

  @override
  String failureBackupRestoreSafetyCopyKept(String file) {
    return 'Bərpa alınmadı və əvvəlki vəziyyət avtomatik qaytarıla bilmədi. Təhlükəsizlik nüsxəsi saxlanılıb: $file';
  }

  @override
  String get failureExportNotExportable =>
      'Reytinq ixrac edilə bilməz: yoxlamalar və ya cəmlər uyğun gəlmir.';

  @override
  String get failureExportInvalidInput => 'İxrac parametrləri düzgün deyil.';

  @override
  String get failureExportInvalidLabels =>
      'Fayl üçün vərəq və ya sütun adları düzgün deyil.';

  @override
  String get failureExportOutputDirMissing =>
      'Seçilmiş ixrac qovluğu mövcud deyil.';

  @override
  String get failureExportWriteFailed => 'Nəticə faylı yazıla bilmədi.';

  @override
  String get failureExportRoundTripMismatch =>
      'Yazılmış fayl yoxlamadan keçmədi və silindi. Heç bir fayl saxlanılmadı.';

  @override
  String get failureExportRenameFailed =>
      'Yoxlanılmış fayl son adı ilə saxlanıla bilmədi.';

  @override
  String get failureFileNotXlsx => 'Yalnız .xlsx faylları qəbul olunur.';

  @override
  String get failureFileEmpty => 'Fayl boşdur.';

  @override
  String get failureFileTooLarge => 'Fayl çox böyükdür.';

  @override
  String get failureFilePasswordOrLegacy =>
      'Fayl parolla qorunub və ya köhnə Excel formatındadır.';

  @override
  String get failureFileCorrupt =>
      'Fayl zədələnib və ya düzgün .xlsx faylı deyil.';

  @override
  String get failureFileOversized =>
      'Faylın daxili həcmi icazə veriləndən böyükdür.';

  @override
  String get failureFileMacro => 'Makros olan fayllar qəbul olunmur.';

  @override
  String get failureFileExternalLinks =>
      'Xarici keçidləri olan fayllar qəbul olunmur.';

  @override
  String get failureFileTimeout =>
      'Faylın yoxlanması çox uzun çəkdi və dayandırıldı.';

  @override
  String get failureFileInspectionFailed => 'Fayl yoxlanıla bilmədi.';

  @override
  String get failureFileStagingFailed =>
      'Faylın təhlükəsiz surəti çıxarıla bilmədi.';

  @override
  String get failureFileMissing => 'Fayl tapılmadı.';

  @override
  String get failureFileHashMismatch => 'Faylın surəti əslinə uyğun gəlmir.';

  @override
  String get failureFileTooManyRows => 'Faylda icazə veriləndən çox sətir var.';

  @override
  String get failureFileReadFailed =>
      'Faylı oxumaq alınmadı. Faylı yenidən seçin.';

  @override
  String get failureLayoutSheetNotFound =>
      'Format tanınmadı: profildə göstərilən vərəq faylda yoxdur.';

  @override
  String get failureLayoutNoVisibleSheet =>
      'Format tanınmadı: faylda görünən vərəq yoxdur.';

  @override
  String get failureLayoutRequiredColumns =>
      'Format tanınmadı: tələb olunan sütunlar tapılmadı.';

  @override
  String get failureLayoutAmbiguousColumn =>
      'Format tanınmadı: sütunlardan biri birdən çox başlığa uyğun gəlir.';

  @override
  String get exportRatingSheetName => 'Reytinq';

  @override
  String get exportCheckSheetName => 'Yoxlama';

  @override
  String get exportTitle => 'Günlük satış reytinqi';

  @override
  String get exportDateLabel => 'Tarix';

  @override
  String get exportColRank => 'Sıra';

  @override
  String get exportColEmployee => 'Əməkdaş';

  @override
  String get exportColSalesCount => 'Satış sayı';

  @override
  String get exportColAmount => 'Məbləğ';

  @override
  String get exportTotalLabel => 'Cəmi';

  @override
  String get exportCheckMetricHeader => 'Göstərici';

  @override
  String get exportCheckValueHeader => 'Dəyər';

  @override
  String get exportCheckRunDate => 'Tarix';

  @override
  String get exportCheckRunVersion => 'Versiya';

  @override
  String get exportCheckRowsRead => 'Oxunan sətirlər';

  @override
  String get exportCheckApproved => 'Təsdiqlənmiş sətirlər';

  @override
  String get exportCheckExcludedStatus => 'Statusa görə çıxarılan sətirlər';

  @override
  String get exportCheckExcludedDate => 'Tarixə görə çıxarılan sətirlər';

  @override
  String get exportCheckExcludedUser => 'İstifadəçinin çıxardığı sətirlər';

  @override
  String get exportCheckBlank => 'Boş sətirlər';

  @override
  String get exportCheckRejected => 'Rədd edilən sətirlər';

  @override
  String get exportCheckTotalRows => 'Cəmi sətirləri';

  @override
  String get exportCheckGrandTotal => 'Ümumi məbləğ';

  @override
  String get exportCheckUserExcludedAmount => 'İstifadəçinin çıxardığı məbləğ';

  @override
  String get exportCheckSourceSha256 => 'Mənbə faylın SHA-256 kodu';

  @override
  String get exportCheckStatusBreakdown => 'Statusa görə bölgü';

  @override
  String get exportCheckNotes => 'Təsdiq qeydləri';

  @override
  String get exportFileNamePrefix => 'Reytinq';

  @override
  String get failureMappingRequiredMissing =>
      'Mütləq sütunların hamısı üçün başlıq seçin: əməkdaş adı, məbləğ və tarix.';

  @override
  String get failureMappingDuplicateHeader =>
      'Eyni başlıq iki sütun üçün seçilə bilməz.';

  @override
  String get failureImportDateNotInFile => 'Seçilən tarix faylda yoxdur.';

  @override
  String get failureImportInvalidSettings =>
      'Ayarlar və fayl profili bir-birinə uyğun gəlmir.';

  @override
  String get ratingDropHint => 'Faylı bura sürüşdürüb buraxın';

  @override
  String get ratingOr => 'və ya';

  @override
  String get ratingPickFile => 'Fayl seç';

  @override
  String get ratingFormatHint =>
      'Yalnız .xlsx · fayl bu kompüterdən kənara çıxmır';

  @override
  String get ratingDropInvalid =>
      'Bir dəfəyə yalnız bir .xlsx faylı əlavə edin.';

  @override
  String get ratingNoFinalYet => 'Hələ yekunlaşdırılmış reytinq yoxdur.';

  @override
  String ratingLastWork(String date) {
    return 'Son iş: $date';
  }

  @override
  String get statusApproved => 'Təsdiqlənib';

  @override
  String get statusNotApproved => 'Təsdiqlənməyib';

  @override
  String get previewTitle => 'Bu düzgün fayldır?';

  @override
  String previewDate(String date) {
    return 'Tarix: $date';
  }

  @override
  String previewRows(int count) {
    return '$count sətir';
  }

  @override
  String previewFound(String columns) {
    return 'Tapıldı: $columns';
  }

  @override
  String previewHidden(int count) {
    return '+$count gizlədilib';
  }

  @override
  String get previewWrongFile => 'Yanlış fayl';

  @override
  String get previewContinue => 'Düzgün fayl — davam et';

  @override
  String get loadingReadFile => 'Fayl oxunur';

  @override
  String get loadingMatchNames => 'Adlar uyğunlaşdırılır';

  @override
  String get loadingCheckTotals => 'Cəmlər yoxlanılır';

  @override
  String get resultFileLabel => 'Yekun faylın adı';

  @override
  String resultFileName(String name) {
    return '$name.xlsx';
  }

  @override
  String get resultExtension => '.xlsx';

  @override
  String get resultRename => 'Adı dəyiş';

  @override
  String get resultRenameSave => 'Adı saxla';

  @override
  String resultSummary(int count, String total) {
    return '$count işçi · Cəmi $total';
  }

  @override
  String get resultNotComputed =>
      'Reytinq bloklayan xətalar həll olunandan sonra hesablanacaq';

  @override
  String resultBlockingCount(int count) {
    return '$count';
  }

  @override
  String resultWarnCount(int count) {
    return '$count';
  }

  @override
  String get resultOpenExcel => 'Excel-də aç (yalnız oxu)';

  @override
  String get resultEditExcel => 'Excel-də redaktə et';

  @override
  String get resultShareLocked => 'Paylaş · yoxlamadan sonra aktiv olur';

  @override
  String get reviewTitle => 'Sürətli yoxlama';

  @override
  String reviewHeading(String date) {
    return 'Sürətli yoxlama · $date';
  }

  @override
  String get reviewBack => 'Geri';

  @override
  String get failureImportStagedCopyChanged =>
      'Fayl önizləmədən sonra dəyişib. Təhlükəsizlik üçün yoxlama dayandırıldı. Faylı yenidən seçin.';

  @override
  String get ratingChecking => 'Fayl yoxlanılır…';

  @override
  String ratingCheckingDetail(String fileName) {
    return '$fileName oxunur. Bu bir neçə saniyə çəkə bilər.';
  }

  @override
  String ratingFileLabel(String fileName) {
    return 'Fayl: $fileName';
  }

  @override
  String get ratingFailedTitle => 'Fayl qəbul edilmədi';

  @override
  String get ratingChooseAnother => 'Başqa fayl seç';

  @override
  String get ratingDateTitle => 'Tarixi seçin';

  @override
  String get ratingDatePrompt =>
      'Faylda bir neçə tarix var. Reytinq hansı gün üçün hesablansın?';

  @override
  String get ratingLayoutTitle => 'Format tanınmadı';

  @override
  String get ratingLayoutBody =>
      'Fayldakı başlıqlar fayl profilinə uyğun gəlmir. Proqram sütunları təxmin etmir: uyğun başlıqları özünüz seçin.';

  @override
  String ratingLayoutSheet(String sheet) {
    return 'Vərəq: $sheet';
  }

  @override
  String get ratingLayoutFoundHeaders => 'Faylda tapılan başlıqlar';

  @override
  String get ratingLayoutExpected => 'Gözlənilən sütunlar';

  @override
  String ratingLayoutRow(int row) {
    return 'Sətir $row';
  }

  @override
  String ratingLayoutMissing(String columns) {
    return 'Tapılmadı: $columns';
  }

  @override
  String ratingLayoutAmbiguous(String columns) {
    return 'Birdən çox başlığa uyğun gəlir: $columns';
  }

  @override
  String get ratingMapColumns => 'Sütunları uyğunlaşdır';

  @override
  String get columnEmployeeName => 'İşçi';

  @override
  String get columnAmount => 'Məbləğ';

  @override
  String get columnDate => 'Tarix';

  @override
  String get columnStatus => 'Status';

  @override
  String get columnEmployeeId => 'Əməkdaş ID';

  @override
  String get columnSaleId => 'Satış ID';

  @override
  String columnRequiredSuffix(String column) {
    return '$column (mütləq)';
  }

  @override
  String columnOptionalSuffix(String column) {
    return '$column (istəyə bağlı)';
  }

  @override
  String get columnNone => 'Yoxdur';

  @override
  String columnHeaderOption(String header, String column, int row) {
    return '$header ($column sütunu, sətir $row)';
  }

  @override
  String get mappingHint =>
      'Hər sütun üçün fayldakı uyğun başlığı seçin. Seçiminiz fayl profilinin yeni versiyası kimi saxlanılacaq və fayl yenidən yoxlanılacaq.';

  @override
  String get mappingSave => 'Yadda saxla və yenidən yoxla';

  @override
  String get missingStatusTitle => 'Status sütunu tapılmadı';

  @override
  String get missingStatusBody =>
      'Faylda status sütunu yoxdur. Təsdiq etsəniz, seçilmiş tarixin bütün sətirləri təsdiqlənmiş satış sayılacaq.';

  @override
  String get reasonLabel => 'Səbəb (mütləq)';

  @override
  String get reasonRequired => 'Səbəb yazılmalıdır.';

  @override
  String get stageBlocked => 'Bloklanıb: problemlər həll edilməlidir';

  @override
  String get stageNeedsConfirmation => 'Təsdiq tələb olunur';

  @override
  String get stageReady => 'İxraca hazırdır';

  @override
  String ratingIssueCounts(int blocking, int confirm, int info) {
    return 'Bloklayan: $blocking, təsdiq tələb edən: $confirm, məlumat: $info';
  }

  @override
  String ratingDraftSaved(String date) {
    return 'Qaralama yadda saxlanıldı: $date.';
  }

  @override
  String ratingRunDate(String date) {
    return 'Reytinq tarixi: $date';
  }

  @override
  String get ratingNoRunDate => 'Reytinq tarixi müəyyən edilmədi.';

  @override
  String ratingExistingFinal(String date, int version) {
    return '$date üçün artıq yekun reytinq var (versiya $version). Yeni hesablama düzəliş edilmiş versiya kimi saxlanılacaq.';
  }

  @override
  String get ratingNewFile => 'Yeni fayl';

  @override
  String get failureImportNothingToConfirm =>
      'Təsdiq ediləcək problem qalmayıb.';
}
