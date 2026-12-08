import 'package:flutter/material.dart';

// Every colour, size, duration and text style of the interface lives here
// (DESIGN.md rule 7), so the look can move to a web page later. Values are
// copied from DESIGN.md Step 2 and the later steps that name exact numbers;
// a guard test forbids literal colours and font sizes anywhere else.

/// Colour tokens (DESIGN.md Step 2).
abstract final class AppColors {
  /// Sidebar, grid header, primary buttons, progress.
  static const Color primary = Color(0xFF013F7C);

  /// Body text, titles, sidebar sub-links, scrollbar thumb.
  static const Color primary2 = Color(0xFF003F7B);

  /// Page background.
  static const Color pageBg = Color(0xFFE1E1E1);

  /// Cards, header bar, sub-list.
  static const Color white = Color(0xFFFFFFFF);

  /// Text in grids and dialogs.
  static const Color gridText = Color(0xFF333333);

  /// Every second grid row.
  static const Color zebra = Color(0xFFF5F5F5);

  /// 1 px row and column lines in grids.
  static const Color gridLine = Color(0xFFDDDDDD);

  /// Selected row (white text) and toast background.
  static const Color selectedRow = Color(0xFF0D2857);

  /// Toolbar (step) strip.
  static const Color stripBlue = Color(0xFFECF4FF);

  /// Chips, active sub-link, drop-zone stripes.
  static const Color chipBlue = Color(0xFFE8EEFB);

  /// Secondary text.
  static const Color muted = Color(0xFF5B6572);

  /// Input borders, 1 px.
  static const Color inputBorder = Color.fromRGBO(60, 60, 60, 0.26);

  /// Disabled button background.
  static const Color disabledBg = Color(0xFFEDEDED);

  /// Disabled button border.
  static const Color disabledBorder = Color(0xFFDDDDDD);

  /// Disabled button text.
  static const Color disabledText = Color(0xFF8A9099);

  /// Matching lines and success text.
  static const Color okText = Color(0xFF1F6B45);

  /// Matching line background.
  static const Color okRow = Color(0xFFF1F8F4);

  /// Current matching line.
  static const Color okCurrent = Color(0xFFBFE0CE);

  /// Success pill background.
  static const Color okBg = Color(0xFFE6F3EC);

  /// Orange line text.
  static const Color warnText = Color(0xFF9A4A06);

  /// Orange line background.
  static const Color warnRow = Color(0xFFFDF0E1);

  /// Current orange line.
  static const Color warnCurrent = Color(0xFFF6C27E);

  /// Red line text, danger buttons, the work day.
  static const Color errText = Color(0xFFB42318);

  /// Red line background.
  static const Color errRow = Color(0xFFFDECEA);

  /// Current red line.
  static const Color errCurrent = Color(0xFFF3A59E);

  /// Differing amount cell.
  static const Color errCell = Color(0xFFF6C7C1);

  /// Approved line background.
  static const Color doneRow = Color(0xFFEFEFEF);

  /// Approved line text. Darker than the guide's #7A8089, which reads
  /// at 3.5:1 only (NOTES.md S23).
  static const Color doneText = Color(0xFF555C66);

  /// Current approved line.
  static const Color doneCurrent = Color(0xFFD5D8DD);

  /// Active sidebar group label.
  static const Color gold = Color(0xFFF6B73C);

  /// Scrollbar track (DESIGN.md Step 1).
  static const Color scrollTrack = Color(0xFFF2F2F2);

  /// The chip behind the "100" page size (DESIGN.md Step 7).
  static const Color pageSizeChip = Color(0xFFE5E5E5);

  /// Dialog barrier: black at 40%.
  static const Color barrier = Color.fromRGBO(0, 0, 0, 0.4);

  /// Column separators in the grid header: white at 18%.
  static const Color headerSeparator = Color.fromRGBO(255, 255, 255, 0.18);

  /// Logo circle border: white at 55%.
  static const Color logoBorder = Color.fromRGBO(255, 255, 255, 0.55);

  /// Logo placeholder text: white at 80%.
  static const Color logoText = Color.fromRGBO(255, 255, 255, 0.8);

  /// Second drop-zone stripe (DESIGN.md Step 8).
  static const Color stripeLight = Color(0xFFF3F6FD);

  /// Result card border (DESIGN.md Step 8).
  static const Color cardBorder = Color(0xFFE0E0E0);

  /// Ripple, highlight and hover colour: none.
  static const Color none = Color(0x00000000);

  /// Review pane border (DESIGN.md Step 9).
  static const Color paneBorder = Color(0xFFD9D9D9);

  /// Review footer and bottom-bar top border.
  static const Color footerBorder = Color(0xFFE5E5E5);

  /// Review pane footer background.
  static const Color footerBg = Color(0xFFFBFBFB);

  /// Review progress bar track.
  static const Color progressTrack = Color(0xFFDDE3EE);

  /// Centre guide line: primary at 40%.
  static const Color guideLine = Color.fromRGBO(1, 63, 124, 0.4);
}

/// Font family and fallback (DESIGN.md Step 1).
abstract final class AppFonts {
  /// The bundled family (Regular only; bold is synthetic, as on FinSoft).
  static const String family = 'Montserrat';

  /// Fallback for letters Montserrat may lack, such as ə.
  static const List<String> fallback = ['Arial'];
}

/// Text styles (DESIGN.md Step 2 and Step 7). Only normal and bold.
abstract final class AppText {
  static const FontWeight _n = FontWeight.normal;
  static const FontWeight _b = FontWeight.bold;

  /// Default text.
  static const TextStyle body = TextStyle(
    fontSize: 15,
    fontWeight: _n,
    color: AppColors.primary2,
    height: 1.4,
  );

  /// İşçilər info line (12 px, primary).
  static const TextStyle infoLine = TextStyle(
    fontSize: 12,
    fontWeight: _n,
    color: AppColors.primary,
  );

  /// Share menu item (13 px, primary2).
  static const TextStyle menuItem = TextStyle(
    fontSize: 13,
    fontWeight: _n,
    color: AppColors.primary2,
  );

  /// Header bar title.
  static const TextStyle pageTitle = TextStyle(
    fontSize: 18,
    fontWeight: _b,
    color: AppColors.primary2,
    height: 1.2,
  );

  /// Sidebar sub-links (colour set by the item).
  static const TextStyle sidebarLink = TextStyle(
    fontSize: 14,
    fontWeight: _n,
    color: AppColors.primary2,
    height: 1.5,
  );

  /// Sidebar group and exit rows.
  static const TextStyle sidebarTop = TextStyle(
    fontSize: 14,
    fontWeight: _b,
    color: AppColors.white,
  );

  /// User card name.
  static const TextStyle userName = TextStyle(
    fontSize: 15,
    fontWeight: _b,
    color: AppColors.primary,
  );

  /// User card role.
  static const TextStyle userRole = TextStyle(
    fontSize: 11,
    fontWeight: _n,
    color: AppColors.primary,
  );

  /// User card work day.
  static const TextStyle workDay = TextStyle(
    fontSize: 11,
    fontWeight: _n,
    color: AppColors.errText,
  );

  /// Grid body cell.
  static const TextStyle gridCell = TextStyle(
    fontSize: 12,
    fontWeight: _n,
    color: AppColors.gridText,
  );

  /// Grid header cell.
  static const TextStyle gridHeader = TextStyle(
    fontSize: 12,
    fontWeight: _b,
    color: AppColors.white,
  );

  /// Button label (colour set by the variant).
  static const TextStyle button = TextStyle(fontSize: 13, fontWeight: _b);

  /// Pill and step-chip label (colour set by the variant).
  static const TextStyle chip = TextStyle(fontSize: 12, fontWeight: _b);

  /// Small text.
  static const TextStyle small = TextStyle(fontSize: 11, fontWeight: _n);

  /// Keyboard hint.
  static const TextStyle kbd = TextStyle(
    fontSize: 11,
    fontWeight: _b,
    color: AppColors.muted,
  );

  /// Toast text.
  static const TextStyle toast = TextStyle(
    fontSize: 13,
    fontWeight: _n,
    color: AppColors.white,
  );

  /// Dialog title.
  static const TextStyle dialogTitle = TextStyle(
    fontSize: 16,
    fontWeight: _b,
    color: AppColors.primary2,
  );

  /// Dialog body.
  static const TextStyle dialogBody = TextStyle(
    fontSize: 13,
    fontWeight: _n,
    color: AppColors.gridText,
    height: 1.5,
  );

  /// The "LOGO" placeholder.
  static const TextStyle logo = TextStyle(
    fontSize: 10,
    fontWeight: _n,
    color: AppColors.logoText,
  );

  /// Drop-zone headline.
  static const TextStyle dropTitle = TextStyle(
    fontSize: 17,
    fontWeight: _b,
    color: AppColors.primary2,
  );

  /// Muted 12 px text (hints, result labels).
  static const TextStyle muted12 = TextStyle(
    fontSize: 12,
    fontWeight: _n,
    color: AppColors.muted,
  );

  /// Preview title ("Bu düzgün fayldır?").
  static const TextStyle sectionTitle = TextStyle(
    fontSize: 15,
    fontWeight: _b,
    color: AppColors.primary,
  );

  /// Result file name.
  static const TextStyle fileName = TextStyle(
    fontSize: 16,
    fontWeight: _b,
    color: AppColors.primary2,
  );

  /// Review top-bar texts ("Geri", the heading).
  static const TextStyle reviewBar = TextStyle(
    fontSize: 13,
    fontWeight: _b,
    color: AppColors.primary,
  );

  /// Grid footer and filter input text (12 px).
  static const TextStyle gridFooter = TextStyle(
    fontSize: 12,
    fontWeight: _n,
    color: AppColors.primary2,
  );

  /// Review toolbar and bottom-bar text (12 px, muted).
  static const TextStyle reviewToolbar = TextStyle(
    fontSize: 12,
    fontWeight: _n,
    color: AppColors.muted,
  );

  /// Review pane file name, footer and status text (12 px bold).
  static const TextStyle reviewBold12 = TextStyle(
    fontSize: 12,
    fontWeight: _b,
    color: AppColors.gridText,
  );

  /// Review pane tag pills and gutter label (11 px bold).
  static const TextStyle reviewTag = TextStyle(fontSize: 11, fontWeight: _b);

  /// "İCAZƏ VERİLİB" row pill (10 px bold white).
  static const TextStyle allowedPill = TextStyle(
    fontSize: 10,
    fontWeight: _b,
    color: AppColors.white,
  );

  /// Every style above, for the two-weights check.
  static const List<TextStyle> all = [
    body,
    pageTitle,
    sidebarLink,
    sidebarTop,
    userName,
    userRole,
    workDay,
    gridCell,
    gridHeader,
    button,
    chip,
    small,
    kbd,
    toast,
    dialogTitle,
    dialogBody,
    logo,
    gridFooter,
    dropTitle,
    muted12,
    sectionTitle,
    fileName,
    reviewBar,
    reviewToolbar,
    reviewBold12,
    reviewTag,
    allowedPill,
  ];
}

/// Corner radii.
abstract final class AppRadii {
  /// Buttons, inputs, kbd, step chips.
  static const double button = 4;

  /// Header bar, menus, toast.
  static const double header = 6;

  /// Cards, strip, sub-list, dialogs.
  static const double card = 8;

  /// Pills.
  static const double pill = 999;

  /// Sidebar sub-list items.
  static const double subItem = 5;

  /// Grid filter inputs and the page-size chip.
  static const double input = 3;
}

/// The allowed spacing values (plus exact numbers named in [AppSizes]).
abstract final class AppSpacing {
  /// 4 px.
  static const double s4 = 4;

  /// 8 px.
  static const double s8 = 8;

  /// 12 px.
  static const double s12 = 12;

  /// 14 px.
  static const double s14 = 14;

  /// 16 px.
  static const double s16 = 16;

  /// All allowed values, smallest first.
  static const List<double> values = [s4, s8, s12, s14, s16];
}

/// Exact sizes named in the DESIGN.md steps.
abstract final class AppSizes {
  /// Smallest window.
  static const Size windowMin = Size(1000, 650);

  /// Window size at start.
  static const Size windowInitial = Size(1440, 900);

  /// Sidebar width.
  static const double sidebarWidth = 230;

  /// Sidebar padding, vertical.
  static const double sidebarPadV = 14;

  /// Sidebar gap between blocks.
  static const double sidebarGap = 6;

  /// Logo circle diameter.
  static const double logo = 58;

  /// Logo circle border width.
  static const double logoBorder = 2;

  /// Sidebar user card padding (horizontal, vertical).
  static const EdgeInsets userCardPadding = EdgeInsets.symmetric(
    horizontal: 8,
    vertical: 6,
  );

  /// Sidebar group and exit row padding.
  static const EdgeInsets sidebarRowPadding = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 9,
  );

  /// Sub-list card padding.
  static const double subListPadding = 6;

  /// Gap between sub-list items.
  static const double subListGap = 2;

  /// Sub-list item height.
  static const double subItemHeight = 35;

  /// Sub-list item left padding (text start).
  static const double subItemPadLeft = 40;

  /// Sub-list item right padding.
  static const double subItemPadRight = 10;

  /// Sub-list item icon offset from the left.
  static const double subItemIconLeft = 14;

  /// Main column padding.
  static const EdgeInsets mainPadding = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 8,
  );

  /// Header bar height.
  static const double headerHeight = 44;

  /// Strip padding.
  static const EdgeInsets stripPadding = EdgeInsets.symmetric(
    horizontal: 12,
    vertical: 8,
  );

  /// Step chip height.
  static const double stepChipHeight = 26;

  /// Step chip check icon.
  static const double stepCheckIcon = 14;

  /// Button height.
  static const double buttonHeight = 34;

  /// Large button height.
  static const double buttonLargeHeight = 42;

  /// Button horizontal padding.
  static const double buttonPadH = 14;

  /// Gap between a button icon and its label.
  static const double buttonIconGap = 6;

  /// Pill height.
  static const double pillHeight = 22;

  /// Pill icon size (DESIGN.md Step 8: "12 px check icon").
  static const double pillIcon = 12;

  /// Pill horizontal padding.
  static const double pillPadH = 10;

  /// Toast distance from the bottom.
  static const double toastBottom = 18;

  /// Toast padding.
  static const EdgeInsets toastPadding = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 9,
  );

  /// Dialog width.
  static const double dialogWidth = 460;

  /// Dialog padding.
  static const double dialogPadding = 20;

  /// Grid header height.
  static const double gridHeaderHeight = 28;

  /// Grid filter row height.
  static const double gridFilterHeight = 30;

  /// Grid filter input height.
  static const double gridFilterInputHeight = 22;

  /// Grid filter magnifier icon.
  static const double gridFilterIcon = 12;

  /// Grid body row height.
  static const double gridRowHeight = 27;

  /// Grid footer padding.
  static const EdgeInsets gridFooterPadding = EdgeInsets.symmetric(
    horizontal: 4,
    vertical: 10,
  );

  /// Page-size chip padding.
  static const EdgeInsets pageSizeChipPadding = EdgeInsets.symmetric(
    horizontal: 8,
    vertical: 2,
  );

  /// Drop zone: max width, min height, top margin, border, radius.
  static const double dropMaxWidth = 640;

  /// Drop zone minimum height.
  static const double dropMinHeight = 280;

  /// Drop zone top margin.
  static const double dropTopMargin = 18;

  /// Drop zone dashed border width.
  static const double dropBorder = 2;

  /// Outline added while a file is dragged over.
  static const double dropDragOutline = 3;

  /// Drop zone radius.
  static const double dropRadius = 12;

  /// Width of one diagonal stripe.
  static const double dropStripe = 14;

  /// Dash and gap length of the drop-zone border.
  static const double dropDash = 8;

  /// Gap between the drop-zone items.
  static const double dropGap = 10;

  /// White circle behind the upload icon.
  static const double dropCircle = 56;

  /// Upload icon size.
  static const double dropIcon = 26;

  /// Gap between the preview pills.
  static const double pillGap = 6;

  /// Space under the preview pills.
  static const double previewPillsBottom = 10;

  /// Preview grid: date and amount columns.
  static const double previewDateWidth = 110;

  /// Preview grid: amount column.
  static const double previewAmountWidth = 110;

  /// Preview grid: status column.
  static const double previewStatusWidth = 90;

  /// Loading column width.
  static const double loadingWidth = 360;

  /// Loading column top margin.
  static const double loadingTopMargin = 60;

  /// Spinner stroke on the active loading line.
  static const double loadingStroke = 2;

  /// Result card max width.
  static const double resultMaxWidth = 420;

  /// Result card padding.
  static const double resultPadding = 24;

  /// Gap between result card items.
  static const double resultGap = 10;

  /// Result file tile size.
  static const double resultTile = 64;

  /// Result file tile radius.
  static const double resultTileRadius = 14;

  /// Result file tile icon.
  static const double resultTileIcon = 30;

  /// Pen / check button next to the file name.
  static const double renameButton = 34;

  /// Share menu item horizontal padding.
  static const double menuItemPadH = 10;

  /// İşçilər search field (DESIGN §12).
  static const double employeesSearchWidth = 260;

  /// İşçilər search field height.
  static const double employeesSearchHeight = 32;

  /// İşçilər grid: № column.
  static const double employeesNumberWidth = 50;

  /// İşçilər grid: Status column.
  static const double employeesStatusWidth = 110;

  /// İşçilər info line padding (8 × 12).
  static const EdgeInsets employeesInfoPadding = EdgeInsets.symmetric(
    vertical: 8,
    horizontal: 12,
  );

  /// Tarixçə top row height (DESIGN §11).
  static const double historyTopRowHeight = 36;

  /// Tarixçə checkbox size.
  static const double historyCheckbox = 16;

  /// Tarixçə grid: Tarix column.
  static const double historyDateWidth = 110;

  /// Tarixçə grid: Cəmi column.
  static const double historyTotalWidth = 110;

  /// Tarixçə grid: ⚠ Fərq column.
  static const double historyWarnWidth = 80;

  /// Tarixçə grid: ✕ Düzəldilib column.
  static const double historyFixedWidth = 110;

  /// Tarixçə grid: ✕ İcazəli column.
  static const double historyAllowedWidth = 90;

  /// Tarixçə grid: Status column.
  static const double historyStatusWidth = 200;

  /// Tarixçə grid: open button column.
  static const double historyOpenWidth = 50;

  /// Rename field width.
  static const double renameFieldWidth = 230;

  /// Rename field height.
  static const double renameFieldHeight = 30;

  /// Review top bar height.
  static const double reviewBarHeight = 44;

  /// Readable width of the review and intake panels.
  static const double panelMaxWidth = 820;

  /// Default icon size.
  static const double icon = 16;

  /// Back arrow icon size.
  static const double iconBack = 14;

  /// Scrollbar thickness.
  static const double scrollbarThickness = 8;

  /// Review toolbar height (Row B).
  static const double reviewToolbarHeight = 40;

  /// Review progress bar.
  static const Size reviewProgress = Size(110, 8);

  /// Review progress bar radius.
  static const double reviewProgressRadius = 4;

  /// Up / down icon buttons.
  static const double reviewIconButton = 34;

  /// Gutter between the panes.
  static const double reviewGutter = 130;

  /// Pane radius.
  static const double reviewPaneRadius = 6;

  /// Pane head height.
  static const double reviewPaneHead = 34;

  /// Pane column header and footer height.
  static const double reviewPaneBar = 28;

  /// Smallest viewport height.
  static const double reviewViewportMin = 270;

  /// Left columns: Tarix, Məbləğ, Status.
  static const double reviewLeftDate = 90;

  /// Left amount column.
  static const double reviewLeftAmount = 90;

  /// Left status column.
  static const double reviewLeftStatus = 60;

  /// Right columns: Sıra, Cəmi.
  static const double reviewRightRank = 44;

  /// Right total column.
  static const double reviewRightTotal = 100;

  /// Gutter arrow painter.
  static const Size reviewArrow = Size(100, 24);

  /// Arrow stroke.
  static const double reviewArrowStroke = 2;

  /// Arrowhead stroke length.
  static const double reviewArrowHead = 7;

  /// Allowed-red inset border.
  static const double reviewAllowedBorder = 2;

  /// Gutter label padding.
  static const EdgeInsets reviewGutterLabel = EdgeInsets.symmetric(
    vertical: 2,
    horizontal: 4,
  );

  /// "İCAZƏ VERİLİB" pill padding.
  static const EdgeInsets reviewAllowedPill = EdgeInsets.symmetric(
    vertical: 1,
    horizontal: 6,
  );

  /// Pane tag pill padding.
  static const EdgeInsets reviewTag = EdgeInsets.symmetric(horizontal: 8);

  /// kbd box padding.
  static const EdgeInsets kbdPadding = EdgeInsets.symmetric(
    vertical: 1,
    horizontal: 5,
  );

  /// Bottom bar top padding.
  static const double reviewBottomTop = 10;

  /// "Bitir" height.
  static const double finishHeight = 38;

  /// "Bitir" horizontal padding.
  static const double finishPadH = 20;

  /// F2 edit field height.
  static const double editFieldHeight = 21;

  /// F2 edit field border.
  static const double editFieldBorder = 2;
}

/// The review gutter arrow's geometry (DESIGN.md Step 9), in the
/// painter's 100 × 24 box.
abstract final class ArrowGeometry {
  /// Line height.
  static const double y = 12;

  /// Left end of the line.
  static const double start = 8;

  /// Right end of the line.
  static const double end = 92;

  /// Left end when the row has no original rows.
  static const double noLeftStart = 15;

  /// "∅" circle centre.
  static const Offset circleCentre = Offset(9, 12);

  /// "∅" circle radius.
  static const double circleRadius = 6;

  /// "∅" slash start.
  static const Offset slashFrom = Offset(5, 16);

  /// "∅" slash end.
  static const Offset slashTo = Offset(13, 8);
}

/// Durations.
abstract final class AppDurations {
  /// Toast fade.
  static const Duration toastFade = Duration(milliseconds: 200);

  /// Shortest time a loading step stays on screen (DESIGN.md Step 8).
  static const Duration loadingStep = Duration(milliseconds: 750);

  /// How long a toast stays after fading in.
  static const Duration toastStay = Duration(milliseconds: 2200);

  /// Review pane alignment (DESIGN.md Step 9: 250 ms, ease-out).
  static const Duration reviewAlign = Duration(milliseconds: 250);
}

/// The only two shadows (DESIGN.md Step 2).
abstract final class AppShadows {
  /// Sidebar shadow.
  static const List<BoxShadow> sidebar = [
    BoxShadow(
      offset: Offset(0, 8),
      blurRadius: 16,
      color: Color.fromRGBO(0, 0, 0, 0.15),
    ),
  ];

  /// Share menu shadow.
  static const List<BoxShadow> menu = [
    BoxShadow(
      offset: Offset(0, 4),
      blurRadius: 12,
      color: Color.fromRGBO(0, 0, 0, 0.12),
    ),
  ];
}

/// Icons (DESIGN.md Step 3).
abstract final class AppIcons {
  /// File.
  static const IconData file = Icons.description_outlined;

  /// History.
  static const IconData history = Icons.history;

  /// Users.
  static const IconData users = Icons.group_outlined;

  /// Check.
  static const IconData check = Icons.check;

  /// Warning.
  static const IconData warn = Icons.warning_amber_outlined;

  /// Cross in a circle.
  static const IconData xcircle = Icons.cancel_outlined;

  /// Pen.
  static const IconData pen = Icons.edit_outlined;

  /// Upload.
  static const IconData upload = Icons.file_upload_outlined;

  /// Back arrow (size [AppSizes.iconBack]).
  static const IconData back = Icons.arrow_back_ios_new;

  /// Lock.
  static const IconData lock = Icons.lock_outline;

  /// Search.
  static const IconData search = Icons.search;

  /// Funnel.
  static const IconData funnel = Icons.filter_alt_outlined;

  /// Up.
  static const IconData up = Icons.keyboard_arrow_up;

  /// Down.
  static const IconData down = Icons.keyboard_arrow_down;

  /// Open.
  static const IconData open = Icons.open_in_new;

  /// Exit.
  static const IconData exit = Icons.logout;

  /// Information (not in the guide's list; see NOTES.md).
  static const IconData info = Icons.info_outline;

  /// Enter key mark: Montserrat has no `↵` glyph.
  static const IconData enter = Icons.keyboard_return;
}
