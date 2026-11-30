/*
 * Enum value for a new book in a followed series (PREMIUM-2d; Robert, 30 Nov 2026; board B20
 * "Follow the series brings a notification when a new book joins or a book gets a new chapter").
 * In its own file because Postgres can't use a new enum value in the same transaction that adds
 * it; the next migration (…_premium2d_02_follow_series.sql) uses it.
 * - notification_kind 'series_new_book': "inkwolf added The Lake Under Turda to The Salt Mine
 *   books." Sent to the followers of a series when one of its books joins it, once readers can
 *   see the book.
 */
alter type public.notification_kind add value if not exists 'series_new_book';
