# Data requests

Requests to see, move, correct or delete someone's data: the staff log with its deadlines, and the person's own list in Settings (bundle ADMIN-2, part c1; story S1-E11-09, part 09a; screen 8.12; GDPR art. 12). Part c2 adds building and sending the copy (ADR 0012: built in the staff member's browser with the Download my data builders, downloaded by the person signed in); part c3 adds the parent's or guardian's path for under-16s (a check link and a one-time link to the copy, emailed by `server/data-request-parent.ts` to the address in the parental consent).

- `api/dataRequests.ts`: the staff calls (`admin_open_data_request()`, `admin_data_requests()`, `admin_data_request()`, `admin_extend_data_request()`, `admin_ask_data_request_confirmation()`, `admin_close_data_request()`), with the answers checked by zod.
- `api/dataRequestCopy.ts`: the copy's calls (`admin_data_request_export()`, `admin_open_data_request_copy()`, the upload, `admin_finish_data_request_copy()`, `admin_open_data_request_file()`).
- `api/dataRequestParent.ts`: the parent's path: staff ask our server to email a link (`postParentLink()`); the parent's page reads and answers it (`data_request_parent_link()`, `answer_data_request_parent()`, `open_data_request_parent_copy()`), with `hooks/useParentLink.ts`.
- `api/myDataRequests.ts`: the person's calls (`my_data_requests()`, `answer_data_request()`), with the copy's files.
- `api/bannedDeletion.ts` with `hooks/useBannedDeletion.ts`: the deletion a banned person asked for (`admin_banned_deletion()`, `admin_plan_banned_deletion()`, `admin_change_banned_deletion()`; S1-E13-11), shown by `DataRequestBannedDeletion` and `DataRequestBannedDeletionActions` in `components/staff/`.
- `api/bannedContentCount.ts` with `hooks/useBannedContentCount.ts` and `components/staff/BannedContentCount.tsx`: how many banned accounts are past their twelve months, while the nightly job only counts (`admin_banned_content_count()`; S1-E13-12).
- `hooks/useStaffDataRequests.ts`, `hooks/usePersonSearch.ts` (finds the person through the Users look-up), `hooks/useDataRequestWords.ts` and `hooks/useMyDataRequests.ts`.
- `lib/dataRequestDates.ts`: dates in words, days left, the pill colour and the extensions still allowed.
- `lib/dataRequestCopyRules.ts` (why a copy can't be sent yet) and `lib/runDataRequestCopy.ts` (building and sending it, start to finish), with `hooks/useDataRequestCopy.ts`.
- `components/staff/`: `StaffDataRequestsPage` (the list), `NewDataRequestPage` with `NewDataRequestForm` and `DataRequestPersonPicker`, and `StaffDataRequestPage` with `DataRequestDetails`, `DataRequestIdentityPanel`, `DataRequestExtendForm`, `DataRequestCloseForm` and `DataRequestCopyPanel` (with `DataRequestCopyForm`, `DataRequestFiles`, `DataRequestParentLink` and `DataRequestCopiesSent`).
- `components/parent/`: `DataRequestParentPage` at `/data-request/parent`, signed out, with `ParentCheckPanel` and `ParentCopyPanel`.
- `components/MyDataRequestsSection.tsx`, `MyDataRequestRow.tsx` and `MyDataRequestFiles.tsx`: Settings › Data requests (id `data-requests`), shown once the person has a request; the three notices link here.
- Text: `src/locales/{ro,en}/dataRequests.json` (`registerDataRequestsTranslations.ts`).
- The database side: `supabase/migrations/…_admin2_c1_enums.sql` and `…_admin2_c1_data_requests.sql`, then `…_admin2_c2_enums.sql` and `…_admin2_c2_data_request_copy.sql`, then `…_admin2_c3_data_request_parent.sql`; tests `242`, `243`, `244` and `e2e/data-requests.spec.ts`.
