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
  String get employeesLoading => 'Əməkdaş siyahısı yüklənir…';

  @override
  String get actionClose => 'Bağla';

  @override
  String get actionCancel => 'Ləğv et';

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
  String ratingExistingFinal(String date, int version) {
    return '$date üçün artıq yekun reytinq var (versiya $version). Yeni hesablama düzəliş edilmiş versiya kimi saxlanılacaq.';
  }

  @override
  String get ratingNewFile => 'Yeni fayl';

  @override
  String get failureImportNothingToConfirm =>
      'Təsdiq ediləcək problem qalmayıb.';

  @override
  String get failureImportNotExcludable =>
      'Bu sətri reytinqdən çıxarmaq olmur.';

  @override
  String get failureImportStatusNotAddable =>
      'Bu status siyahıya əlavə edilə bilmir.';

  @override
  String get failureAuditWrite =>
      'Qərar jurnala yazıla bilmədi, ona görə tətbiq olunmadı. Yenidən cəhd edin.';

  @override
  String get issuesIntro => 'Müqayisədən əvvəl bu məsələlər həll olunmalıdır.';

  @override
  String issuesBlockingHeading(int count) {
    return 'Bloklayan problemlər ($count)';
  }

  @override
  String issuesConfirmHeading(int count) {
    return 'Təsdiq tələb edənlər ($count)';
  }

  @override
  String issueLocation(String sheet, int row) {
    return 'Səhifə: $sheet · Sətir: $row';
  }

  @override
  String issueLocationColumn(String sheet, int row, String column) {
    return 'Səhifə: $sheet · Sətir: $row · Sütun: $column';
  }

  @override
  String issueDetailName(String name) {
    return 'Ad: $name';
  }

  @override
  String issueDetailAmount(String amount) {
    return 'Məbləğ: $amount';
  }

  @override
  String issueDetailStatus(String status, int count) {
    return 'Status: “$status” · $count sətir';
  }

  @override
  String issueDetailBlankStatus(int count) {
    return 'Status boşdur · $count sətir';
  }

  @override
  String get issueFixFile => 'Faylı düzəldib yenidən yükləyin.';

  @override
  String get issueExcludeHint => 'Sətri çıxarmaqla davam etmək olar.';

  @override
  String get issueActionConfirm => 'Təsdiqlə';

  @override
  String get issueActionExclude => 'Sətri çıxar';

  @override
  String get issueActionAddApproved => 'Təsdiqlənmiş statuslara əlavə et';

  @override
  String get issueActionAddExcluded => 'Xaric edilən statuslara əlavə et';

  @override
  String get sureTitle => 'Əminsiniz?';

  @override
  String get sureContinue => 'Bəli, davam et';

  @override
  String sureConfirmBody(String title) {
    return '“$title” təsdiqlənəcək və yoxlama davam edəcək. Davam edilsin?';
  }

  @override
  String sureExcludeBody(int row) {
    return 'Sətir $row reytinqdən çıxarılacaq. Davam edilsin?';
  }

  @override
  String sureAddApprovedBody(String status, int count) {
    return '“$status” statusu ($count sətir) təsdiqlənmiş statuslara əlavə olunacaq. Davam edilsin?';
  }

  @override
  String sureAddExcludedBody(String status, int count) {
    return '“$status” statusu ($count sətir) xaric edilən statuslara əlavə olunacaq. Davam edilsin?';
  }

  @override
  String get issueUnreadableFile => 'Fayl oxuna bilmədi';

  @override
  String get issueMissingRequiredColumn => 'Vacib sütun tapılmadı';

  @override
  String get issueMissingDateSelection => 'Tarix seçilməyib';

  @override
  String get issueMultipleDatesPresent => 'Faylda bir neçə tarix var';

  @override
  String get issueUnparseableAmount => 'Məbləğ oxuna bilmədi';

  @override
  String get issueUnparseableDate => 'Tarix oxuna bilmədi';

  @override
  String get issueUncachedFormula => 'Düsturun hesablanmış dəyəri yoxdur';

  @override
  String get issueInvalidRowStructure => 'Sətrin quruluşu oxuna bilmir';

  @override
  String get issueMissingEmployeeName => 'İşçinin adı boşdur';

  @override
  String get issueEmployeeNameTooLong => 'İşçinin adı çox uzundur';

  @override
  String get issueUnresolvedEmployee => 'Ad işçi siyahısında tapılmadı';

  @override
  String get issueAmbiguousEmployeeMatch => 'Ad bir neçə işçiyə uyğun gəlir';

  @override
  String get issueRepeatedSaleId => 'Satış nömrəsi təkrarlanır';

  @override
  String get issueReconciliationMismatch =>
      'Yoxlama hesablamaları uyğun gəlmir';

  @override
  String get issueTotalRowMismatch =>
      'Faylın “Cəmi” sətri detallarla uyğun gəlmir';

  @override
  String get issueUnknownStatus => 'Naməlum status';

  @override
  String get issueNoRowsForSelectedDate => 'Seçilmiş tarix üçün sətir yoxdur';

  @override
  String get issueNegativeEmployeeTotal => 'İşçinin cəmi mənfidir';

  @override
  String get issueNegativeAmount => 'Mənfi məbləğ';

  @override
  String get issueZeroAmount => 'Sıfır məbləğ';

  @override
  String get issueOverRowCeiling => 'Məbləğ icazə verilən həddən böyükdür';

  @override
  String get issuePossibleDuplicateRow => 'Təkrar sətir ola bilər';

  @override
  String get issueHiddenStructure =>
      'Faylda gizlədilmiş sətir, sütun və ya səhifə var';

  @override
  String get issueActiveFilterOrMergedCells =>
      'Faylda filtr və ya birləşdirilmiş xanalar var';

  @override
  String get issueEmptyDataFile => 'Faylda məlumat sətri yoxdur';

  @override
  String get issueMissingStatusColumn => 'Status sütunu tapılmadı';

  @override
  String get issueNoApprovedRows =>
      'Seçilmiş tarixdə təsdiqlənmiş satış yoxdur';

  @override
  String get issueInactiveEmployeeWithSales =>
      'Aktiv olmayan işçinin satışı var';

  @override
  String get issueUserExcludedRow => 'Sətir istifadəçi tərəfindən çıxarılıb';

  @override
  String get issueExcludedByStatus => 'Statusa görə çıxarılan sətirlər';

  @override
  String get issueExcludedByDate => 'Başqa tarixli sətirlər';

  @override
  String get issueBlankRowsIgnored => 'Boş sətirlər';

  @override
  String get issueTotalRowsExcluded => 'Cəmi sətirləri';

  @override
  String reviewProgress(int done, int total) {
    return '$done / $total yoxlanılıb';
  }

  @override
  String reviewAllowedPill(int count) {
    return '$count icazəli';
  }

  @override
  String reviewApproveAll(int count) {
    return 'Hamısını təsdiqlə ($count)';
  }

  @override
  String get reviewDiff => 'Fərq ';

  @override
  String reviewPosition(int position, int total) {
    return '$position / $total';
  }

  @override
  String get reviewNoDiff => 'Fərq yoxdur';

  @override
  String get reasonRed => 'Rəqəm uyğunsuzluğu';

  @override
  String get reasonAllowedRed => 'Rəqəm uyğunsuzluğu · icazə verilib';

  @override
  String get reasonNoSales => 'Satış yoxdur';

  @override
  String get reasonOtherDate => 'Digər tarix';

  @override
  String get reviewApprove => 'Təsdiqlə';

  @override
  String get reviewAllow => 'İcazə ver';

  @override
  String get reviewApproveGroup => 'Qrupu təsdiqlə Ctrl';

  @override
  String get reviewRevoke => 'İcazəni ləğv et';

  @override
  String get reviewPrevious => 'Əvvəlki fərq';

  @override
  String get reviewNext => 'Növbəti fərq';

  @override
  String get reviewTagOriginal => 'Orijinal · yalnız oxu';

  @override
  String get reviewTagFinal => 'Yekun · redaktə olunur';

  @override
  String get reviewColRank => 'Sıra';

  @override
  String get reviewColTotal => 'Cəmi';

  @override
  String get reviewFooterExpected => 'Cəmi (təsdiqlənmiş satışlar)';

  @override
  String get reviewFooterShown => 'Cəmi';

  @override
  String get reviewAllowedRowPill => 'İCAZƏ VERİLİB';

  @override
  String get reviewNotInOriginal => 'Orijinalda yoxdur ∅';

  @override
  String get dialogAllowTitle => 'Qırmızı sətrə icazə verilsin?';

  @override
  String dialogAllowBody(
    String name,
    String expected,
    String shown,
    String diff,
  ) {
    return '$name: orijinal fayl $expected, yekun fayl $shown, fərq $diff. Rəqəmlər uyğun gəlmir. Əmin deyilsinizsə, əvvəlcə F2 ilə düzəldin.';
  }

  @override
  String get dialogAllowYes => 'Bəli, icazə verirəm';

  @override
  String get reviewToastAllowed => 'Qırmızı sətrə icazə verildi';

  @override
  String get reviewToastEdited => 'Xana dəyişdirildi — yoxlama yeniləndi';

  @override
  String get reviewToastFinished => 'Yoxlama tamamlandı';

  @override
  String get reviewKeyEnter => 'Enter';

  @override
  String get reviewKeyEnterHint => 'Təsdiqlə';

  @override
  String get reviewKeyCtrlEnter => 'Ctrl+Enter';

  @override
  String get reviewKeyCtrlEnterHint => 'Qrupu təsdiqlə';

  @override
  String get reviewKeyArrows => '↑ ↓';

  @override
  String get reviewKeyArrowsHint => 'Fərqlər arasında';

  @override
  String get reviewKeyF2 => 'F2';

  @override
  String get reviewKeyF2Hint => 'Xananı redaktə et';

  @override
  String get reviewKeyUndo => 'Ctrl+Z';

  @override
  String get reviewKeyUndoHint => 'Geri al';

  @override
  String get reviewKeySpace => 'Space';

  @override
  String get reviewKeySpaceHint => 'Mərkəzə qaytar';

  @override
  String reviewStatusRed(int count) {
    return 'Həll olunmamış $count qırmızı sətir var — F2 ilə düzəldin və ya icazə verin';
  }

  @override
  String reviewStatusWarn(int count) {
    return '$count sətir gözləyir';
  }

  @override
  String reviewStatusAllowed(int count) {
    return '$count icazəli qırmızı sətir';
  }

  @override
  String get reviewStatusDone => 'Hamısı yoxlanılıb';

  @override
  String get reviewFinish => 'Bitir';

  @override
  String get dialogFinishTitle => 'İcazə verilmiş qırmızı sətirlər var';

  @override
  String get dialogFinishBody =>
      'Aşağıdakı sətirlərdə rəqəmlər uyğun gəlmir, amma sizin icazənizlə davam edir:';

  @override
  String dialogFinishLine(String name, String expected, String shown) {
    return '• $name: $expected → $shown';
  }

  @override
  String get dialogFinishBack => 'Geri qayıt';

  @override
  String get dialogFinishContinue => 'Davam et';

  @override
  String get resultViewReview => 'Yoxlamaya bax';

  @override
  String resultAllowedPill(int count) {
    return '$count icazəli qırmızı sətir';
  }

  @override
  String get failureImportNoCorrectionNeeded =>
      'Düzəliş edilmiş versiyanı təsdiqləməyə ehtiyac yoxdur.';

  @override
  String get failureImportCorrectionTargetMissing =>
      'Bu tarixin yekun reytinqi tapılmadı. Düzəliş edilmiş versiya yaradıla bilməz.';

  @override
  String get correctionTitle => 'Bu tarix üçün yekun reytinq var';

  @override
  String correctionBody(String date, int version, int next) {
    return '$date üçün yekun reytinq (versiya $version) artıq təsdiqlənib və dəyişdirilə bilməz. Davam etsəniz, düzəliş edilmiş versiya (v$next) yaradılacaq, köhnə versiya olduğu kimi qalacaq. Davam edilsin?';
  }

  @override
  String correctionCreate(int next) {
    return 'Düzəliş edilmiş versiya yarat (v$next)';
  }

  @override
  String get correctionCancel => 'İmtina et';

  @override
  String get correctionToast => 'Düzəliş edilmiş versiya yaradıldı';

  @override
  String resultCorrectionPill(int next) {
    return 'v$next — Düzəliş';
  }

  @override
  String get summaryTitle => 'Nəzarət xülasəsi';

  @override
  String get summaryIntro => 'Təsdiqləməzdən əvvəl rəqəmləri yoxlayın.';

  @override
  String summaryDate(String date, int version) {
    return 'Tarix: $date · versiya $version';
  }

  @override
  String summaryRowsRead(int count) {
    return 'Oxunan sətirlər: $count';
  }

  @override
  String summaryApproved(int count) {
    return 'Təsdiqlənmiş sətirlər: $count';
  }

  @override
  String summaryExcludedStatus(int count) {
    return 'Statusa görə çıxarılan: $count';
  }

  @override
  String summaryStatusLine(String status, int count) {
    return '$status: $count';
  }

  @override
  String summaryExcludedDate(int count) {
    return 'Başqa tarixli sətirlər: $count';
  }

  @override
  String summaryBlank(int count) {
    return 'Boş sətirlər: $count';
  }

  @override
  String summaryUserExcluded(int count) {
    return 'Sizin çıxardığınız sətirlər: $count';
  }

  @override
  String summaryRejected(int count) {
    return 'Rədd edilən sətirlər: $count';
  }

  @override
  String get summaryRowsBalanced => 'Sətir hesabı uyğundur';

  @override
  String get summaryRowsUnbalanced => 'Sətir hesabı uyğun gəlmir';

  @override
  String summaryMoney(String approved, String ranking, String excluded) {
    return 'Təsdiqlənmiş məbləğ $approved = reytinq cəmi $ranking + çıxarılan $excluded';
  }

  @override
  String get summaryMoneyUnbalanced => 'Məbləğ hesabı uyğun gəlmir';

  @override
  String summaryFileTotalMatched(String total) {
    return 'Faylın cəm sətri uyğundur: $total';
  }

  @override
  String summaryFileTotalMismatch(String total) {
    return 'Faylın cəm sətri uyğun gəlmir: $total';
  }

  @override
  String get summaryFileTotalAbsent => 'Faylda cəm sətri yoxdur';

  @override
  String get summaryDualPath => 'İkiqat hesablama uyğundur';

  @override
  String get summaryDualPathFailed => 'İkiqat hesablama uyğun gəlmir';

  @override
  String get summaryInvariants => 'Reytinq qaydaları yoxlanıldı';

  @override
  String get summaryInvariantsFailed => 'Reytinq qaydaları pozulub';

  @override
  String summaryShownTotal(String total) {
    return 'Yekun fayldakı cəm (icazəli qırmızı sətirlərlə): $total';
  }

  @override
  String summarySource(String hash) {
    return 'Mənbə faylın SHA-256: $hash…';
  }

  @override
  String get summaryConfirm => 'Təsdiqlə';

  @override
  String get failureExportFileMismatch =>
      'Yekun fayl gözlənilən məzmunla uyğun gəlmir. Təsdiq dayandırıldı.';

  @override
  String get failureFlowNotReady =>
      'Gün hələ təsdiqə hazır deyil. Əvvəlcə bütün xətaları həll edin.';

  @override
  String get failureFlowCorrectionPending =>
      'Əvvəlcə düzəliş edilmiş versiyanı təsdiqləyin.';

  @override
  String get failureFlowDraftMissing =>
      'Qaralama iş tapılmadı. Faylı yenidən seçin.';

  @override
  String get failureFlowOutputChanged =>
      'Yekun fayl yazıldıqdan sonra dəyişib və ya silinib. Təsdiq dayandırıldı.';

  @override
  String get failureFlowArchiveMismatch =>
      'Arxiv nüsxəsi faylın özü ilə uyğun gəlmir. Təsdiq dayandırıldı.';

  @override
  String get resultFileReady => 'Yekun fayl hazırdır';

  @override
  String get resultFileWriting => 'Yekun fayl yazılır…';

  @override
  String resultFileWriteFailed(String reason) {
    return 'Yekun fayl yazılmadı: $reason';
  }

  @override
  String get resultRetryWrite => 'Yenidən yaz';

  @override
  String get resultBackupWarning =>
      'Fayl təsdiqləndi, amma ehtiyat nüsxə alınmadı. Proqram növbəti açılışda yenidən cəhd edəcək.';

  @override
  String get reviewApproving => 'Fayl təsdiqlənir…';

  @override
  String get toastFileApproved => 'Fayl təsdiqləndi — indi paylaşmaq olar';

  @override
  String get exportNoteConfirmed => 'İstifadəçi təsdiqlədi';

  @override
  String get exportNoteExcluded => 'Sətir istifadəçi tərəfindən çıxarıldı';

  @override
  String get recoveryTitle => 'Əvvəlki iş tamamlanmayıb';

  @override
  String recoveryBody(String dates) {
    return 'Təsdiqlənməmiş iş bağlandı: $dates. Faylı yenidən seçin.';
  }

  @override
  String recoveryRemoved(String files) {
    return 'Silinən qaralama fayllar: $files';
  }

  @override
  String recoveryKept(String files) {
    return 'Dəyişdirilmiş fayllar yerində saxlanıldı: $files';
  }

  @override
  String get recoveryFailed =>
      'Bərpa tamamlanmadı. Proqram növbəti açılışda yenidən cəhd edəcək.';

  @override
  String get recoveryOk => 'Aydındır';

  @override
  String get failureEditedUnreadable =>
      'Excel-də dəyişdirilmiş faylı oxumaq olmur. Faylı Excel-də yadda saxlayıb bağlayın və yenidən cəhd edin.';

  @override
  String get failureEditedTimeout =>
      'Dəyişdirilmiş faylın oxunması çox uzun çəkdi. Yenidən cəhd edin.';

  @override
  String get failureEditedSheetMissing =>
      'Faylda reytinq vərəqi tapılmadı. Vərəqin adını dəyişməyin.';

  @override
  String failureEditedNameChanged(String cell) {
    return '$cell xanasında işçi adı dəyişib və ya sətir əlavə edilib, ya da silinib. Adlara və sətirlərə toxunmayın, yalnız məbləğləri dəyişin.';
  }

  @override
  String failureEditedNameRepeated(String cell) {
    return '$cell xanasındakı işçi adı faylda ikinci dəfə yazılıb.';
  }

  @override
  String failureEditedAmountNotNumber(String cell) {
    return '$cell xanasında məbləğ boşdur və ya rəqəm deyil.';
  }

  @override
  String failureEditedAmountNegative(String cell) {
    return '$cell xanasında məbləğ mənfidir.';
  }

  @override
  String failureEditedAmountInvalid(String cell) {
    return '$cell xanasında məbləğ düzgün deyil (vergüldən sonra ən çoxu 2 rəqəm).';
  }

  @override
  String get failureShareLaunch => 'Lazımi proqramı açmaq olmadı.';

  @override
  String get failureShareAction =>
      'Əməliyyat alınmadı. Excel-in quraşdırıldığını və faylın yerində olduğunu yoxlayın.';

  @override
  String get resultShare => 'Paylaş';

  @override
  String get shareReveal => 'Qovluqda göstər';

  @override
  String get shareCopyFile => 'Faylı kopyala';

  @override
  String get shareEmail => 'E-poçt qaralaması';

  @override
  String get toastOpenReadOnly => 'Excel-də açılır (yalnız oxu)...';

  @override
  String get toastOpenEdit => 'Excel-də redaktə rejimində açılır...';

  @override
  String get toastRevealed => 'Qovluqda göstərilir';

  @override
  String get toastFileCopied => 'Fayl kopyalandı — WhatsApp-a yapışdırın';

  @override
  String get toastEmailDraft =>
      'E-poçt qaralaması açılır — faylı Ctrl+V ilə əlavə edin';

  @override
  String toastFileReread(int count) {
    return 'Excel-dəki dəyişikliklər oxundu: $count məbləğ fərqlidir';
  }

  @override
  String emailSubject(String date) {
    return 'Gündəlik satış reytinqi — $date';
  }

  @override
  String emailBody(String date, String file) {
    return 'Salam,\n\n$date tarixli gündəlik satış reytinqi əlavədədir ($file).\n\nHörmətlə';
  }

  @override
  String get employeesSearchHint => 'Ada görə axtar';

  @override
  String employeesActiveCount(int count) {
    return '$count aktiv';
  }

  @override
  String get employeesInfo =>
      'Siyahı başqa mənbədən gəlir və buradan dəyişdirilmir. Adlar yalnız ingilis əlifbası ilə, kiçik hərflə yazılır: ad. soyad (məsələn: orkhan. hasanov).';

  @override
  String get employeesColNumber => '№';

  @override
  String get employeesColName => 'Ad (yekun faylda görünən)';

  @override
  String get employeesColStatus => 'Status';

  @override
  String get employeesStatusActive => 'Aktiv';

  @override
  String get employeesEmpty => 'Siyahıda hələ aktiv işçi yoxdur.';

  @override
  String get gridNoResults => 'Nəticə tapılmadı';

  @override
  String get historyLoading => 'Tarixçə yüklənir…';

  @override
  String get historyEmpty => 'Hələ təsdiqlənmiş reytinq yoxdur.';

  @override
  String get historyOnlyDifferences => 'Yalnız fərqi olanlar';

  @override
  String get historyOnlyAllowedRed => 'Yalnız icazəli qırmızı';

  @override
  String get historyDateHint => 'məs. 2026-11';

  @override
  String get historyColDate => 'Tarix';

  @override
  String get historyColFile => 'Fayl';

  @override
  String get historyColTotal => 'Cəmi';

  @override
  String get historyColWarn => 'Fərq';

  @override
  String get historyColFixed => 'Düzəldilib';

  @override
  String get historyColAllowed => 'İcazəli';

  @override
  String get historyColStatus => 'Status';

  @override
  String get historyColOpen => '';

  @override
  String get historyStatusAll => 'Hamısı';

  @override
  String get historyStatusApproved => 'Təsdiqlənib';

  @override
  String get historyStatusWithNotes => 'Qeydlərlə təsdiqlənib';

  @override
  String get historyStatusAllowedRed => 'İcazəli qırmızı ilə';

  @override
  String get historyStatusCorrection => 'Düzəliş (v2)';

  @override
  String historyStatusCorrectionVersion(int version) {
    return 'Düzəliş (v$version)';
  }

  @override
  String get historyNoCount => '—';

  @override
  String get historyOpen => 'Faylı yalnız oxu rejimində aç';

  @override
  String get failureImportCorrectionDateMismatch =>
      'Bu fayl düzəliş üçün seçilmiş tarixə aid deyil. Həmin tarixin faylını seçin.';

  @override
  String get failureImportCorrectionTargetChanged =>
      'Bu tarix üçün artıq daha yeni yekun versiya var. Düzəlişi Tarixçədən yenidən başladın.';

  @override
  String get historyVerify => 'Bütövlüyü yoxla';

  @override
  String get historyVerifying => 'Yoxlanılır…';

  @override
  String get historyCorrection => 'Düzəliş edilmiş versiya yarat';

  @override
  String get historyCorrectionHint =>
      'Cədvəldən tarixin son yekun versiyasını seçin';

  @override
  String get historyCorrectionBusy =>
      'Bugün səhifəsində fayl hələ işlənir. Bir az sonra yenidən cəhd edin.';

  @override
  String get historyCorrectionCloseBody =>
      'Bugün səhifəsindəki açıq fayl bağlanacaq və təsdiqlənməmiş qaralama silinəcək. Davam edilsin?';

  @override
  String correctionBanner(String date, int version, int next) {
    return 'Düzəliş rejimi: $date üçün v$next hazırlanır. Yalnız bu tarixin faylını seçin. v$version dəyişmədən qalır.';
  }

  @override
  String get correctionBannerCancel => 'Düzəliş rejimindən çıx';

  @override
  String get integrityTitlePassed =>
      'Bütövlük yoxlanıldı: hər şey qaydasındadır';

  @override
  String get integrityTitleFailed => 'Bütövlük yoxlanışı: problem tapıldı';

  @override
  String get integrityBody =>
      'Verilənlər bazası, audit jurnalı və arxiv faylları yenidən yoxlanıldı. Heç nə dəyişdirilmədi.';

  @override
  String get integrityDatabaseOk => 'Verilənlər bazası: qaydasındadır';

  @override
  String integrityDatabaseBad(String code) {
    return 'Verilənlər bazası: zədələnib (kod: $code)';
  }

  @override
  String get integrityTriggersOk => 'Dəyişməzlik qorunması: qaydasındadır';

  @override
  String integrityTriggersBad(String code) {
    return 'Dəyişməzlik qorunması: pozulub (kod: $code)';
  }

  @override
  String integrityAuditOk(int count) {
    return 'Audit jurnalı: $count qeyd, zəncir qırılmayıb';
  }

  @override
  String integrityAuditBroken(int seq) {
    return 'Audit jurnalı: zəncir $seq nömrəli qeyddə qırılıb';
  }

  @override
  String get integrityAuditTail =>
      'Audit jurnalı: son qeydlər silinib və ya dəyişdirilib';

  @override
  String integrityAuditUnreadable(String code) {
    return 'Audit jurnalı oxunmadı (kod: $code)';
  }

  @override
  String integrityArchivesOk(int count) {
    return 'Arxiv: $count yekun reytinqin faylları dəyişməyib';
  }

  @override
  String integrityArchivesBad(int failed, int count) {
    return 'Arxiv: $count yekun reytinqdən $failed problemlidir';
  }

  @override
  String get integrityRunsUnreadable =>
      'Arxiv: reytinqlərin siyahısı oxunmadı, fayllar yoxlanılmadı';

  @override
  String integrityRunLine(
    String date,
    int version,
    String source,
    String output,
  ) {
    return '$date v$version: mənbə faylı — $source, nəticə faylı — $output';
  }

  @override
  String get integrityStateOk => 'qaydasındadır';

  @override
  String get integrityStateMissing => 'tapılmadı';

  @override
  String get integrityStateChanged => 'dəyişdirilib';

  @override
  String get integrityStateUnreadable => 'oxunmadı';

  @override
  String get integrityStateNotRecorded => 'yolu saxlanmayıb';

  @override
  String get integrityExportTitle =>
      'Məlumat üçün (xəta deyil): ixrac qovluğundakı iş faylları';

  @override
  String integrityExportLine(String date, int version, String state) {
    return '$date v$version: $state';
  }

  @override
  String get integrityNotLogged =>
      'Diqqət: yoxlamanın nəticəsi audit jurnalına yazılmadı.';
}
