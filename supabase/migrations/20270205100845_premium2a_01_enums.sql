/*
 * PREMIUM-2a, part 1 of 2: the enum value a series needs (story PREMIUM-2, series with one shared
 * Atlas; Robert, 30 Nov 2026).
 *
 * - reportable_type 'story_series': a series' name is shown to readers on its series page and on
 *   each book's story page, so it is user content that can be reported (CLAUDE.md rule 6).
 *
 * A new enum value can't be used in the transaction that adds it, so it has a migration of its
 * own; 20270205100846_premium2a_02_series.sql uses it.
 */
alter type public.reportable_type add value if not exists 'story_series';
