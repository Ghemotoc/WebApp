/*
 * Migration: the kinds that first readers need (story S1-E3-24; Robert, 28 Dec 2026, 07:44 UTC:
 * "Yes, build it now").
 *
 * In its own file because Postgres can't use a new enum value in the transaction that adds it.
 * - reportable_type 'shared_draft': the fixed copy of a chapter that a writer shares before it is
 *   published. The kind 'chapter' stays for published chapters (Nora, SAFETY, 28 Dec 2026).
 * - reportable_type 'first_reader_answer': one answer of a first reader to one of the three questions.
 * - notification_kind 'first_reader_invited': a writer shared a chapter with this person.
 * - notification_kind 'first_reader_answered': a first reader sent their answers.
 */
alter type public.reportable_type add value if not exists 'shared_draft';
alter type public.reportable_type add value if not exists 'first_reader_answer';
alter type public.notification_kind add value if not exists 'first_reader_invited';
alter type public.notification_kind add value if not exists 'first_reader_answered';
