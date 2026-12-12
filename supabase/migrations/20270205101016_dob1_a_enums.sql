/*
 * Enum value for an account that still needs its date of birth (DOB-1, part a).
 * In its own file because Postgres can't use a new enum value in the same transaction that adds
 * it; the next migration (20270205101017) uses it in account_state() and its tests.
 * - account_status 'birth_date_missing': while the date_of_birth_rules flag is on, a member who
 *   joined with a year of birth reads but can't write until they give the full date on the Finish
 *   account page (board H17; Robert, 9 Dec 2026).
 */
alter type public.account_status add value if not exists 'birth_date_missing';
