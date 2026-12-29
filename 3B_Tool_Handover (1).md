# GSTR-3B Filing Tool: handover note (latest: 28 December 2026)

## Start here (paste into the new chat, with index.html and this note)

> Continue development of my GSTR-3B Filing Tool. Read the handover note first. Latest changes: one shared invoice record (Invoice_UID), Cumulative 2B screen, Section 17(5) supplier-name rules, filed-month adjustments, the credit note fix, a clearer shared sales register, the CSV date fix, a loading screen, a full Help & guide, removal of the shared folder screen (moving to Supabase), and the GST portal reversal and reclaim statement check. Supabase sign-in and shared database are added; the sales register is not shared yet. I still need to check these on my real data. Ask me the open questions before editing. Fix one item at a time, test it, and keep the existing 3B Workings cell layout and saved browser data compatible. After every change, give me the updated HTML and an updated handover note in this same format.

**File:** `index.html` (2309 lines)
**SHA-256:** `6443a1fba373dd28fa4b6155543baa05d2fc2a3c4d7df7d44c3a3577a928ff78`

## Latest update: client deletion approval workflow (29 December 2026)
- New migration: `supabase_client_deletion.sql`. Run once in Supabase SQL Editor **after** `supabase_approvers.sql`. It creates `client_deletion_requests`, request/list/approve/reject RPCs, and a restrictive visibility policy on `records`.
- Any approved user can request deletion. The client is hidden immediately for the requester; other users retain visibility for 24 hours. Pending requests then hide the client and its related shared records from ordinary users. A 15-second refresh checks visibility while the app is open.
- Main Admins and appointed Approvers can review requests from **Deletion requests**. Approval deletes the shared client, month and client-specific metadata records; rejection restores visibility. Database approval refuses deletion while any saved month is locked.
- Approval also attempts to remove files from the `gst-files` bucket under the client's GSTIN/client-ID folder. This requires the current authenticated role to have Storage delete permission; a failure is surfaced after database deletion and needs follow-up cleanup.
- Approver accounts can still read hidden records through the database policy so they can review/backup requests; the app hides them in the normal client lists. Ordinary users cannot read hidden records through the records REST endpoint.
- **Not tested:** the migration on the real Supabase project, RLS against real accounts, storage delete permissions, 24-hour timing across live sessions, or deletion with real client data. Run the migration and test with a disposable client before using on production data.

## Latest update: menu, e-invoice warning, Help guide (28 December 2026)
**Not pushed to GitHub yet.**
- Menu headings 1. GSTR-1 and 2. GSTR-3B are bigger (`.sg.big`).
- Menu item reads **Sales & e-invoice recon** if e-invoicing applies, else **GSTR-1 filing tool** (`gr1Label`).
- New client field `to` (highest turnover since 2017-18, Rs crore). If above 5 and e-invoicing is off, a warning shows in the forms, Overview and GSTR-1 screen (`einvMsg`). Existing clients need the figure entered.
- Help & guide updated.
- **Tested:** script syntax only. **Not tested:** in a browser.

## Earlier update: GSTR-1 JSON, HSN Excel, template instructions (28 December 2026)
**Not pushed to GitHub yet.** Replace `index.html` in the repo with the updated file.
- Both demo buttons removed from the GSTR-1 screen (`demo()` code is still there, unused).
- Sales Register card: GSTIN, return period, **Generate GSTR-1 JSON** (`g1Build`, `g1Export`, inside `gr1src`). Tables: b2b, b2cl, b2cs, cdnr, cdnur, exp, nil, doc_issue. HSN is not in this file. The older **Download HSN JSON** on the dashboard is unchanged.
- HSN card: **Download HSN Excel** (`hsnExcel`), needs only the HSN Summary.
- New optional sales columns (`AL.x*`): Place of Supply, Document Type, Supply Type, Rate, Reverse Charge, Shipping Bill No and Date, Port Code.
- All three import templates have an **Instructions** sheet (`tplHelp`).
- Rules assumed: B2C large is unregistered inter-state above Rs 1 lakh; unregistered notes are classified by their own value.
- Not generated: advances, amendments, e-commerce operator tables.
- A register synced from the 3B screen may not carry the new columns.
- **Tested:** script syntax; JSON logic with a few sample rows in Node. **Not tested:** the screen or downloads in a browser, the GST offline tool or portal, real data.

## Earlier update: Users window redesigned (28 December 2026)
- Avatar, role badge and buttons per user, in the app theme (CSS block **Users window**). Behaviour unchanged.
- **Tested:** headless Chromium with stand-in users, dark and light. **Not tested:** real database.

## Earlier update: user name is fixed (28 December 2026)
- **Change my name** is removed. Run `supabase_lock_name.sql` once: a trigger on `auth.users` keeps the first name; the owner can still correct it from the SQL Editor. Accounts with no name are asked once.
- **Tested:** the trigger in a local Postgres (PGlite); the page in headless Chromium. **Not tested:** the real Supabase project.

## Earlier update: name and user ID in the audit log (28 December 2026)
- Columns **Name** and **User ID**. Name is the account's `user_metadata.name` (`sbName`); asked once at sign-in if missing, changed with **Change my name** under the log. Earlier entries show the same user's name when known.
- **Tested:** headless Chromium with a stand-in account. **Not tested:** the real Supabase account update.

## Earlier update: edit log with user ID (28 December 2026)
- Settings > Audit log records edits as well as imports, deletions and unlocks, with the signed-in email (`by`). Deletions are red (`tr.audel`). Writes are queued (`auQ`); helpers `logEdit`, `grLog` (GSTR-1 frame).
- Logged edits: remarks, reasons, supplier exemption, reconciliation run, month save and status, new client, Table 6.1 manual entries, GSTR-9 manual figures, column mapping, user approvals and admin rights, GSTR-1 screen uploads and notes. Theme and display settings are not logged.
- The email is written by the app, not stamped by the database.
- **Tested:** headless Chromium with stand-in storage: user column, red rows, CSV column not opened, GSTR-1 upload and Start new. **Not tested:** each edit screen clicked through, real database, real data.

## Earlier update: owner can appoint admins who accept requests (28 December 2026)
- Run `supabase_approvers.sql` once. `is_admin` stays the owner (main admin); new `is_approver` users can only approve or reject **pending** requests.
- Users screen: the main admin has **Make admin** / **Remove admin** on approved users (`set_approver`). Do not re-run `supabase_approval.sql` afterwards: it would undo these rules.
- **Tested:** the SQL in a local Postgres (PGlite) with stand-in auth; the Users screen with stand-in data. **Not tested:** the real Supabase project.

## Earlier update: tracker for the open client only; "Recon Desk" name removed (28 December 2026)
- Overview Compliance Tracker shows only the open client (`trackerHtml`).
- The name GST Recon Desk is removed from the GSTR-1 page; SGST chart colour fixed.
- **Tested:** headless Chromium with made-up clients and the demo data. **Not tested:** real data, the owner's browser.

## Earlier update: GSTR-1 screen uses the app look (28 December 2026)
- The GSTR-1 frame now takes the app's theme, font, cards and buttons (`grSkin`, `grRestyle`, `grFit`). Its own title and Theme button are hidden, the frame has no border or inner scrollbar, and its messages use the app toast. The code inside `gr1src` is unchanged.
- **Tested:** headless Chromium with its demo data: import, totals and reconcile screens; themes Aether, Enterprise Light, Cyber HUD. **Not tested:** real files, the dashboard tab, the other themes, phones, the owner's browser.

## Earlier update: four new theme presets (28 December 2026)
- Settings > Theme presets: 7 Bento Minimal, 8 Frosted Glass, 9 Enterprise Light, 10 Cyber HUD. Colours and card style only; layout unchanged.
- **Tested:** headless Chromium, Enterprise Light overview viewed. **Not tested:** every screen in each theme, the owner's browser.

## Earlier update: four loopholes (28 December 2026)
- Portal file saved online only if it shows the client's GSTIN (`sbOwns`).
- `supabase_locks.sql` (run once): non-admins cannot change, unlock or delete a locked month, or remove audit entries.
- `sbWipe`: removed users' synced copies are erased when they next open the tool; sign-out offers to erase. Unsynced data and downloaded files stay.
- Amount mismatch and probable match are now **Held** as temporary reversal until the remark is set to Matched (answers open question 2; approval claims the 2B figure). Saved months keep their old remarks.
- **Not tested:** the SQL, real files, the real database.

## Earlier update: filed 3B on Import data, required before workings (28 December 2026)
- Import data card **G** uploads filed GSTR-3B PDFs for any month (`ff3b`, `f3bSync`). Upload card removed from GSTR-9; the difference table shows there only when there is data.
- `exportWk` refuses unless the previous month's filed PDF is stored (`f3bNeed`). No override, so a client's first ever return is blocked.
- **Tested:** headless Chromium, the block and release with a made-up stored record. **Not tested:** a real PDF or real workings.

## Earlier update: portal files page, client in top bar (28 December 2026)
- Saved portal files is a page (view `v9`, `sbFiles`) with a table and Download buttons. Fixed: the menu button also ran `go(NaN)`, which blanked the page.
- Top bar `topc` always shows the client and year (mirrors `cchip`); click goes to Overview.
- **Tested:** headless Chromium with stand-in storage. **Not tested:** real bucket, download.

## Earlier update: menu in filing order (28 December 2026)
- Sidebar: Overview; 1. GSTR-1; 2. GSTR-3B (Import, Reconciliation, Dashboard summary); Records; Year end; Data & tools (now with Saved portal files).
- Running a reconciliation opens Reconciliation first, with **Next: Dashboard summary**. `/` focuses client search. Look unchanged.
- Help guide text not updated for the new order.
- **Tested:** headless Chromium, menu order and no page errors. **Not tested:** a real reconciliation run.

## Earlier update: portal files saved to Supabase storage (28 December 2026)
- GSTR-2B, filed GSTR-1, filed 3B PDFs, reversal statement and GSTZen uploads are copied to bucket `gst-files` as `GSTIN/type/file name` (same name replaces). Settings > **Saved portal files** lists and downloads them.
- Run `supabase_storage.sql` once. The bucket is now in use: do not delete it.
- Not covered: uploads inside the GSTR-1 screen iframe. Delete client does not remove these files.
- **Tested:** headless Chromium with stand-in storage. **Not tested:** the real bucket or policies.

## Earlier update: timed auto-save to database (28 December 2026)
- Settings > Data & backup: interval in seconds (`cfg.as`, default 60, 0 = off, minimum 10, per browser). `sbAutoSave` uploads saved records not yet in the database.
- Skipped while loading, on the sign-in screen, or after **Not now** on the upload screen. Unsaved screen work, the GSTR-1 screen and sales register are still not shared. It does not fetch other users' changes.
- **Tested:** headless Chromium with a stand-in database. **Not tested:** the real database.

## Earlier update: faster loading and percentage bar (28 December 2026)
- Five cdnjs libraries and the font no longer block page drawing (`defer`); `libsReady` waits for them before data is shown.
- `sbPull` downloads 6 records at a time.
- `busy(on,text,pct)` shows a bar and percentage. Real for data download, upload and multi-file import; otherwise an estimate that stops at 95%. It can pause while a large file is being read.
- The opening screen shows only the bar and percentage (no text or spinner).
- Overlay now sits above the sign-in screen (z-index 85).
- **Not tested:** real database, real files, the libraries themselves.

## Earlier update: e-invoice applicability per client (28 December 2026)
- Client record field `einv` (false = not applicable; missing = applicable). Asked when adding a client; changed in Client settings.
- When false, `openGr1` sets `window.GR_EINV=false` and the GSTR-1 screen (inside `gr1src`) drops e-invoice upload and reconciliation; Sales Register and HSN checks stay, with their own Excel report (`reportBooks`). Stored e-invoice data is kept.
- **Tested:** headless Chromium with made-up data. **Not tested:** real files, the Excel report contents (library blocked in the test).

## Earlier update: Save to database button (28 December 2026)
- Header button **Save to database** (`sbSaveNow`) uploads anything only in this browser; the header label shows whether clients and months are all in the database (`sbStatus`).
- Reason: the owner's data was not uploaded by the one-time screen (database had no rows).
- **Tested:** headless Chromium with a stand-in database. **Not tested:** upload of the owner's real data.

## Earlier update: Request access and admin approval (28 December 2026)
- Sign-in screen has **Request access** (`sbRequest`, Supabase signup). Admin has a **Users** button (`sbUsers`) to approve, reject or remove.
- Needs `supabase_approval.sql` run once (`is_app_admin`, `access_requests`, `set_access`, `app_rejected`), sign-ups **on** and Confirm email **off**.
- **Never run the old line** `insert into public.app_users select id from auth.users` again: with sign-ups on it approves every requester.
- **Tested:** headless Chromium with a stand-in database. **Not tested:** the SQL or sign-up on the real project.

## Earlier update: Delete client (28 December 2026)
- Settings > Delete data > **Delete client** (`deleteClient`). Refuses if any month is locked; downloads a safety backup; removes months, per-client `meta` keys and the client record, locally and in the shared database. Audit log kept.
- **Tested:** headless Chromium with a stand-in database. **Not tested:** the real database or real data.

## Earlier update: Supabase sign-in and shared database (28 December 2026)
- **Code:** block "Supabase: sign-in and shared storage" at the end of the script (`SB`, `sbEnter`, `sbSave`, `sbPull`, `sbUpload`). `DB.put` and `DB.del` are wrapped; IndexedDB is now a working copy.
- **Database (created by the owner, 2 approved users):** `public.records(store,key,value,rev,updated_at,updated_by)`, `public.app_users`, `is_app_user()`, row level security. `value` holds the record as a JSON string; workbooks are base64 inside it. The `gst-files` bucket is unused.
- **Not shared:** unsaved session, settings, GSTR-1 screen and sales register (`localStorage` `gstRecon.*`), folder handles.
- **Conflicts:** a save checks `rev`; if another user saved first it is refused and the page reloads. Audit log entries are merged. Data is refreshed only on page load.
- **Old browser data:** offered as **Upload to shared database** after sign-in. A client whose GSTIN is already shared is left out.
- **Tested:** headless Chromium with a stand-in for Supabase: sign-in, wrong password, upload, second computer, workbook bytes, conflict, delete, new client. **Not tested:** the real Supabase project, the script against real security rules, real data, large workbooks, restore backup.
- **Next:** share the sales register and GSTR-1 work.

## Earlier update: shared folder removed, moving to Supabase (28 December 2026)
- Removed the startup folder screen, **Server backup** button, folder check before downloads, and the guide section on the shared folder. The stage 1 and stage 2 folder notes below are history; do not build stage 2.
- Download backup, Restore backup and the local folder auto-backup are unchanged.
- **Supabase (not connected yet):** project URL `https://rlmipiswgvvdzztwpckg.supabase.co`; publishable key `sb_publishable_q4JixZYIOKYpMF07Vdd_Zg_L_cCzr32`. Never put the secret key in the file or repo.
- **Owner's decision:** every listed user sees all clients. Email and password login; sign-ups on, with admin approval.
- **Next:** database tables with row level security, login screen, saving to Supabase, import of existing browser data.
- **Tested:** the page opens in headless Chromium with no folder screen. Online libraries were blocked there, so imports and exports were **not** tested.

## Earlier update: speed of scrolling, selection and page loading (28 December 2026)
- **Workings read once per session:** `memoWk` caches `monthFromWk` and `cumRows` results by file content and column mapping (memory only). The real readers are `readMonthWk` and `readCumRows`. The first open after starting the tool still reads every file.
- **200 rows a page** on Detailed reconciliation and Cumulative 2B (`PG`, `pageOf`, `pager`), with Previous, Next and Show all. Search, filters, totals and exports still use all rows. The browser's Ctrl+F only finds rows on the page shown.
- **Remark selection:** the chosen value shows before saving starts (30 ms delay).
- **Loading screen:** no forced 0.3 s minimum, no background blur; pages that took under 0.25 s last time open without it.
- **Timings** in headless Chromium, made-up client (9 months of workings, 900 rows each; 1,500 invoices), before → after: change a remark 1.1 → 0.24 s; filter click 1.4 → 0.15 s; draw results 1.0 → 0.12 s; Annual summary 2.3 → 0.9 s first time, 0.2 s after; Reversal ledger 1.2 → 1.1 s first time, 0.5 s after.
- **Checked:** Reversal ledger, Annual, dashboard and Table 4 preview text is identical before and after; earlier tests rerun. **Not tested:** the owner's computer and real data.
- **Not changed:** the Reversal ledger still draws up to 500 rows at once; no calculation was changed.

## Earlier update: client setting "Purchase Register is the same as GSTR-2B" (28 December 2026)
- Client settings tick box, stored as `prb` on the client record (in backups). Code: `applyPrb`; copied rows carry `from2b`.
- When on, only GSTR-2B is uploaded; PR upload is disabled and every 2B line is booked. Ineligible and 17(5) flags still apply.
- No new temporary reversals arise. Earlier pending ones are **not** reclaimed automatically in this mode (open point).
- Tested in headless Chromium with made-up invoices: saving the setting, run without a PR, switching client. Not tested on real files or the workings export in this mode.

## Earlier update: portal reversal and reclaim statement check (28 December 2026)
- Reversal ledger screen: upload the portal's Electronic Credit Reversal and Re-claimed Statement (.csv or .xlsx). Code: `parseCrs`, `crsUpload`, `crsCompare`, `renderCrs`; saved in `meta` key `crs|<client>`, included in backups.
- Fixed the same day: the file box was hidden by the page style, so no upload control showed. It is now a button (`crsb`), tested by clicking it.
- Compares 4A(5), 4B(2), 4D(1) per return period and tax head, tolerance ₹1. Uses final workings (`GSTR-3B` rows 44, 47, 51, columns H K N Q), else the saved draft. Excel download of the result.
- Also compares the portal closing balance with the Reversal ledger balance up to the statement's last return period, per tax head (`crsBalance`, `crsBalHtml`); notes older reversals, unmatched reclaims and later entries. Tested with made-up ledger entries only.
- Also fixed: draft months in GSTR-9 figures now reduce ITC for credit notes (`monthFromDraft`).
- Tested with the owner's statement (CSV and an .xlsx copy) against made-up workings, and draft months with made-up invoices. **Not tested:** the owner's real workings. Confirm rows 44, 47 and 51 on a real file.
- **Pending (owner asked, 28 December):** read client data back from the shared folder, and set the backup and retrieval folder in Settings. This is stage 2 below; no code written for it yet.

## Earlier update: shared server storage, stage 1 (28 December 2026)
- **File:** `3B_tool_V3.html`. `3B_tool_V2.html` is unchanged; use it if the server folder does not work.
- **Owner's request:** multi-user, client-wise storage on a private server folder. The owner approved the plan below.
- **Done:** startup gate (`Vault.gate`, name and computer name in `localStorage` `gr_user`, folder handle in `meta` key `vault`), creates `clients/`, `_index/`, `_backups/`, read/write check, reconnect prompt, safe write with `.tmp` and `.bak` (`Vault.write`), **Server backup** button writing into `_backups/YYYY-MM-DD/`, exports refused when the folder is unreachable.
- **Not done:** data is still in browser storage. No client folders, client index or lock yet.
- **Next, stage 2:** `clients/<GSTIN>_<Name>/client_3b.json` behind `DB.put/get/all/del`; fixed folder key; `_index/client_master.json`; `client_3b.lock` with `{username, machine, timestamp}`, read-only for a second user, heartbeat, confirmed take-over; revision number checked before each save; `YYYY-MM_` working papers and ARN receipt uploads; **Import from this browser** with count check; audit log per client.
- **Plan limits told to owner:** Chrome/Edge only; browser gives no full path, username or machine name; lock cannot be airtight on a network share; no GSTR-3B JSON is produced; no passwords or encryption.
- **Assumed:** mapped drive, 2 to 10 users, typed name is enough, any user may take over an old lock with confirmation.
- **Tested:** headless Chromium with the browser's private file system standing in for the server folder. **Not tested:** a real mapped or network drive, the real folder picker, opening as a local file (`file://`), two computers.

## Earlier update: full Help & guide (27 December 2026)
- `ABOUT` now covers quick start, where data is kept, when it saves, folder backup, manual backup and restore, moving computers, input files, ITC classification, Cumulative 2B, GSTR-1 screen, locking, routine and troubleshooting.
- `renderAbout` shows only `##` headings, tables and lists; other lines are dropped. Keep new guide text in those forms.
- Keep the guide matching the tool whenever a feature changes.
- **Tested:** the page displays in headless Chromium. The steps in the guide were written from the code, not each clicked through.

## Earlier update: shared sales register, CSV dates, loading screen (27 December 2026)
- **Sales register:** uploaded on the GSTR-1 screen, it is used on Import data by default. The card shows "✔ Uploaded", the file name and line count (`srCard`). A register for another month is not used, and the card now says why.
- **CSV dates fixed (GSTR-1 screen):** `05-11-2026` was read as 11 May. **Upload again any CSV register saved earlier.** The change is inside `gr1src`.
- **Loading screen:** shows on page-changing clicks until the page is ready (at least 0.3 s, at most 10 s). It does not make pages faster.
- **Tested** in headless Chromium with a made-up CSV register: upload, Import data card, reload, loading screen on seven pages; the earlier Invoice_UID tests rerun. **Not tested:** the owner's register file, an .xlsx register through this route, Firefox, Safari, phones.

## Earlier update: shared invoice record, Cumulative 2B, 17(5) rules, credit notes (27 December 2026)
- **Before first use:** click **Download backup** in the old version. If V2 shows no data, use **Restore backup**.
- **Shared record:** `Invoice_UID` = GSTIN | normalised invoice no | FY of invoice date (+ `|CRN` or `|DBN`). Remark and reason are held in `meta` key `uid|<client>`; amounts stay in each month's snapshot.
- **Cumulative 2B** screen (view `v8`): all saved months, plus rows from the loaded workings. Remark and reason edits sync with Detailed reconciliation, and Table 4 refreshes.
- **Auto-flag order:** user's own choice, then Purchase Register ineligible, then 2B "not available" (now also on mismatch lines), then supplier-name keywords (`BLOCK_RULES`, whole words). RCM rows are not auto-flagged. Each supplier has a **never auto-block** tick box on Cumulative 2B.
- **Keyword list:** the owner's message was cut off after `infrastructure` in the Construction group.
- **Rows already saved** in unlocked months are re-flagged when opened, so their totals can change. Locked months are not touched.
- **Reclaims** are now found from earlier saved months as well as the loaded workings.
- **Filed months:** filed rows are not changed. The difference is stored in `meta` key `adj|<client>` against the month after the latest locked one.
- **Not written for filed-month changes:** the 3B Workings (an alert says so), the Reversal ledger screen and its download. Add these by hand.
- **Table 4 preview:** new D(1) line, and a line showing 2B "not available" amounts that are inside B(1).
- **Credit notes** now reduce ITC. A negative Purchase Register line not marked as a debit note is read as a credit note.
- **Matching unchanged:** amount, date and probable matches are still claimed (owner did not answer).
- **Tested** in headless Chromium with made-up invoices: flags, whole-word match, override and re-run, supplier tick box, reason edit, reopening a month, reclaim across two months, filed-month change and reversal, backup contents, reclaim row in a dummy workings.
- **Not tested:** real files, the real 3B Workings template, Microsoft Excel, restore, Firefox, Safari, phones. No second reviewer.

## Earlier update: one sales register for GSTR-1, 3B and GSTR-9
- Upload on either screen (`pushSales`, `pullSales`, `fromDesk`, `toDesk`). GSTR-9 gets it through saved months, so a month must be reconciled (2B and Purchase Register) to reach GSTR-9.
- A register dated in another month than the return month is not pulled; an uploaded one raises a note on the dashboard.
- From the GSTR-1 screen: nature is Taxable if there is tax, else **Exempted** (zero-rated, nil and non-GST cannot be told apart; affects Rule 86B and GSTR-9 Tables 4/5). No POS or billing doc number. Credit notes are lines with negative taxable value.
- **Not connected:** the e-invoice file and HSN summary stay on the GSTR-1 screen; filed GSTR-1 (PDF/Excel) is still uploaded on Import data; GSTR-9 Table 17 uses register lines, not the HSN summary.
- Tested in headless Chromium with demo and made-up data: both directions, wrong month, GSTR-9 figures. **Not** tested on real files.

## Earlier update: GST Recon Desk V4 added (GSTR-1 screen)
- Sidebar **GSTR-1 > Sales & e-invoice recon** (view `v7`). The whole original page is stored as a JSON string in `<script id="gr1src">` and loaded into an iframe by `openGr1`; to edit it, decode that string (or edit the original V4 file and re-embed).
- Only change inside it: the storage key is `gstRecon.v1.<clientId>`. HSN master stays shared. Its recon work is now in the 3B backup (`gr`); restore adds only missing keys. Deleting a client's months does not delete it.
- Old standalone work: **Save progress** in V4, then **Open progress** inside this screen.
- The Sales Register is now shared (see latest update).
- Tested in headless Chromium with its demo data: load, save progress, separate clients, backup contents. **Not** tested: real files, its error report and JSON downloads, restore.

## Earlier update: head-wise totals on the ledger
- `renderLedger`: **Total by tax head** table (Reversed, Reclaimed, Balance by IGST, CGST, SGST, Cess, Total), following the year, status and search filters. Tested in headless Chromium with made-up entries.

## Earlier update: column mapping for the `Cummulative` sheet
- Reported: a friend's October workings had no Cess column and SGST was read as Cess.
- **Map columns** button (ledger screen and Import card F). Saved per heading layout (rows 1-4) in `meta` key `cmap`, included in backups. Code: `CUF`, `cuHead`, `cuCols`, `mapColumns`.
- `exportWk` now writes the `Cummulative` sheet into the same detected or mapped columns.
- Owner's rule: **with Cess by default** (column S). It is left blank only when column S is headed as another item or a total; otherwise the user sets **Not in this sheet** in Map columns.
- Unrecognised headings still fall back to the template columns, so check the mapping for any new layout. Only the `Cummulative` sheet can be mapped; `GSTR-3B` and the other sheets use fixed cells.
- Tested in headless Chromium on made-up sheets and the blank template. **Not** tested on the friend's file.

## Earlier update: ledger shows totals, breakup on click
- `renderLedger`: main table shows Reversed, Reclaimed and Balance totals only; **Breakup** button (or row click) shows IGST, CGST, SGST, Cess and Total. Exports unchanged. Tested in headless Chromium with made-up entries.

## Earlier update: other browsers
- Removed the regex lookbehind in `shiftF` (older Safari would not run the script at all).
- Without `showDirectoryPicker` (Firefox, Safari, phones) the header button downloads a backup; messages and guide reworded. Folder auto-backup stays Chrome/Edge desktop only.
- Tested in Chromium with folder access removed. **Not** tested in real Firefox, Safari or on a phone.

## Earlier update: client-wise set-off and Rule 86B
- **Client settings** button on Overview. Stored as `so:{mode,r86,why}` on the client record (in backups; audit type `settings`). Default for existing clients: equal method, 86B checked monthly.
- **Equal method:** IGST to IGST; rest split equally CGST/SGST, shifted only to avoid cash; then CGST and SGST credit on own heads, then IGST (CGST first, s.49(5)(c)). Unequal closing balances are flagged, not forced equal.
- **Manual method:** entries on the Dashboard summary, Table 6.1 card (`S.man`, saved with the draft). Invalid entries are listed and block the Workings download when auto-fill is on.
- **Rule 86B:** auto (taxable supplies above ₹50 lakh from the Sales Register, else GSTR-1 total), always, or exempt with a reason. Applied as ITC at most 99% per head (manual: 99% of the total). RCM excluded.
- Code: `setoff`, `soNow`, `soF` (Excel formulas J66–N68 and P69), `soBlock`, `clientSettings`. `paySplit` removed.
- Manual checks use the tool's ITC figures; manual values are written to the Workings as numbers.
- **Tested:** 2,00,000 random cases against the limits; 60 cases of the Excel formulas recalculated in LibreOffice; settings, manual entry, blocking and export on the blank template in headless Chromium. **Not** tested on real client data or in Microsoft Excel.
- **To confirm:** if opening CGST and SGST credit differ, should the IGST split be tilted to make closing balances equal?

## Earlier update: reversal ledger amounts doubled / Cess shown wrongly
Reported: a partly reclaimed invoice showed twice the reversal amount, and Cess where there was none.

**Where the ledger gets amounts:** the `Cummulative` sheet of every saved final workings (IGST, CGST, SGST, Cess columns P to S in the template), plus saved entries from draft months.

**Fixed (in code):**
- `tempRows`: if the same supplier, invoice, 2B month and year is in several workings, only the latest one counts. Before, a corrected or split row was added again.
- `cuCols`: Cess handling changed again, see the column mapping update above.
- `ledgerEv`: old saved entries that came only from final-workings months are ignored.
- Expanded ledger row now says which workings and row number each figure came from. Also affects the reversal Excel download.

**Tested:** the real ledger functions run in Node on made-up workbooks, old against new, for the five cases above. **Not** tested in a browser or on the owner's files, so the actual cause in the owner's data is not confirmed.

**Owner to check:** open the tool, open Reversal & Reclaim Ledger, click the wrong invoice and read "Figures taken from". If still wrong, send a screenshot of that and of the invoice's rows in the `Cummulative` sheet.

**Still open (seen in code, not run):**
- `ledgerEv` hides a draft month's reclaim when the same invoice is already in a final workings, until that month's final workings is uploaded.
- Two identical rows inside one workings are still both counted.

## Update: filed GSTR-3B PDF import (added after the first note)
- Annual statement (GSTR-9) screen: **Upload filed 3B PDFs** (next year's April to October).
- Difference = filed PDF minus invoice rows claimed or reversed that month in the latest imported workings. Extra 4(A)(5) goes to Table 13, extra 4(B) to Table 12, above ₹10 per head.
- Needs the next year's final workings, and ideally this year's March workings.
- Code: `parse3B`, `addFiled`, `filedCard`; stored as `meta` key `f3b|client|year|month`, included in backups.
- Tested: PDF reading on the May 2026-27 Power Steel return; difference logic on made-up figures. Not tested in a browser.

## Update: temporary reversal tracker
- Reversal & Reclaim Ledger screen: **Download reversals (Excel)**, with temporary Month-wise and Invoice-wise sheets and a Permanent invoice-wise sheet (`tempRows`, `exportTemp`).
- Reads the `Cummulative` sheet of the saved final workings. The year is inferred from the invoice date and month names.
- Tested on made-up rows only.
- The earlier carried-forward year problem no longer affects months with saved final workings (see latest update).

## Update: GSTR-9 / 9C pop-up
- `annualAlert`, shown on Overview. PAN-level turnover above ₹2 crore: GSTR-9; above ₹5 crore: 9C. "Not applicable" only after the year ends with all 12 months filed for every GSTIN.
- Turnover is `GSTR-3B` H20 of final workings (GSTZen 3.1 figures where imported). Confirm H20 includes exempt and zero-rated supplies.
- Tested on made-up figures only.

## Update: Help & guide
- The built-in guide (`ABOUT`) now lists all features, the new steps and the unfixed errors. Remove the matching warning when an error is fixed.

## Update: wrong partial reclaim on the ledger screen
- A saved reversal entry held figures one column off, and new imports never overwrote it.
- Fix: `cuCols` finds `Cummulative` columns by heading; `ledgerEv` rebuilds ledger entries from the saved final workings. This replaces the earlier "on-screen ledger" known issue for invoices found there.
- Tested on one invoice row copied from a screenshot, not on the real workbook.

## Before you lose access to anything
- The HTML file holds **no client data**. Data is stored in the browser (IndexedDB `gstreco`, plus `localStorage` keys `gr_*`).
- In the tool, click **Download backup**. Do this wherever you actually use it: a copy opened from another address or browser may show no data.
- The backup contains client data. Keep it private; development doesn't need it.

## What the tool does
Single-page app, no server. Per client and financial year it:
1. Reads GSTR-2B Excel (`B2B`, `B2B-CDNR`, `B2B-DNR`) and a Purchase Register.
2. Matches them (defaults: 30 days, ₹50).
3. Previews Table 4 and writes an updated copy of last month's 3B Workings.
4. Compares sales with GSTR-1 (PDF or Excel).
5. Keeps a reversal and reclaim ledger, month locks, audit log, backups and a GSTR-9 summary.

Libraries (cdnjs): pdf.js 3.11.174, jsPDF 2.5.1, jspdf-autotable 3.5.31, JSZip 3.10.1, ExcelJS 4.4.0.

## 3B Workings template dependencies (hard-coded)
- `GSTR-3B`: H8 GSTIN, H9 name, W5 year, W6 month; rows 18, 20, 40–51, 66–76; openings H88–N88 written, H91–N91 read; AA11–AD11.
- `Table 4 of GSTR 3B`: I18–K18 written, I21–K21 read.
- `Validation sheet`: C6–C17 (month names).
- `Cummulative` (spelled this way): data from row 5.
- `RCM - Supplies`, `Sales Register`, `Purchase Register`.

## Findings

### Confirmed by running the tool's own functions
1. **FIXED (see latest update). Credit notes added to ITC.** A ₹1,000 tax invoice and a ₹200 credit note give a claim of ₹1,200; it should be ₹800. `t4calc` and `t4Block` ignore the credit note sign, while the Cumulative sheet export applies it. Assumes 2B shows credit notes as positive figures (the export code assumes the same). Also check dashboard totals, the ledger comparison and drafts.
2. **FIXED (see latest update). ITC set-off could force avoidable cash.** Credit IGST 100 and CGST 100; liability CGST 100 and SGST 100. The tool pays 100 SGST in cash, though IGST credit to SGST and CGST credit to CGST needs no cash. It is in `paySplit`, `calcSum` and the J66–N68 formulas written by `exportWk`.
3. **A large amount mismatch is still claimed at the 2B figure.** Books 100 against 2B 5,000 is claimed. The user guide says this is intended.

### From reading the code (not run)
4. **FIXED for non-RCM lines.** A 2B line marked ITC not available was **claimed** if it is an amount, date or probable match, unless the books say ineligible or the remark is changed.
5. `Probable Match` includes GSTIN mismatch, and these are claimed by default.
6. 2B amendments, ISD and import sheets are not read.
7. No IMS handling.
8. The code I read does not write Table 4(D)(1) or 4(D)(2). The workings template may do it by formula.
9. 2B "ITC not available" goes to 4(A)(5) and 4(B)(1). Under Circular 170, section 16(4) and place-of-supply cases belong in 4(D)(2).
10. `calcSum` shows cess cash as zero, and sets a negative net ITC to zero instead of adding it to the liability.
11. The sales figure for cash comes from the GSTR-1 PDF, else the Sales Register; the workings export uses the PDF, else GSTR-1 Excel.
12. CGST/SGST order for IGST: the tool follows s.49(5)(c) (CGST first). A commercial site says the portal allowed either order from early 2026 and withdrew that in April 2026; verify on gst.gov.in.

### Law and portal points to verify on official sources
These come from professional and commercial sites found on 26 December 2026, not from gst.gov.in or CBIC directly.
- Reclaims: show in 4(A)(5) and 4(D)(1); an advisory of 29 December 2025 announced blocking where they exceed the reclaim ledger. Check whether it is now active. https://tickmarks.in/gstr-3b-changes.html
- A proposal would change ITC handling from the April 2027 return (IMS-driven, new Table 4(AA)). Not yet in force. https://cadeveshthakur.com/gstr-3b-lock-april-2027-alternate-mechanism-liability-itc/
- Sites disagree on whether Table 4 ITC is already locked.
- Set-off change: https://www.pgtandassociates.com/post/gstr-3b-cgst-sgst-itc-igst-utilisation-2026

## Open questions for the owner
1. A blank 3B Workings template is in the owner's `gstr3b-workings` skill (`assets/GSTR-3B-workings-template.xlsx`). Sample filled workings, 2B and Purchase Register files are still needed to test the export.
2. For mismatches, claim the 2B figure, the books figure or the lower one? Should probable matches wait for approval? (Now: claimed at 2B figure.)
3. 16(4) and place-of-supply cases are in 4(B)(1), as the owner's rules say. Circular 170/02/2022 puts them in 4(D)(2). Move them? https://www.gstcouncil.gov.in/sites/default/files/2024-06/cir-170-02-2022-cgst.pdf
4. Does your template fill 4(D)(1) by formula?
5. What was the rest of the Construction keyword list, and any groups after it?
6. Do your clients have imports, ISD, amendments, cess or QRMP filing? (Due dates assume monthly, the 20th.)
7. The ledger blocks reclaims after 30 November following the invoice's year. Is that your intended position on temporary reversals? It is open to debate.
8. An invoice "Only in Books" this month can be "Only in Portal" next month if your register holds only that month. It then goes to temporary reversal. Is that handled by your process?
9. Will you run this as a local file or a published page? Folder auto-backup is blocked inside an embedded page.

## Suggested order of work
1. Check this update on one real month, including the downloaded workings.
2. Filed-month adjustments in the workings and ledger screen.
3. Probable-match claims (5) and 4(D)(2) (9).
4. Amendments, imports, ISD, IMS (6, 7).

**Until checked,** compare Table 4 and every auto-flagged supplier by hand before filing.

## Limits of this review
- The page was not run in a browser and no real files were processed.
- The script passes a syntax check.
- These limits describe the first review; later updates above list what was tested.
- The ledger screens, GSTR-9 rendering and export code were only partly read.

## Code (search by name)
- `load2B`: line 377
- `recon`: line 418
- `exportWk`: line 698
- `applyRow`: line 1793
- `blockHit`: line 1780
- `toolPending`: line 1812
- `matchReclaims`: line 1820
- `setInvoice`: line 1835
- `cumData`: line 1859
- `renderCum`: line 1874
- `adjSum`: line 1806
- `t4calc`: line 788
- `t4Block`: line 597
- `setoff`: line 1328
- `soF`: line 1355
- `soBlock`: line 1362
- `clientSettings`: line 1379
- `cuCols`: line 1130
- `ledgerEv`: line 1133
- `tempRows`: line 1526
- `g9Build`: line 1581
- `pullSales`: line 1242
- `srCard`: line 1240
- `go`: line 487
- `Vault`: line 1910
- `Vault.gate`: line 1941
- `Vault.write`: line 1918
- `Vault.snapshot`: line 1955
- `vaultStart`: line 1961
- `parseCrs`: line 1980
- `crsUpload`: line 1996
- `crsCompare`: line 2006
- `renderCrs`: line 2030
- `monthFromWk`: line 1398
- `monthFromDraft`: line 1413
- `crsBalance`: line 2018
- `crsBalHtml`: line 2024
- `applyPrb`: line 2051
- `memoWk`: line 1393
- `readMonthWk`: line 1399
- `readCumRows`: line 1483
- `render`: line 450
- `pageOf`: line 442
- `pager`: line 443
- `cumBody`: line 1890
