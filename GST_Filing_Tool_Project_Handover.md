# GST Filing Tool — Complete Project Handover

**Updated:** 29 December 2026 (latest authoritative update)  
**Repository:** [gstfilingtool/GST-Tool](https://github.com/gstfilingtool/GST-Tool)  
**Live site:** https://gstfilingtool.github.io/GST-Tool/  
**Production branch:** `main`

> This document is the project-level handover for future development conversations. It supplements the existing `3B_Tool_Handover (1).md`; that older, detailed technical handover must be preserved and not overwritten. Where this document describes the recent workflow changes, use it as the current product-direction record. Before changing calculations or technical behaviour, inspect the current repository code and relevant older handover notes.

---

## 1. Working and approval rules

1. Never push directly to `main`, merge a pull request, or delete a branch without the user's explicit approval.
2. Make changes on a separate feature or documentation branch.
3. Before merging, explain exactly what changed and provide the branch/PR for review.
4. Work one item at a time. Avoid unrelated refactoring.
5. Preserve existing GST calculations, Excel formulas, workbook layouts, client-wise data, browser/local data, uploads, templates, backups, restores and exports unless a change is explicitly requested.
6. Do not claim browser testing, real-file testing, portal validation or production verification unless it was actually performed.
7. After a change, report what was changed, what was tested, what was not tested, and any user action still required.
8. Keep the handover current whenever the product workflow or important project status changes.

## 2. Repository and deployment

- GitHub repository: `gstfilingtool/GST-Tool`
- Live site: https://gstfilingtool.github.io/GST-Tool/
- Production branch: `main`
- Main application entry point: `index.html`
- Existing detailed technical handover: `3B_Tool_Handover (1).md`
- This document: `GST_Filing_Tool_Project_Handover.md`

GitHub Pages serves the production branch. A successful merge to `main` does not mean the live deployment has been browser-tested; allow Pages to deploy and verify the live site separately.

## 3. Product identity and attribution

- Product name shown to users: **GST Filing Tool**.
- Developer attribution must appear only at the very end of Help & Guide, with the exact text: **Developed by Navaneeth A K**.
- Do not place the developer's name elsewhere in the app UI, loading screen, page title, or other help sections.

## 4. Current filing workflow — product source of truth

The tool should follow the practical return preparation sequence below.

### A. GSTR-1 — sales and outward supplies

1. Open the relevant client and return period.
2. Upload the Sales Register using the prescribed template.
3. Complete or import the HSN summary/details in the supported format.
4. Review the sales data and applicable validations.
5. Generate the GSTR-1 JSON.
6. Upload/use the generated JSON in the GST portal/offline utility and complete filing there.

The GSTR-1 stage must be presented before the GSTR-3B stages in the filing flow.

### B. GSTR-3B — import purchase data

1. Upload the Purchase Register (PR) using the prescribed template.
2. Upload GSTR-2B downloaded from the GST portal.
3. Apply the required reconciliation tolerances/settings.
4. Check that the correct client and return period are selected.

**Previous month's filed GSTR-3B workings:** upload/provide the previous filed month's workings as the opening/carry-forward source as required by the existing workbook process. This should not be duplicated as a repeated top-level dashboard action. Preserve the existing workbook structure and carry-forward logic.

### C. Invoice-wise reconciliation

1. Click **Invoice-wise Reconciliation**.
2. Match Purchase Register invoices with GSTR-2B invoice-wise.
3. Review the reconciliation results and remarks/statuses.
4. Reconciliation completion should be clearly shown.

Important separation of responsibilities:

- Running invoice reconciliation must only perform invoice matching and display/open the reconciliation results.
- It must not generate, overwrite or silently modify the GSTR-3B Workings workbook.
- Do not combine reconciliation and workings generation into one action.

### D. Generate GSTR-3B Workings

1. After reconciliation has been reviewed/completed, use the separate **Generate 3B Workings** action.
2. Use the reconciled data and the previous filed month's workings as the appropriate source.
3. Populate the existing 3B workbook sheets/cells and preserve formulas, formatting and layout.
4. Review the generated workbook before filing the return on the GST portal.

The UI should make this a distinct stage after invoice-wise reconciliation.

### E. Overview / Filing Centre

The Overview Filing Centre should provide the principal actions:
- **File GSTR-1**
- **File GSTR-3B**
- **View GSTR-9**

Avoid exposing obsolete or duplicate upload shortcuts on the Overview when the same task belongs inside the relevant filing workflow.

## 5. RCM — existing workbook mapping

The user confirmed that the working sheet already contains the RCM structure. The requirement is to map the working data into the existing sheet correctly — not to create a separate RCM calculator or duplicate RCM entry system.

The existing RCM working needs to carry these fields into the appropriate existing cells/columns:

- RCM Taxable Value
- Type of RCM
- Rate
- IGST
- CGST
- SGST
- Cess

Rules:
- Inspect the existing workbook and its headers/formulas before changing mapping.
- Reuse the existing `RCM - Supplies` sheet and its layout.
- Preserve existing formulas, formatting, cell references and GST-head-wise treatment.
- Do not create duplicate RCM rows or a parallel calculator.
- Verify that the taxable value, RCM type, rate and tax-head amounts land in the correct existing locations.
- Test with a representative workbook before claiming the mapping is correct.

## 6. GSTR-9 annual statement — Excel traceability requirement

The user reported that the annual statement GSTR-9 Excel download was not adequately traceable to supporting details.

Required outcome:
- The annual statement should remain in its intended structure.
- Supporting transaction/detail data should be included in separate worksheets in the same downloaded Excel workbook.
- Relevant annual statement amounts should be calculated or linked using Excel formulas that refer to those supporting worksheets.
- The workbook should allow a reviewer to inspect the supporting rows and trace how the annual amount is derived.

Do **not** substitute direct hyperlinks for formula-based traceability. A clickable hyperlink is not the requested solution. Do not hardcode the final amounts where formulas should derive them from supporting sheets.

Before modifying:
1. Inspect the current GSTR-9 export code and all relevant source data.
2. Identify each annual statement figure and its supporting source.
3. Define the supporting sheets and formula relationships.
4. Preserve existing GSTR-9 calculations and presentation.
5. Test formulas and references in a spreadsheet engine where possible, and clearly state any limitations.

## 7. Completed GitHub changes and pull requests

The following pull requests were recorded as merged into `main`:

| PR | Change | Recorded status |
|---|---|---|
| #1 | GST workspace UI redesign | Merged |
| #2 | Fix Overview null button handlers / blank Overview | Merged |
| #3 | RCM workings mapping | Merged |
| #4 | GST filing workflow workspace updates | Merged |

Latest recorded production merge:
- PR #4: **Apply GST filing workflow workspace updates**
- Merge commit: `6feac791574916581f23f7458d5e936649486de8`
- Recorded `main` HEAD after merge: `6feac791574916581f23f7458d5e936649486de8`

These details are the latest known status from the project handover. Verify current GitHub state before relying on them for a new release or branch operation.

### Workflow changes included in PR #4

- Reordered the GSTR-1 sales stage ahead of GSTR-3B stages.
- Clarified the GSTR-3B import, invoice reconciliation and workings-generation stages.
- Renamed the action to **Generate 3B Workings**.
- Clarified that invoice reconciliation only matches invoices and opens the results; it does not generate or change 3B Workings.
- Clarified the previous month's filed workings as the carry-forward/opening source.
- Removed duplicate previous-month workings upload shortcuts from the dashboard/sidebar.
- Updated the Overview Filing Centre action to **File GSTR-3B**.
- Documented the existing RCM fields in the existing `RCM - Supplies` sheet and preserved the existing mapping/formula approach.

A syntax check of the relevant inline JavaScript passed during that work. A full browser test and real Excel-file integration test were not completed as part of that change.

## 8. Branch status known at last review

| Branch | Last known status | Guidance |
|---|---|---|
| `main` | Production branch | Keep |
| `gst-filing-flow-workspace` | PR #4 merged | Safe to delete only with approval |
| `feature-rcm-workings-mapping` | PR #3 merged | Safe to delete only with approval |
| `fix-overview-null-button-handlers` | PR #2 merged | Safe to delete only with approval |
| `ui-redesign-gst-workspace` | PR #1 merged | Safe to delete only with approval |
| `fix-gst-workflow-card-order` | One unique commit observed; no matching PR found at last review | Keep until inspected |

No branches had been deleted at the last recorded review. Merged feature branches may be cleaned up only after the user explicitly approves. Do not assume `fix-gst-workflow-card-order` is merged; inspect its diff/history first.

## 9. Existing technical handover and application safeguards

The older `3B_Tool_Handover (1).md` contains extensive technical history for the 3B tool, including:
- Workbook sheet names and hard-coded cell dependencies.
- Reconciliation and ITC handling.
- Cumulative 2B and reversal/reclaim ledger.
- Client-wise data, audit log, backup/restore and Supabase notes.
- GSTR-1 integration and GSTR-9 data sources.
- Known limitations and open questions.
- Testing history and code search references.

Read that file before changing any of those existing features. Do not treat historical statements in it as proof that the current production branch still has exactly the same code; inspect the current source.

General safeguards:
- Do not change tax calculations while making UI/navigation changes.
- Do not break saved browser data or existing backups.
- Do not rename/remove workbook sheets, headings or cells without checking dependencies.
- Do not silently change reconciliation matching or ITC classification rules.
- Do not expose credentials, private client data, GSTINs or backup contents in commits, issues or handover notes.
- Treat real return filing and portal validation as separate from local code tests.

## 10. Testing checklist for future changes

### UI and workflow
- [ ] Overview loads without a blank screen or console errors.
- [ ] Filing Centre actions navigate to the correct screens.
- [ ] GSTR-1 appears before GSTR-3B in the filing sequence.
- [ ] Sales Register and HSN inputs work with representative files.
- [ ] PR and GSTR-2B uploads work for the selected client and period.
- [ ] Invoice reconciliation displays results and does not generate workings.
- [ ] Generate 3B Workings is a separate action and works after reconciliation.
- [ ] Previous-month workings carry-forward is correct.
- [ ] Help & Guide developer credit appears only at the very end.

### Excel and GST workings
- [ ] Existing workbook sheet names and structure remain intact.
- [ ] RCM Taxable Value, Type of RCM, Rate and tax-head amounts map to the existing RCM sheet.
- [ ] Existing formulas and formatting are preserved.
- [ ] Generated workbook opens in Excel or a compatible spreadsheet engine.
- [ ] GSTR-9 supporting worksheets are included in the same workbook.
- [ ] GSTR-9 annual amounts use formulas to derive values from supporting sheets, not direct hyperlinks as a substitute.
- [ ] Formula references and totals reconcile to source details.

### Data safety and regression
- [ ] Existing client data remains accessible.
- [ ] Backup and restore still work.
- [ ] Existing templates and exports still work.
- [ ] No unrelated calculations or workflows have changed.
- [ ] Test results distinguish sample data from actual client files.

## 11. Pending priorities

1. **GSTR-9 formula-driven Excel traceability** — inspect the existing export and implement supporting sheets with formula-linked annual amounts.
2. **Real-file verification of RCM mapping** — use a representative existing 3B Workings template and confirm all RCM fields map correctly.
3. **End-to-end filing workflow test** — test GSTR-1, PR/2B upload, invoice reconciliation, separate workings generation and carry-forward with representative files.
4. **Loading screen review** — the earlier request was to improve the initial loading screen because only the bar and percentage were visible. Confirm the current live behaviour and expected presentation before changing it.
5. **Branch cleanup** — inspect `fix-gst-workflow-card-order`; ask for explicit approval before deleting any merged branches.

## 12. How the next development session should begin

1. Read this project handover.
2. Read the existing `3B_Tool_Handover (1).md` for detailed 3B technical history.
3. Fetch the current `main` version of `index.html` and verify the current branch/PR state.
4. Ask which pending item the user wants to work on if they have not specified one.
5. Make one focused change on a separate branch.
6. Run the strongest available syntax, logic, browser and workbook tests for that change.
7. Show the exact change and limitations.
8. Wait for explicit approval before merging to `main`.

---

**End of project handover.**

---

## Practice Control rules (merged to `main` with user approval, 29-Dec-2026)

- Control starts with the January 2027 filing month (December 2026 return period). Earlier periods are not tracked.
- The filing schedule shows only the next filing month. It moves forward once the GSTR-3B due date (20th) has passed.
- An unfiled return moves to Overdue returns once its due date passes; after 30 days it is marked long pending.
- Assumes monthly filers. QRMP is not handled.
- Practice Control has a client search. Clicking a client name opens its GSTR-1 and GSTR-3B tiles for upload or viewing.
- Admins get an in-app alert once a day (again if the list grows) while returns are past due. No email is sent.

## Latest authoritative handover — 29 December 2026

This section supersedes the older staff-allocation rollout notes above where they conflict. It records the latest merged application state and the remaining manual Supabase/deployment checks. The older 3B technical handover remains a separate document and must be preserved.

### Current repository state

- Repository: `gstfilingtool/GST-Tool`
- Production branch: `main`
- Application: `index.html`
- Live site: https://gstfilingtool.github.io/GST-Tool/
- Latest confirmed change: PR #13 merged on 29-Dec-2026.
- Latest confirmed merge commit: `26aa68cb2038af5582a16142c778ea9558460338`
- PRs #1 through #13 are recorded as merged. Verify GitHub before assuming Pages deployment or live browser behaviour is complete.
- No claim is made here that the latest site was browser-tested after PR #13.

### Complete merged change history

| PR | Change | Merge commit / notes |
|---|---|---|
| #1 | GST workspace UI redesign | Merged |
| #2 | Fix Overview null button handlers / blank Overview | Merged |
| #3 | RCM workings mapping | Merged |
| #4 | GST filing workflow workspace updates | Merged; workflow stages clarified |
| #5 | Add complete GST Filing Tool project handover | Merged; added this project-level handover |
| #6 | Add GST internal controls and exception reporting | Merged initially; later user requested removal of the visible Internal Controls tab/workspace while retaining useful validation checks in the backend. Confirm current UI/code before further changes. |
| #7 | Supabase-backed client deletion approval workflow | Merged; requester-side hiding, approval by any Admin/Approver, rejection/restore, 24-hour visibility behaviour and locked-month safeguards were included. PR notes record that the migration was manually applied; test with disposable clients before relying on live multi-user behaviour. |
| #8 | Practice Control dashboard and filed-return document tracking | Merged; Admin-facing practice dashboard, client/month GSTR-1 and GSTR-3B filed PDF upload, ARN capture and filing status tracking. A return is counted Filed only after the required PDF and ARN are saved. |
| #9 | Secure staff-wise allocation and client approval workflow | Merged; introduced Staff Allocation for Admins/Approvers, My Work for staff, return-period allocation, staff progress updates, filed PDF upload, new-client approval requests and Supabase access restrictions. |
| #10 | Bulk multi-year and multi-month staff allocation | Merged; Admin can allocate multiple FY/month combinations in one operation. |
| #11 | Staff-wide allocation expiry dates | Merged historically, then superseded and removed by PR #12. Do not restore the staff-wide expiry model. |
| #12 | Replace staff-wide expiry with client responsibility and monthly substitutes | Merged; client-level primary responsibility, optional responsible-until date, and temporary client/FY/month substitute assignment with return-type scope. |
| #13 | Fix staff client visibility after responsibility allocation | Merged; old monthly allocation rows no longer override the current client-level owner; same access logic applied to month records and GST file downloads. |

### Current access and allocation model — source of truth

The current model is **client-level primary responsibility plus optional monthly substitutes**. The old staff-wide validity model is obsolete.

#### Primary responsibility

- Admin/Approver assigns one primary staff member to a client.
- Primary responsibility applies across that client's financial years and filing months.
- Admin may optionally set a **Responsible until** date.
- If no end date is set, responsibility continues until changed.
- Primary owner is responsible for both GSTR-1 and GSTR-3B unless a month-specific substitute scope changes who handles a particular return.
- Responsibility and substitute management are Admin/Approver controls.

#### Monthly substitute

- Admin selects the client, financial year, return month, substitute staff member and return type.
- Return type defaults to **Both GSTR-1 and GSTR-3B**.
- Admin can instead select **GSTR-1 only** or **GSTR-3B only**.
- Substitute is limited to that client and selected FY/month; it does not replace the primary owner permanently.
- After that month, primary responsibility resumes unless another substitute is assigned.
- Example: if Staff C is assigned only GSTR-3B for Client 1 in January, the primary owner continues GSTR-1 for January and resumes both returns from February.
- Existing filing statuses, uploaded documents, ARNs and task history must be preserved when responsibility is changed.

#### Staff and Admin visibility

- Admin/Approver can see the practice-wide client list and manage primary owners/substitutes.
- Staff should see only clients/work to which they currently have access; they must not see other staff's allocations or unrelated clients.
- Staff use **My Work** for their assigned work. Practice Control and allocation management are Admin/Approver-only.
- New-client creation is request-and-approval based: staff can submit a request, but the client is not added to the shared client list until an Admin/Approver approves it. Approval does not automatically assign the client; Admin must allocate responsibility.
- Client deletion is request-and-approval based. A staff member's request must not directly delete the shared client; an Admin/Approver reviews it. Preserve the 24-hour requester/other-user behaviour and existing protections as implemented.
- The **Staff-only access / Client access restrictions** setting must be enabled for database-level staff isolation to take effect. Verify the exact current label in the UI.

### Staff visibility bug and PR #13 fix

The reported issue was that a staff member allocated only one client could still see all clients in the main client list.

Root cause identified in the SQL access functions:
- Legacy `staff_allocations` rows were still being treated as a valid access grant even after a client had a new client-level primary owner.
- Historical month-level allocations could therefore continue exposing clients after responsibility had changed.

PR #13 added `supabase_fix_client_visibility.sql`, which updates:
- `staff_can_access_client(text)`
- `staff_can_access_month(text)`
- `staff_can_access_gst_file(text)`
- The restrictive Storage policy for the private `gst-files` bucket.

The new rule makes the current primary owner or applicable monthly substitute the authority for clients already moved to the client-responsibility model. Legacy allocation access remains only for clients that have not yet been moved to client-level responsibility. The change does not intentionally alter filed return PDFs, ARNs, filing status or task history.

**Important:** PR #13 is merged in GitHub, but its SQL migration is a separate manual Supabase step. It has not been confirmed as run in the live Supabase project in the latest conversation.

### Supabase migrations and rollout notes

Relevant migration files currently in the repository include:

- `supabase_approval.sql`
- `supabase_approvers.sql`
- `supabase_client_deletion.sql`
- `supabase_staff_allocation.sql`
- `supabase_staff_bulk_allocation.sql`
- `supabase_staff_client_responsibility.sql`
- `supabase_fix_client_visibility.sql`

Migration intent / order:
1. Existing approval and approver setup must be present: `supabase_approval.sql`, then `supabase_approvers.sql`.
2. Client deletion approval setup: `supabase_client_deletion.sql`.
3. Initial staff allocation schema and policies: `supabase_staff_allocation.sql`.
4. Bulk FY/month allocation RPC: `supabase_staff_bulk_allocation.sql`.
5. Current client-level responsibility and monthly substitutes: `supabase_staff_client_responsibility.sql`.
6. Latest client visibility correction: `supabase_fix_client_visibility.sql`.

Operational cautions:
- Do not blindly rerun old migrations or the obsolete `supabase_staff_allocation_validity.sql`; PR #12 replaced the staff-wide expiry model and removed that obsolete migration from the current project tree.
- The user runs SQL manually in Supabase SQL Editor. A GitHub merge does not execute SQL against Supabase.
- The user has previously reported successful SQL execution for allocation-related work, but the exact live migration state should be checked with the user or verified in Supabase before making assumptions.
- **Next required database action:** run the complete `supabase_fix_client_visibility.sql` from `main` once, after `supabase_staff_client_responsibility.sql`, if it has not already been run.
- The visibility migration updates database functions and recreates the restrictive Storage policy; it does not migrate or delete client filing data.
- Keep the staff-only access setting enabled after allocations have been checked. If disabled, the RLS functions intentionally allow broad access.
- After applying the latest SQL, have the affected staff member sign out and back in, then refresh the app. Test with separate Admin and Staff accounts and at least two clients with different primary owners.
- Verify both the main client list and My Work, and test access to a client's month records and uploaded GST PDFs.
- Do not state that live RLS/Storage isolation is verified until these tests pass.

### Practice Control — current recorded behaviour

- Practice Control is a separate Admin-only workspace/tab, not part of the ordinary Overview.
- The tracked filing schedule starts with the January 2027 filing month (December 2026 return period); earlier periods are not tracked by this feature.
- The schedule shows the next filing month and advances after the GSTR-3B due date (20th) has passed.
- An unfiled return becomes overdue after its due date and is marked long-pending after 30 days.
- Current implementation assumes monthly filers; QRMP is not handled.
- Admin can search clients; selecting a client opens GSTR-1 and GSTR-3B document tiles for the relevant month.
- Filed return PDF and ARN are recorded per client/month. Filing status is based on the required document and ARN being saved.
- Admin receives an in-app overdue alert once daily, with another alert if the overdue list grows. No email alert is sent.
- Confirm current code and due-date assumptions before changing this behaviour.

### GSTR filing workflow and RCM — retained requirements

- GSTR-1 is the first filing stage: Sales Register template, HSN details, review/validation, JSON generation, then portal/offline-utility filing.
- GSTR-3B follows: PR template, portal GSTR-2B, invoice-wise reconciliation, then the separate **Generate 3B Workings** action using reconciled data and prior filed-month workings where required.
- Invoice-wise reconciliation must not generate or overwrite the GSTR-3B Workings workbook.
- Preserve existing workbook sheets, formulas, formatting and cell dependencies.
- RCM data is to be mapped into the existing `RCM - Supplies` sheet, not a parallel calculator. Required fields include RCM Taxable Value, Type of RCM, Rate and IGST/CGST/SGST/Cess amounts.
- GSTR-9 formula-driven supporting-sheet traceability remains a pending product requirement; inspect the current export before implementation.

### Other product/UI decisions recorded

- Product name remains **GST Filing Tool**.
- Developer attribution **Developed by Navaneeth A K** belongs only at the very end of Help & Guide; nowhere else in the app.
- The user requested removal of the visible Internal Controls tab/workspace as unnecessary. Useful validation checks may remain in backend logic; do not reintroduce a separate Internal Controls tab without asking.
- The user prefers one focused change at a time and wants explicit approval before any merge/push to production.
- Do not claim a push, merge, SQL execution, deployment or test succeeded unless the relevant tool/user confirmation supports it.

### Current pending actions / priorities

1. **Run or confirm the latest Supabase visibility migration** `supabase_fix_client_visibility.sql` after the responsibility migration.
2. **Test staff isolation** with a staff account assigned to exactly one client while another client belongs to a different staff member. Check main client list, My Work, client-period records and GST file access.
3. **Verify Practice Control** with a test client and filing PDFs/ARNs; confirm dashboard counts and overdue handling.
4. **End-to-end filing regression test** for GSTR-1, PR/2B upload, invoice reconciliation, separate 3B Workings generation and previous-month carry-forward.
5. **GSTR-9 formula-driven traceability** in the downloaded Excel workbook.
6. **Real-file verification of RCM mapping** against the actual 3B workbook template.
7. **Loading screen review** — earlier concern was that only the progress bar and percentage were visible; inspect current live behaviour before changing.
8. **Branch cleanup** — do not delete merged or unmerged branches without explicit approval.

### Required start-of-session procedure

1. Read this latest project handover and the separate `3B_Tool_Handover (1).md`.
2. Inspect current `main`, current PRs and the current `index.html`; do not rely on old branch notes as proof of current code.
3. Confirm whether the latest Supabase migrations have been run before diagnosing database behaviour.
4. Make one focused change on a separate branch.
5. Run appropriate syntax/logic checks and, where applicable, browser and workbook tests.
6. Report exactly what changed, what was tested, what remains untested and any manual SQL/deployment action.
7. Wait for the user's explicit approval before merging to `main` or pushing production changes.

### ITC reconciliation assistance — feature branch pending approval (29 December 2026)

**Branch:** feat/itc-reconciliation-assist

- Existing invoice identification was inspected before changes. The tool already has normalized invoice-number matching, GSTIN/invoice-number probable-match passes, date and amount tolerances, editable remarks, supplier-name Section 17(5) rules, PR/2B ineligibility flags, RCM separation, Cumulative 2B, temporary reversal/reclaim tracking and the GST portal reversal/reclaim statement comparison. These were retained rather than duplicated or rewritten.
- Added contextual **Review guidance** for reconciliation rows: amount/date mismatch, probable match, only-in-books, only-in-portal, matched, ineligible, Section 17(5), RCM and reclaim rows. Guidance is advisory only; it does not change remarks, eligibility, tax amounts or filing treatment.
- Added an **ITC review before 3B workings** summary showing match exceptions, permanent/blocked rows, identified reclaims and RCM invoices. It is a review aid and does not block or alter workings generation.
- Added an invoice **History** line in Cumulative 2B, showing the invoice's recorded state across saved periods. This is derived from existing saved month records; it does not create a new ledger or alter saved data.
- Added a **Review Guidance** column to the reconciliation Excel download. Existing columns and source amounts are retained; the remark dropdown remains on the Remarks column.
- **Logic test:** embedded JavaScript syntax parsed successfully. A synthetic PR/GSTR-2B fixture exercised six cases: exact match, amount mismatch, date mismatch, probable match, only in books and only in portal. Each row received guidance; Section 17(5) and RCM guidance were also checked.
- **Not yet tested:** uploading actual XLSX Purchase Register and GSTR-2B files in a browser, Excel export opened in Excel, full GSTR-3B workbook generation, or the user's real client data. The sample test used representative invoice rows in memory, not a real workbook upload.
- No Supabase migration or client-data change is required for this feature. The changes are confined to index.html.
- Do not merge this branch until the user approves the PR. If the user supplies anonymised PR and GSTR-2B sample workbooks, run a file-format and browser regression test before production use.
---

**End of latest authoritative project handover — 29 December 2026.**


---

## Latest access correction — 29 December 2026

### Required behaviour

A client-level primary allocation grants the assigned staff member full access to that client's GST records across all financial years and periods:
- Historical saved client and return data.
- Current return periods and all existing workings/reconciliation records.
- Future periods as they are created.
- Client-related metadata and GST documents, subject to the database access functions.

A monthly substitute remains a period-specific task assignment; it does not replace or remove the primary owner's client-wide access.

### Code correction in `fix/allocated-client-full-data-access`

- Removed the browser-side filtering that treated rows returned by `staff_list_allocations` as the complete list of periods a staff member may access.
- The browser now treats Supabase Row Level Security (RLS) as the source of truth. `sbPull()` receives only authorised shared records; records no longer authorised by RLS are removed through the existing shared-record refresh process.
- This prevents a primary owner from losing historical periods merely because those periods do not have a current task-allocation row.
- Preserved local-only unsynced data so the existing backup/upload flow is not broken.
- Staff-scope refresh now compares both task allocations and the RLS-visible client list, so a newly allocated client can be detected even when it has no task rows yet.
- No GST calculations, workbook structures, return data, or Supabase records are changed by this browser-side correction.

### Supabase requirement

The existing `supabase_fix_client_visibility.sql` remains required after `supabase_staff_client_responsibility.sql`. It defines the database-side access rules for primary owners, monthly substitutes and GST-file storage. GitHub changes do not execute this SQL. Confirm whether it has been run in the live Supabase project; if not, run the current file from the approved branch after checking the prerequisite migrations.

### Testing and rollout status

- Source-level replacement was applied to `index.html` on this feature branch.
- Not yet verified against the live Supabase project or with separate Admin/Staff accounts.
- Required test: allocate a client with historical saved months to a staff member; confirm they can open the client and every past period, save/open current-period data, and create/open a future period. Confirm another staff member cannot access it. Also verify the primary owner retains access when a monthly substitute is assigned.
- Do not merge until the PR is reviewed and the user explicitly approves it.


## My Work pending-only filing windows (December 2026 update)
- Staff My Work shows only unfiled allocated return tasks whose filing window has opened; future return tasks are hidden.
- GSTR-1 for a return month appears from the 1st of the following calendar month. If not filed by the 11th, it remains visible as overdue from the 12th.
- GSTR-3B appears from the 12th of the following month, after the GSTR-1 due date. If not filed by the 20th, it remains visible as overdue from the 21st.
- A task with status Filed is hidden from the staff My Work list. Admin allocation/management view remains unchanged.
- This is browser-side display filtering only; no Supabase SQL migration is required. Allocation records and underlying GST data are not deleted or modified.
