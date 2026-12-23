# Account copy

A banned person downloads a copy of their data from a one-time link in our email, signed out (S1-E13-10; GDPR art. 15 and 20; Laura, LEGAL, and Vera, PRIVACY, 23 Dec 2026). Behind the `banned_account_rights` switch.

- `api/accountCopy.ts`: the person's calls (`banned_copy_link()`, `open_banned_copy()`, and `/api/account-copy/picture` for one picture).
- `api/staffAccountCopy.ts`: the staff calls (`admin_banned_copy()`, `admin_send_banned_copy()`). `api/leftOutItems.ts`: the items that are illegal to share, as both sides read them.
- `hooks/useAccountCopy.ts`: the link, and making the ZIP in this browser with Download my data's `buildDataExportZip()`. `hooks/useStaffAccountCopy.ts`: the staff side.
- `components/`: `AccountCopyPage` at `/account-copy#<token>`, `AccountCopyPanel` and `LeftOutItems`. The staff panel is `src/features/staff/components/users/AccountDataCopy.tsx`.
- `lib/leftOutItemName.ts`: names an item by its place, never by its words.
- Text: `src/locales/{ro,en}/accountCopy.json`; the staff panel's text is in `staff.json` (`users.dataCopy`), the email's in `email.json` (`notificationEmails.accountCopy…`).
- The database side: `supabase/migrations/…_s1_e13_10_banned_account_data_copy.sql`; tests `623` and `e2e/account-copy.spec.ts`.
