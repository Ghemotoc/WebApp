/*
 * Migration: the notice a member gets when staff change one of their account details (bundle
 * ADMIN-EDIT; Robert, 28 Nov 2026: "Yes, admins can edit member details", each change with a
 * reason, a staff log entry and a notice to the member).
 *
 * - notification_kind gains 'profile_changed_by_staff': the in-app notice saying which detail
 *   staff changed and why. Like a staff change to a story (S1-E11-08), it can't be switched off.
 * Postgres can't use a new enum value in the transaction that adds it, so the value has a
 * migration of its own; 20270205100833_adminedit1_02_member_details.sql uses it.
 */

alter type public.notification_kind add value if not exists 'profile_changed_by_staff';
