# Notes

Working notes required by `documents/DESIGN.md` rule 3. Decisions with
wider effect go to `DECISIONS.md`; this file lists the small points the
guide does not specify and the literal reading that was taken.

## Unspecified decisions

### S22C (design foundation)

1. **Work day.** The guide shows a fixed `İş günü: 06-12-2026`. The app shows today's local date from the app clock, as `DD-MM-YYYY`.
2. **Toast exit.** The guide gives only the fade-in (200 ms) and the stay (2200 ms). The toast fades out over the same 200 ms. A new toast replaces the one on screen and restarts its time.
3. **Info severity.** The guide has no colour or icon for "information". It uses the blue pill pair (chipBlue / primary) and `Icons.info_outline`.
4. **Pill icon.** 12 px (from the Step 8 "12 px check icon"), 4 px before the label.
5. **Dialog.** 8 px between the title and the body.
6. **Grid filter row.** Each input keeps rows whose cell contains its text (case-insensitive); all filled inputs must match. Changing a filter clears the selection. Inputs have 4 px inner and outer padding; the search icon sits in a 22 px box.
7. **Grid paging.** The page sizes `10 20 50 100 250` are shown with `100` on its chip, but paging is not built yet: every row is shown. `Ümumi elementlər` counts the rows after filtering.
8. **Grid footer gaps.** 4 px between the funnel and its text and between page sizes; 16 px before the total. `Filtr yaradın` shortens with an ellipsis when space runs out.
9. **Sidebar.** The group chevron is gold like the label. The exit icon is white with 8 px before `Çıxış`. The logo placeholder text `LOGO` is kept in the ARB file like every other visible text.
10. **Step chips.** A finished chip shows the 14 px check, 4 px gap, then the step name without its number. Until S22D the strip reads the real Rating state: a checked day = chip 1 finished and chip 2 active; anything else = chip 1 active.
11. **Content card.** Content sits at the top left of the card.
12. **Error banner.** The unexpected-error banner uses the err pair (errRow / errText) and the `xcircle` icon.
13. **Startup screens.** The loading and startup-error screens keep their S21 layout (theme colours, no literal colours) until S22D restyles the remaining views.

### S22D (Bugün stages on the real engine)

1. **Result label.** The guide says `Yekun fayl hazırdır` (the final file is ready). No file is written before S25, so the card says `Yekun faylın adı` and shows the name the file will get.
2. **Locked buttons.** `Excel-də aç`, `Excel-də redaktə et` and the share button are shown but disabled until S25/S26 write the file.
3. **Yeni fayl.** The result card has an extra outlined `Yeni fayl` button that drops the staged copy and goes back to the drop zone. The guide has no way back from the result.
4. **Interim review.** Until S23 builds `Sürətli yoxlama`, the review button opens a simple page with the old checked-day details (issue list and the missing-status confirmation). The header title changes and the step strip hides, as in the guide.
5. **Checking state.** Reading and the file gates happen before the preview. While they run, the drop stage shows the checking view and chip 1 stays active.
6. **Loading steps.** The three lines are tied to real work: line 1 re-hashes the staged copy, line 2 is the whole ranking build, line 3 is the version lookup and the draft save. Each line stays at least 750 ms; a slow step stays longer. A line never shows done before its work is done.
7. **Rename.** Outer spaces are trimmed after the A-025 filter. An empty result keeps the old name. The extension `.xlsx` is fixed and shown next to the field.
8. **Focus outline.** Sidebar rows show a 1 px outline when focused by keyboard (primary on white rows, white on the blue exit row). Enter and Space activate.
9. **Preview rows.** The preview grid shows every data row of the file (no paging). Total, blank and excluded rows are not shown; the row-count pill counts data rows only.
10. **Found columns.** The `Tapıldı` pill lists the found columns in the order they sit in the file (by column letter).
11. **Hidden pill.** `+N gizlədilib` counts hidden columns found in the file. It is not shown when there are none.
12. **Blocked summary.** When the ranking cannot be built (blocking issues), the summary says `Reytinq bloklayan xətalar həll olunandan sonra hesablanacaq` instead of `N işçi · Cəmi …`.
13. **Count pills.** Montserrat has no `✕` or `⚠` glyph, so the two white pills on `Sürətli yoxlama` show the `xcircle` and `warn` icons (12 px) before the number.

### S23 (Sürətli yoxlama)

1. **Issues first.** The guide's review knows only the comparison. Core issues (unmatched names, unknown statuses, hidden rows, …) are listed first in cards (err pair for blocking, warn pair for confirmation) with the place in the file and the allowed actions; the comparison opens once none is open (owner answer).
2. **Progress total.** `T0` is the real queue length when the review starts, not the guide's fixed 7. Progress = `T0 − open rows`, never below 0.
3. **Clicks.** A click on a final-file row selects it (even outside the queue); ↑/↓ move through the queue only, wrapping. After an approval the next open row is selected, searching forward and wrapping.
4. **Group approve.** Ctrl+Enter approves every open orange row with the current row's reason and moves to the next open row.
5. **Enter icon.** Montserrat has no `↵`; the key hints use `Icons.keyboard_return`.
6. **Finish toast.** The guide's toast text names the saved file; no file exists before S25, so it says `Yoxlama tamamlandı`.
7. **Excel re-read.** Red rows come only from F2 edits until S25 writes the draft file and re-reads it (A-024).
8. **Done text colour.** `#555C66` instead of `#7A8089` so approved lines read at 4.5:1 or more.
9. **Money.** Amounts use A-008/A-026 (`8 870,50 ₼`), not the guide's `8,870.50`.
10. **Left rows.** Left rows without a partner in the queue stay white; only the current partner row gets the current colour.
11. **Other-date link.** An employee with no sale on the day is linked to their other-date rows (external ID first, then name key) and shown as `Başqa tarix`; ambiguous matches have no candidate mapping (aliases removed, A-018).
12. **Pane height.** The panes fill the card height (at least 270 px + header); rows are 27 px with half a viewport of padding above and below so the first and last rows can sit on the guide line.
13. **Edit input.** Accepts `1234`, `1234,5`, `1234.50` (at most 13 whole digits, 2 decimals); anything else cancels the edit without a change.

### S24 (control summary, corrected version)

1. **v2 question.** The guide has no corrected-version dialog. It uses the standard dialog; the go-on button is primary (not danger) because v1 is never touched.
2. **When it asks.** Once per check, right after the result shows. A failed save shows a toast and does not ask again; the review stays locked and `Yeni fayl` remains.
3. **Summary look.** 12 px grid text; checks with a 12 px check (okText) or cross (errText) icon; per-status lines indented 16 px; the hash in muted text.
4. **Dialog B.** With allowed red rows, the summary sits under dialog B's lines instead of opening a second dialog.
5. **Dialog actions.** Long button labels wrap to a second line, aligned right, 8 px apart.

### S25 (draft file, approval, recovery)

1. **File label.** The result card says `Yekun fayl hazırdır` once the draft file exists and `Yekun fayl yazılır…` while it is written; a failed write shows the reason in errText with a `Yenidən yaz` button.
2. **Status pill.** `Təsdiqlənməyib` (neutral) until approval, then `Təsdiqlənib` (ok).
3. **Bottom bar.** While approving: `Fayl təsdiqlənir…` (muted); a failed approval shows its reason in errText, ahead of any other status.
4. **Rename lock.** The pencil is hidden while the file is written or approved and after approval.
5. **Backup warning.** A warn-coloured line under the file name when the post-run backup failed.
6. **Recovery dialog.** Standard dialog, one `Aydındır` button (focused), lines for closed dates, deleted files and kept files.

### S26 (file actions, share menu)

1. **Edit lock.** After approval `Excel-də redaktə et` stays visible but disabled with the lock icon.
2. **Share menu place.** The menu opens right under the `Paylaş` button inside the result card, full card width; it closes after a pick or a second tap on `Paylaş`.
3. **E-mail toast.** The guide's `E-poçt qaralaması açılır` gets ` — faylı Ctrl+V ilə əlavə edin`, because a `mailto:` draft cannot carry the file.
4. **Finish toast.** Now the guide's `Fayl təsdiqləndi — indi paylaşmaq olar` (the share menu exists).
5. **Re-read toast.** `Excel-dəki dəyişikliklər oxundu: N məbləğ fərqlidir` (not in the guide).
6. **Bottom bar status.** Two lines at most, cut with an ellipsis; the toast carries the full text.

### S27 (İşçilər)

1. **Inactive employees.** Not listed; the status column only ever shows `Aktiv`.
2. **Empty roster.** One grid row: `Siyahıda hələ aktiv işçi yoxdur.`; no match: `Nəticə tapılmadı`.
3. **Count.** `{n} aktiv` counts all active employees and does not change while searching.
4. **Search icon.** 16 px (the default icon size), muted.
5. **Footer.** The shared grid footer is kept (its item count follows the search).

### S29 (Tarixçə)

1. **⚠ / ✕ marks.** Montserrat has neither glyph: the three count headers show the `warn` / `xcircle` icon (12 px, white) before `Fərq`, `Düzəldilib`, `İcazəli`; the first checkbox shows the two icons (orange, red) after its label.
2. **Date format.** The Tarix column shows the ISO date (`2026-11-03`), so the guide's placeholder `məs. 2026-11` matches it.
3. **Cəmi.** The total the final file shows (with allowed red rows it differs from the computed total), formatted like the rest of the app.
4. **Unknown counts.** `—` for runs saved before the counts existed.
5. **Status pill width.** Scaled down instead of clipped if a label ever outgrows the 200 px column.
6. **Status dropdown.** Bordered like the filter inputs, 12 px text, `Hamısı` first.
7. **Open button.** Icon only (`open_in_new`, 16 px, primary) with the tooltip `Faylı yalnız oxu rejimində aç`.

### S30 (Tarixçə verify and corrected version)

1. **Place of the two buttons.** The guide has neither: they sit on their own right-aligned line above the checkbox row (outlined `Bütövlüyü yoxla` with a tick icon, primary `Düzəliş edilmiş versiya yarat` with a pen icon), so the guide's checkbox row is unchanged and nothing overflows at the smallest window.
2. **Disabled correction button.** Tooltip `Cədvəldən tarixin son yekun versiyasını seçin`.
3. **While verifying.** The button reads `Yoxlanılır…` and is locked.
4. **Report dialog.** The shared 460 px dialog; lines with a 16 px green tick or red cross; failed runs indented in red; export-folder notes under a bold heading.
5. **Correction banner.** The İşçilər info-line style (chip blue, info icon) with an outlined `Düzəliş rejimindən çıx` on the right; hidden inside the full-page review, which has its own bar.
6. **Row selection on Tarixçə.** Kept by the page, so it survives filtering while the row stays visible.
