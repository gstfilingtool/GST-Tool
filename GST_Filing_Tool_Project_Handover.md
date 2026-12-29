# GST Filing Tool — Complete Project Handover

**Updated:** 28 December 2026  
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

## Staff-wise allocation (feature branch prepared 29-Dec-2026)

- Feature branch: `staff-wise-work-allocation` (not merged to production).
- New sidebar workspace: **Staff Allocation** for Admins; **My Work** for staff.
- Admins/Approvers can assign both GSTR-1 and GSTR-3B together or assign either return separately, by client and financial-year/return-month. They can reassign or unassign work and view staff workload.
- Staff see only their own assigned tasks and can update progress: Assigned, In Progress, Awaiting Review, or Filed. Staff can upload the filed GSTR-1/GSTR-3B PDF directly from My Work; a successful upload automatically marks that allocation Filed.
- The app uses a dedicated `public.staff_allocations` table and RPC functions rather than storing assignments in the general `records` metadata store.
- New migration: `supabase_staff_allocation.sql`. Run it in Supabase SQL Editor **after** `supabase_approval.sql`, `supabase_approvers.sql`, and `supabase_client_deletion.sql`.
- The migration adds restrictive RLS policies for shared client/month/meta records and the private `gst-files` Storage bucket. The `staff_allocation_config.access_restricted` flag defaults to OFF so existing users are not locked out during rollout. After the migration and app deployment, Admins should allocate all required work, then enable **Client access restrictions** in Staff Allocation. Once enabled, staff can read only clients assigned to them, their assigned client-period data, and files belonging to those clients. Staff deletion requests are then limited to allocated clients. Admins can disable the restriction as a rollback.
- Practice Control is Admin-only; staff use My Work. The app clears cached client/month data outside the staff allocation and checks for assignment changes every 15 seconds. Assigning both returns uses one database RPC so both assignments are committed together.
- The staff-allocation SQL migration has not been run against the live Supabase project. Live RLS, Storage, and multi-user testing remains required before production use.
- Staff can submit a new-client request from the existing client form. The request is stored separately and is not inserted into the shared client list until an Admin/Approver approves it.
- Admins/Approvers review pending client creation requests in Staff Allocation. Approval creates the shared client record but does **not** assign it; the client remains unallocated until an Admin explicitly allocates its GSTR-1/GSTR-3B work.
- New RPCs: `staff_request_client`, `staff_list_client_requests`, and `staff_review_client_request`; the migration creates `public.staff_client_requests` with direct table access revoked.
- JavaScript syntax was checked after the app changes. Browser testing and live Supabase verification have not been performed.
- Do not merge to `main` until the user has reviewed the PR, run the migration, and confirmed the test accounts/role behaviour.
