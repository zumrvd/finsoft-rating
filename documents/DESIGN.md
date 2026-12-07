# FinSoft Rating --- Build Instructions (Flutter, Windows)

Dec 8, 2026 · \@Zümrüd

Follow these steps in order to build the complete FinSoft Rating
interface in Flutter for Windows, with mock data and no backend. Every
value is fixed. Nothing is left to your judgement.

## 0. Rules for the agent

1.  Do the steps in order. After each step run flutter analyze and fix
    every issue before moving on.

2.  Use only the values in this document: colours, sizes, fonts, texts
    and behaviour. Do not pick your own.

3.  If something is missing, take the most literal reading and add one
    line to NOTES.md under "Unspecified decisions". Never improvise
    silently.

4.  Add only two packages: desktop_drop and window_manager. No
    state-management package.

5.  Write every visible text in Azerbaijani, exactly as given, with the
    letters ə ı ş ç ö ü ğ İ Ə.

6.  Build the interface only. No file reading, no Excel, no database, no
    network. Buttons that would open Excel or share a file show a toast.

7.  Put every colour, size and text style in lib/theme/tokens.dart. No
    literal colours or sizes anywhere else, so the design can move to a
    web page later.

8.  In the review screen, wrap every button in ExcludeFocus, so the
    keyboard shortcuts always reach the screen.

## 1. What you are building

-   A daily sales-rating tool. The department chief drops the FinSoft
    Excel export, checks it, gets a ranked file, reviews every
    difference, then approves and shares it.

-   It must look like part of the FinSoft web app (deep blue #013F7C,
    Montserrat font, DevExtreme-style data grid, Bootstrap-style
    buttons).

-   Three pages in the sidebar: Bugün, Tarixçə, İşçilər. Bugün has
    stages: drop, preview, loading, result. A full-page review (Sürətli
    yoxlama) opens from the result stage and keeps Bugün highlighted.

-   Window: Windows desktop, minimum 1000 × 650, opens at 1440 × 900,
    title "FinSoft Reytinq".

## 2. Step 1 --- Project setup

1.  Run flutter create \--platforms=windows finsoft_rating.

2.  Create folders lib/theme, lib/data, lib/state, lib/widgets,
    lib/screens and assets/fonts.

3.  Put Montserrat-Regular.ttf (Google Fonts, OFL licence) in
    assets/fonts. Register family Montserrat, weight 400, this one file
    only. Do not add a bold file: Flutter draws bold artificially,
    exactly as the FinSoft site does.

4.  In main.dart start window_manager, set minimum size 1000 × 650, size
    1440 × 900 and the title above.

5.  MaterialApp: debugShowCheckedModeBanner: false, useMaterial3: false,
    font family Montserrat, fontFamilyFallback \[\'Arial\'\] (the letter
    ə falls back to Arial, as on the host site), scaffold background
    pageBg, default text 15 px in primary2, no ripple
    (NoSplash.splashFactory, transparent highlight and hover colours).

6.  Scrollbar theme: thickness 8, thumb primary2, track #F2F2F2, always
    visible.

7.  Use two font weights only: normal and bold. Never w500 or w600.

## 3. Step 2 --- Tokens (tokens.dart)

  ------------------------------------------------------------------------
  Token               Value                 Use
  ------------------- --------------------- ------------------------------
  primary             #013F7C               sidebar, grid header, primary
                                            buttons, progress

  primary2            #003F7B               body text, titles, sidebar
                                            sub-links, scrollbar thumb

  pageBg              #E1E1E1               page background

  white               #FFFFFF               cards, header bar, sub-list

  gridText            #333333               text in grids and dialogs

  zebra               #F5F5F5               every second grid row

  gridLine            #DDDDDD               1 px row and column lines in
                                            grids

  selectedRow         #0D2857               selected row (white text),
                                            toast background

  stripBlue           #ECF4FF               toolbar strip

  chipBlue            #E8EEFB               chips, active sub-link,
                                            drop-zone stripes

  muted               #5B6572               secondary text

  inputBorder         rgba(60,60,60,0.26)   input borders, 1 px

  disabledBg /        #EDEDED / #DDDDDD /   disabled buttons
  disabledBorder /    #8A9099               
  disabledText                              

  okText / okRow /    #1F6B45 / #F1F8F4 /   matching lines, success
  okCurrent           #BFE0CE               

  okBg                #E6F3EC               success pills

  warnText / warnRow  #9A4A06 / #FDF0E1 /   orange lines
  / warnCurrent       #F6C27E               

  errText / errRow /  #B42318 / #FDECEA /   red lines
  errCurrent          #F3A59E               

  errCell             #F6C7C1               differing amount cell

  doneRow / doneText  #EFEFEF / #7A8089 /   approved lines
  / doneCurrent       #D5D8DD               

  gold                #F6B73C               active sidebar group label
  ------------------------------------------------------------------------

Text styles (all Montserrat):

-   body: 15 px, normal, primary2, line height 1.4.

-   pageTitle: 18 px, bold, primary2, line height 1.2.

-   sidebarLink: 14 px, normal, line height 1.5. sidebarTop: 14 px,
    bold, white.

-   userName: 15 px, bold, primary. userRole: 11 px, primary. workDay:
    11 px, errText.

-   gridCell: 12 px, normal, gridText. gridHeader: 12 px, bold, white.

-   button: 13 px, bold. chip: 12 px, bold. small: 11 px. kbd: 11 px,
    bold, muted.

Shape and spacing:

-   Radius: 4 for buttons, inputs and kbd; 6 for the header bar and
    menus; 8 for cards, strip, sub-list and dialogs; 999 for pills.

-   Spacing values allowed: 4, 8, 12, 14, 16 only (plus the exact
    numbers written in later steps).

-   Shadows: only the sidebar (0 8 16 rgba(0,0,0,0.15)) and the share
    menu (0 4 12 rgba(0,0,0,0.12)).

## 4. Step 3 --- Icons

Use Material outlined icons, size 16 unless stated (the web version will
use Font Awesome 6 Pro Light):

file = description_outlined; history = history; users = group_outlined;
check = check; warn = warning_amber_outlined; xcircle = cancel_outlined;
pen = edit_outlined; upload = file_upload_outlined; back =
arrow_back_ios_new (size 14); lock = lock_outline; search = search;
funnel = filter_alt_outlined; up = keyboard_arrow_up; down =
keyboard_arrow_down; open = open_in_new; exit = logout.

## 5. Step 4 --- Mock data (mock_data.dart)

The day being rated is 2026-12-02. The original file is
FinSoft_ixrac.xlsx with columns Tarix, İşçi, Məbləğ, Status (3 more
columns are hidden). It has 7 rows, all with status Təsdiq:

  -------------------------------------------------------------------------
  \#        Tarix              İşçi                        Məbləğ
  --------- ------------------ --------------------------- ----------------
  0         2026-12-02         Nigar Əliyeva               1820.50

  1         2026-12-02         Nigar Əliyeva               1600.00

  2         2026-12-02         Elçin Hüseynov              2100.00

  3         2026-12-02         Günel Qasımova              2100.00

  4         2026-12-02         İlkin Rzayev                950.00

  5         2026-12-01         Tural Quliyev               500.00

  6         2026-12-02         Aysel M.                    300.00
  -------------------------------------------------------------------------

Expected grand total (only rows dated 2026-12-02): 8,870.50.

Final file rows, in this order (name format is all lower case: ad.
soyad). Fields: shown total, expected total, left rows, reason:

  ---------------------------------------------------------------------------
  \#    Name              Shown     Expected   Left rows  Reason (orange)
  ----- ----------------- --------- ---------- ---------- -------------------
  0     nigar. aliyeva    3420.50   3420.50    0, 1       none

  1     elchin. huseynov  2100.00   2100.00    2          none

  2     gunel. gasimova   2010.00   2100.00    3          none (this row is
                                                          red)

  3     ilkin. rzayev     950.00    950.00     4          none

  4     aysel. mammadova  300.00    300.00     6          Ad uyğunlaşdırıldı

  5     chinare. babayeva 0.00      0.00       none       Satış yoxdur

  6     leyla.            0.00      0.00       none       Satış yoxdur
        isgenderova                                       

  7     orkhan. hasanov   0.00      0.00       none       Satış yoxdur

  8     ramin. ahmadov    0.00      0.00       none       Satış yoxdur

  9     shafa. nabiyeva   0.00      0.00       none       Satış yoxdur

  10    tural. guliyev    0.00      0.00       5          Digər tarix

  11    ulvi. jafarov     0.00      0.00       none       Satış yoxdur
  ---------------------------------------------------------------------------

History rows (date, total, ⚠ count, ✕ fixed, ✕ allowed, status). File
name is Reytinq\_\<date\>.xlsx:

2026-12-01, 7,945.00, 5, 0, 0, Təsdiqlənib · 2026-11-30, 9,120.50, 7, 1,
0, Təsdiqlənib · 2026-11-27, 6,310.00, 4, 0, 0, Təsdiqlənib ·
2026-11-26, 8,075.25, 9, 1, 1, İcazəli qırmızı ilə · 2026-11-25,
7,402.00, 6, 0, 0, Təsdiqlənib · 2026-11-24, 5,980.75, 3, 0, 0,
Təsdiqlənib · 2026-11-23, 8,810.00, 8, 1, 0, Düzəliş (v2) · 2026-11-20,
7,115.50, 5, 0, 0, Təsdiqlənib · 2026-11-19, 6,640.00, 4, 0, 0,
Təsdiqlənib · 2026-11-18, 9,030.00, 10, 1, 0, Qeydlərlə təsdiqlənib.

Staff rows (all Aktiv; this order): aysel. mammadova (alternative
spelling "Aysel M."), chinare. babayeva, elchin. huseynov, gunel.
gasimova, ilkin. rzayev, leyla. isgenderova, nigar. aliyeva, orkhan.
hasanov, ramin. ahmadov, shafa. nabiyeva, tural. guliyev, ulvi. jafarov.
All other alternative spellings are "---".

Number format everywhere: comma for thousands, dot for decimals, always
2 decimals (3,420.50).

## 6. Step 5 --- State and logic (rating_state.dart)

One ChangeNotifier named RatingState.

Fields: screen (today, review, history, staff); stage (drop, preview,
loading, result); loadStep (0--3); fileName (starts Reytinq_2026-12-02);
renaming; shareOpen; finished; rows (a mutable copy of the final rows);
approved (set of row indexes); allowedRed (set of row indexes); current
(row index); undoStack; history (list); audit (list of: time, row,
action).

Rules:

1.  A row is red when \|shown − expected\| \> 0.004.

2.  Row kind: red → red, or allowedRed if it is in allowedRed. Else a
    row with a reason → done if approved, otherwise warn. Else ok.

3.  The queue lists flagged rows in this order: (a) all red rows in file
    order; (b) warn/done rows that have left rows, sorted by their first
    left row index; (c) warn/done rows without left rows, in file order.
    Approved and allowed rows stay in the queue.

4.  Unresolved = queue rows of kind red or warn. Allowed red rows are
    resolved but stay highlighted.

5.  T0 = 9, the queue length at start. Progress done = max(0, T0 −
    unresolved count).

6.  Rank of a row = 1 + number of rows with a larger shown total.

7.  current starts as the first queue row (gunel. gasimova).

8.  approveCurrent(): kind warn → add to approved, log "individual", go
    to the next unresolved row. Kind red → open dialog A (never allow
    directly). Any other kind → just go to the next unresolved row.

9.  approveGroup(): if the current row is red, same as approveCurrent().
    Otherwise approve every warn row with the same reason as the current
    row; log "group".

10. approveAll(): approve every warn row; log "all". It never touches
    red rows.

11. confirmAllowRed(): add the current row to allowedRed, log
    "red-allowed", go to the next unresolved row.

12. editShown(i, value): set the shown total; remove i from approved and
    allowedRed; log "edit". If the row stops being red it becomes ok or
    warn again.

13. undo(): reverse the last approval or allowance (one action per
    undo), and set current to that action's first row.

14. Next unresolved = the next unresolved row after current in queue
    order, wrapping around. If none is unresolved, current stays.

15. move(±1): walk the whole queue (resolved rows too), clamped at both
    ends.

16. finish() is possible only when unresolved is empty. If allowedRed is
    not empty, show dialog B first. On confirm: finished = true; insert
    a history row at the top (date 2026-12-02, total = sum of shown
    totals, ⚠ count = 8, ✕ fixed = 1 if the red row was fixed else 0, ✕
    allowed = size of allowedRed, status = "İcazəli qırmızı ilə" if any
    allowed, else "Təsdiqlənib"); go to screen=today, stage=result;
    toast "Fayl təsdiqləndi --- indi paylaşmaq olar".

## 7. Step 6 --- Shell

Root is a Row: sidebar 230 px wide, then the main column.

**Sidebar** (background primary, padding 14 vertical and 8 horizontal,
gap 6, scrolls if needed, shadow as in Step 2). Top to bottom:

1.  Logo slot: circle 58 px, 2 px border white at 55%, text "LOGO" 10 px
    white at 80%, centred, bottom margin 6.

2.  User card: white, radius 8, padding 8 × 6, centred text: "İstifadəçi
    adı" (userName), "Satış şöbəsinin rəisi" (userRole), "İş günü:
    06-12-2026" (workDay).

3.  Group row, padding 9 × 10: "Gündəlik reytinq" in sidebarTop but
    coloured gold, with a chevron-down icon at the right.

4.  Sub-list card: white, radius 8, padding 6, gap 2. Three items:
    "Bugün", "Tarixçə", "İşçilər". Each item is 35 px tall (7 px top and
    bottom, 21 px line), left padding 40, right padding 10, radius 5,
    sidebarLink in primary2, with its icon (file, history, users) at
    left offset 14 in primary2. The active item has background chipBlue
    and bold text. "Bugün" is active on the Bugün stages and on the
    review screen.

5.  Spacer, then "Çıxış" (exit icon, sidebarTop, white, padding 9 × 10).
    Tap shows the toast "Çıxış bu mərhələdə bağlıdır".

**Main column** (padding 8 top and bottom, 10 left and right, gap 8):

1.  Header bar: white, radius 6, height 44, left padding 16, pageTitle
    text "Gündəlik reytinq · " plus the page name: Bugün, Sürətli
    yoxlama, Tarixçə or İşçilər.

2.  Strip (only on screen=today, not on review): stripBlue, radius 8,
    padding 8 × 12, gap 8. Three step chips of height 26, padding 0 ×
    10, radius 4: "1. Fayl", "2. Yoxlama", "3. Nəticə". A future chip:
    white, 1 px primary border, primary 12 px bold text. The active
    chip: primary background, white text. A finished chip: white, okText
    border and text, with a 14 px check icon instead of the number.
    Mapping: drop → chip 1 active; preview → chip 1 finished, 2 active;
    loading and result → 1 and 2 finished, 3 active.

3.  Content card: white, radius 8, padding 14, fills the rest, scrolls
    vertically if needed.

## 8. Step 7 --- Shared widgets

-   **Buttons** (padding 0 × 14, radius 4, button text, icon gap 6).
    Default height 34, large height 42 and full width. Primary: primary
    background, white text. Outlined: white, 1 px primary border,
    primary text. OutlinedStrong: same with a 2 px border. Danger:
    errText background, white text (only in dialogs). Disabled:
    disabledBg, disabledBorder, disabledText, no click.

-   **Pills**: height 22, radius 999, padding 0 × 10, chip text.
    Variants: blue (chipBlue, primary), ok (okBg, okText), warn
    (warnRow, warnText), err (errRow, errText).

-   **Toast**: bottom centre, 18 px above the bottom, background
    selectedRow, white 13 px text, padding 9 × 16, radius 6, fades in
    200 ms, stays 2200 ms.

-   **Dialog**: black barrier at 40%, white card, radius 8, width 460,
    padding 20. Title 16 px bold primary2. Body 13 px gridText, line
    height 1.5. Buttons right-aligned, gap 8, 16 px above them.

-   **Read-only data grid** (used for the preview, Tarixçə and İşçilər):
    header row height 28, primary background, gridHeader text, cell
    padding 0 × 8, 1 px column separators in white at 18%. Optional
    filter row, height 30, white; each cell has an input of height 22,
    inputBorder, radius 3, 12 px text, magnifier icon 12 px muted at the
    right. Body rows: height 27, cell padding 0 × 8, 1 px bottom and
    right lines in gridLine, odd rows white, even rows zebra. Click
    selects one row at a time (background selectedRow, white text).
    Footer (padding 10 × 4): funnel icon in primary and "Filtr yaradın"
    (12 px, primary2); at the right the page sizes "10 20 50 100 250"
    (12 px; "100" on a #E5E5E5 chip, radius 3, padding 2 × 8) and "Ümumi
    elementlər: N".

## 9. Step 8 --- Bugün screen

**Stage drop.** A drop zone centred in the card: max width 640, min
height 280, top margin 18, 2 px dashed primary border, radius 12,
background of diagonal stripes at 135° (chipBlue 14 px, #F3F6FD 14 px;
draw with a CustomPainter). Inside, centred, gap 10: a white circle 56
px with the upload icon (26 px, primary); "Faylı bura sürüşdürüb
buraxın" (17 px bold); "və ya" (12 px, muted); primary button "Fayl
seç"; "Yalnız .xlsx · fayl bu kompüterdən kənara çıxmır" (12 px, muted).
While a file is dragged over, add a 3 px primary outline. Wrap in
DropTarget: a drop or a tap on "Fayl seç" goes to stage preview (no file
is read). Below the zone (max width 640, centred, top margin 12): "Son
iş: 2026-12-01" and an ok pill "Təsdiqlənib" with a 12 px check icon.

**Stage preview.** Title "Bu düzgün fayldır?" (15 px bold primary).
Below it, a wrapping row of blue pills (gap 6, bottom margin 10):
"FinSoft_ixrac.xlsx" (file icon), "Tarix: 2026-12-02", "7 sətir",
"Tapıldı: Tarix · İşçi · Məbləğ · Status", "+3 gizlədilib". Then the
read-only grid of the 7 original rows: Tarix (110), İşçi (flex), Məbləğ
(110, right-aligned), Status (90). No filter row, no footer. Buttons at
the bottom right, 12 px above: outlined "Yanlış fayl" (back to drop) and
primary "Düzgün fayl --- davam et" (start loading).

**Stage loading.** A column centred, width 360, top margin 60, gap 12,
three lines: "Fayl oxunur", "Adlar uyğunlaşdırılır", "Cəmlər
yoxlanılır". Done line: okText with a check icon. Active line: primary,
bold, with a 16 px circular progress (stroke 2, primary). Waiting line:
muted, 16 px blank space. Move one step every 750 ms. After the third
step (2250 ms) show the result.

**Stage result.** A card centred, max width 420, 1 px #E0E0E0 border,
radius 8, padding 24, column, centred, gap 10:

1.  A 64 × 64 tile, radius 14, chipBlue, file icon 30 px primary.

2.  "Yekun fayl hazırdır" (12 px, muted).

3.  File name row: "{fileName}.xlsx" (16 px bold) and a 34 × 34 pen
    button (muted). While renaming: a text field (width 230, height 30)
    followed by ".xlsx", and the pen turns into a check. Enter or the
    check saves. Keep only A--Z a--z 0--9 \_ - . and space; an empty
    result keeps the old name.

4.  "12 işçi · Cəmi {total}" (12 px, muted); total = sum of shown
    totals.

5.  Status pill: not finished → warn pill "Təsdiqlənməyib" with the warn
    icon; finished → ok pill "Təsdiqlənib" with the check icon.

6.  If allowedRed is not empty: an err pill with a 1 px errText border,
    "{n} icazəli qırmızı sətir", xcircle icon. It stays visible after
    finishing.

7.  Buttons (large, full width, gap 8):

    -   Not finished: primary "Sürətli yoxlama" with two white pills
        inside the button: errText "✕ {unresolved red}" and warnText "⚠
        {unresolved warn}". Finished: outlined "Yoxlamaya bax". Both
        open the review screen.

    -   Outlined, open icon: "Excel-də aç (yalnız oxu)" → toast
        "Excel-də açılır (yalnız oxu)...".

    -   Outlined, pen icon: "Excel-də redaktə et" → toast "Excel-də
        redaktə rejimində açılır...".

    -   Outlined: not finished → disabled, lock icon, "Paylaş ·
        yoxlamadan sonra aktiv olur". Finished → open icon, "Paylaş"; a
        tap opens a menu under the buttons (white, 1 px #DDDDDD border,
        radius 6, share shadow, padding 4) with three text buttons (13
        px, primary2, padding 8 × 10): "Qovluqda göstər" → toast
        "Qovluqda göstərilir"; "Faylı kopyala" → toast "Fayl kopyalandı
        --- WhatsApp-a yapışdırın"; "E-poçt qaralaması" → toast "E-poçt
        qaralaması açılır".

## 10. Step 9 --- Review screen (Sürətli yoxlama)

Top to bottom inside the content card:

**Row A, top bar** (height 44, gap 12): text button "Geri" (back icon 14
px, 13 px bold primary; returns to the result stage); "Sürətli yoxlama ·
2026-12-02" (13 px bold primary); spacer; progress bar 110 × 8 (radius
4, #DDE3EE, fill primary) with "{done} / 9 yoxlanılıb" (12 px, muted);
if allowedRed is not empty an err pill "✕ {n} icazəli"; outlinedStrong
button "Hamısını təsdiqlə ({pending warn count})", disabled at 0.

**Row B, toolbar** (height 40, gap 8, 12 px muted): "Fərq" + bold
"{position} / {queue length}" + " · " + the current reason. Reasons: red
→ "Rəqəm uyğunsuzluğu"; allowed red → "Rəqəm uyğunsuzluğu · icazə
verilib"; orange → its reason from Step 4. Empty queue → "Fərq yoxdur".
Spacer. Two 34 px icon buttons (up, down). Outlined button "Təsdiqlə ↵"
(when the current row is red its label is "İcazə ver ↵" with errText
border and text). Outlined button "Qrupu təsdiqlə Ctrl ↵" (disabled when
the current row is red or ok). When the current row is allowed red, a
text button "İcazəni ləğv et" (12 px, errText, underlined) appears and
undoes that allowance.

**Row C, the two files.** Three columns: left pane (flex 1), gutter (130
px), right pane (flex 1). Each pane has a 1 px #D9D9D9 border, radius 6,
white, clipped. Inside each pane:

-   Head, 34 px: file icon, file name (12 px bold), spacer, tag pills
    (11 px bold). Left tags: "Orijinal · yalnız oxu" (lock icon, #EDEDED
    background, muted text) and "+3 gizlədilib". Right: the current file
    name and the tag "Yekun · redaktə olunur" (pen icon, chipBlue,
    primary).

-   Column header, 28 px, primary background. Left columns: Tarix 90,
    İşçi flex, Məbləğ 90 (right-aligned), Status 60. Right columns: Sıra
    44, İşçi flex, Cəmi 100 (right-aligned).

-   Viewport: the same height in both panes, equal to the remaining
    height minus 34, 28 and 28; minimum 270. Rows are 27 px high. Use a
    ListView with its own ScrollController and vertical padding of half
    the viewport height, so any row can reach the centre.

-   Footer, 28 px, 12 px bold, 1 px top border #E5E5E5, background
    #FBFBFB. Left: "Cəmi (təsdiqlənmiş satışlar)" and the expected total
    8,870.50. Right: "Cəmi" and the sum of shown totals (errText when it
    differs from 8,870.50).

**Centre guide:** a 1 px primary line at 40% opacity across both
viewports and the gutter, exactly at the vertical centre, drawn above
the rows, ignoring touches.

**Row colours** (whole row, text gridText; rows are columns of the same
index in both panes; a left row takes the kind of its final-file
partner):

  -----------------------------------------------------------------------
  Kind        Background              Extra
  ----------- ----------------------- -----------------------------------
  ok          okRow                   none

  warn        warnRow                 none

  red         errRow                  none

  allowed red errRow                  inset 2 px errText border on the
                                      whole row, plus a pill "İCAZƏ
                                      VERİLİB" (10 px bold, white on
                                      errText, radius 999, padding 1 × 6)
                                      after the name

  done        doneRow                 text doneText

  current     okCurrent / warnCurrent bold text
              / errCurrent (red and   
              allowed red) /          
              doneCurrent             
  -----------------------------------------------------------------------

On red and allowed-red rows, the amount cell in both panes gets the
errCell background and bold text.

**Gutter** (centred on the guide line). If the current row is ok, draw
nothing. Otherwise draw a column: the arrow (a CustomPainter, 100 × 24)
and under it a label box (white, padding 2 × 4, radius 4, 11 px bold,
centred) with the reason. Colour for both: errText for red and allowed
red, warnText for warn, okText for done. For a row without left rows add
a second label line "Orijinalda yoxdur ∅". Arrow drawing: stroke 2,
round caps; a straight line from x = 8 to x = 92 at y = 12; at each end
two strokes of 7 px at ±45° forming an arrowhead (two-sided). For rows
without left rows: replace the left head with a circle of radius 6 at
(9, 12) and a slash from (5, 16) to (13, 8), and start the line at x =
15.

**Alignment.** Whenever current changes, or Space is pressed: animate
the left controller to offset leftIndex × 27 + 13.5 and the right
controller to rightIndex × 27 + 13.5, 250 ms, ease-out (jump instantly
when the system disables animations). rightIndex = the row index.
leftIndex = the first left row of the partner; for rows without left
rows use 7 (the list end). The user may scroll either pane freely with
the mouse wheel; the panes are not linked.

**Editing the final file.** F2, or a double click on the Cəmi cell of
any right row, turns the cell into a text field (right-aligned, height
21, 2 px primary border, 12 px). Enter or losing focus saves; Esc
cancels. Accept digits, one dot or comma, at most 2 decimals, value ≥ 0;
anything else cancels. After saving call editShown and show the toast
"Xana dəyişdirildi --- yoxlama yeniləndi".

**Red-line flow.**

-   Enter, or the button "İcazə ver ↵", on a red row opens **dialog A**.
    Title: "Qırmızı sətrə icazə verilsin?". Body: "{işçi}: orijinal fayl
    {X}, yekun fayl {Y}, fərq {D}. Rəqəmlər uyğun gəlmir. Əmin
    deyilsinizsə, əvvəlcə F2 ilə düzəldin." (X, Y and D with 2 decimals,
    D absolute). Buttons: outlined "Ləğv et" (focused by default; Esc
    does the same) and danger "Bəli, icazə verirəm". Only an explicit
    press of the danger button allows the line.

-   After allowing: the row becomes allowed red, toast "Qırmızı sətrə
    icazə verildi", go to the next unresolved row.

-   Ctrl+Enter and "Hamısını təsdiqlə" never touch red rows.

**Bottom bar, Row D** (top border 1 px #E5E5E5, top padding 10, gap 16,
12 px muted): key hints with kbd boxes (radius 4, 1 px inputBorder,
background zebra, padding 1 × 5): Enter Təsdiqlə · Ctrl+Enter Qrupu
təsdiqlə · ↑ ↓ Fərqlər arasında · F2 Xananı redaktə et · Ctrl+Z Geri al
· Space Mərkəzə qaytar. Spacer. Status text (12 px bold): unresolved red
\> 0 → errText "Həll olunmamış {n} qırmızı sətir var --- F2 ilə düzəldin
və ya icazə verin"; else unresolved warn \> 0 → muted "{n} sətir
gözləyir"; else allowed red \> 0 → errText "{n} icazəli qırmızı sətir";
else muted "Hamısı yoxlanılıb". Then the primary button "Bitir" (height
38, padding 0 × 20, lock icon while disabled). It is enabled only when
unresolved is empty.

**Finish with allowed red lines** opens **dialog B**. Title: "İcazə
verilmiş qırmızı sətirlər var". Body: "Aşağıdakı sətirlərdə rəqəmlər
uyğun gəlmir, amma sizin icazənizlə davam edir:" and then one line per
allowed row, "• {işçi}: {X} → {Y}". Buttons: outlined "Geri qayıt"
(focused by default) and danger "Davam et". Without allowed red lines,
Bitir finishes directly.

**Keyboard** (active only on this screen; ignore while a text field has
focus; ignore key repeat for Enter):

  -----------------------------------------------------------------------
  Key              Action
  ---------------- ------------------------------------------------------
  Enter            approveCurrent()

  Ctrl+Enter       approveGroup()

  ↑ / ↓            move(-1) / move(+1)

  F2               edit the Cəmi cell of the current row

  Ctrl+Z           undo()

  Space            re-centre both panes

  Esc              close a dialog, or cancel a cell edit
  -----------------------------------------------------------------------

## 11. Step 10 --- Tarixçə screen

No strip. In the content card:

1.  A top row (height 36, gap 16): checkbox (16 px, primary) "Yalnız
    fərqi olanlar (⚠ / ✕)" and checkbox "Yalnız icazəli qırmızı" (12
    px).

2.  The read-only grid with a filter row. Columns: Tarix 110 (filter
    input, placeholder "məs. 2026-11", contains-match); Fayl flex; Cəmi
    110 (right-aligned); ⚠ Fərq 80; ✕ Düzəldilib 110; ✕ İcazəli 90;
    Status 200 (dropdown filter: Hamısı, Təsdiqlənib, Qeydlərlə
    təsdiqlənib, İcazəli qırmızı ilə, Düzəliş (v2)); a last column of 50
    with an open icon button (toast "Eyni müqayisə, yalnız oxu rejimində
    açılır").

3.  Cells: ✕ İcazəli greater than 0 shows an err pill with the number;
    Status shows an ok pill for "Təsdiqlənib", an err pill for "İcazəli
    qırmızı ilə", a warn pill for the rest.

4.  All filters act live. "Yalnız fərqi olanlar" keeps rows where ⚠ + ✕
    fixed + ✕ allowed \> 0. An empty result shows one row "Nəticə
    tapılmadı". A run finished in Step 9 appears first.

5.  Footer as in the shared grid; "Ümumi elementlər" shows the filtered
    count.

## 12. Step 11 --- İşçilər screen

No strip. The list is read-only: it comes from another source and the
chief cannot add, edit or deactivate anyone. Do not build any add, edit
or deactivate control.

1.  A top row (gap 12): a search field (width 260, height 32,
    inputBorder, radius 4, magnifier icon at the left, placeholder "Ada
    görə axtar") and "{n} aktiv" (12 px, muted).

2.  An info line (chipBlue, radius 6, padding 8 × 12, 12 px primary,
    warn icon): "Siyahı başqa mənbədən gəlir və buradan dəyişdirilmir.
    Adlar yalnız ingilis əlifbası ilə, kiçik hərflə yazılır: ad. soyad
    (məsələn: orkhan. hasanov)."

3.  The read-only grid, no filter row: № 50; Ad (yekun faylda görünən)
    flex, bold; Alternativ yazılış (FinSoft) 240; Status 110 with an ok
    pill "Aktiv".

4.  The search is a case-insensitive contains-match on the name and
    renumbers the rows.

## 13. Acceptance checklist

Check each item by running the app:

1.  The window opens at 1440 × 900 and cannot be made smaller than 1000
    × 650.

2.  The sidebar is 230 px wide, #013F7C, with the shadow; "Bugün" is
    highlighted on every Bugün stage and on the review screen.

3.  All text is Montserrat Regular (bold is artificial) and ə falls back
    to Arial.

4.  The drop zone has the dashed border and diagonal stripes; a drop or
    "Fayl seç" leads to the preview.

5.  The loading stage shows three steps, 750 ms each, then the result.

6.  The result stage shows "Təsdiqlənməyib" and a locked "Paylaş".

7.  The review screen opens with gunel. gasimova on the centre guide,
    left row 3 and right row 2 on the same horizontal line, and a
    two-sided red arrow with "Rəqəm uyğunsuzluğu".

8.  Pressing Enter on the red row opens dialog A with "Ləğv et" focused;
    Esc closes it without allowing anything.

9.  Allowing the red row marks it with the "İCAZƏ VERİLİB" pill and a 2
    px red border, shows "✕ 1 icazəli" in the top bar, and the row stays
    highlighted for the rest of the session.

10. Editing the Cəmi cell of gunel. gasimova to 2,100.00 turns the row
    ok, removes it from the queue and updates the footer total to
    8,870.50.

11. The order after the red row is tural. guliyev, aysel. mammadova,
    then chinare, leyla, orkhan, ramin, shafa, ulvi.

12. A right-only row shows the arrow with the ∅ end and the label
    "Orijinalda yoxdur ∅"; the left pane scrolls to the list end.

13. Holding Enter approves one row only.

14. Ctrl+Enter on "Satış yoxdur" approves all six rows of that reason;
    Ctrl+Z undoes the whole group.

15. "Hamısını təsdiqlə" never touches a red row.

16. "Bitir" stays locked until no row is unresolved; with allowed red
    rows it opens dialog B.

17. After finishing, the result shows "Təsdiqlənib", "Paylaş" works, and
    the err pill with the allowed count remains.

18. Tarixçə filters work live and the finished run appears first;
    İşçilər has no add, edit or deactivate control.

19. No file is read, nothing is written, no network call happens.

20. flutter analyze reports no issues, and NOTES.md lists every
    unspecified decision.

## 14. Forbidden

Dark mode; extra pages or routes; any add-worker, edit-worker or
deactivate-worker control; real file, Excel, database or network access;
packages other than the two listed; colours, sizes or texts not written
here; animations other than the ones written here; shadows other than
the two listed.
