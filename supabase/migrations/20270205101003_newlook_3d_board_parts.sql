/*
 * Migration: the campaign landing page parts the first pass of NEWLOOK-3d left out, so the page
 * matches board A10 of the website new look (approved by Robert on 4 Dec 2026, 19:39 UTC; his
 * standing rule of 5 Dec 2026, 17:01 UTC: the site is built exactly like the approved boards).
 *
 * What it adds:
 *   landing_block_field_rules()   the hero gains an optional note under its buttons (board A10:
 *                                 "Free. From 13 with the age check…"), up to 200 characters, in
 *                                 each language, so staff write the words that are true today
 *   landing_writers_this_month()  for anyone, visitors included: how many writers wrote this
 *                                 month, for the live count's line "3,412 writers · updated every
 *                                 minute"; null while fewer than five wrote, the same "fewer than
 *                                 5" rule as the words total (architecture 1.7.4, 4.1)
 *
 * Who calls it: landing_page_problems() reads the field rules; the public landing page calls
 * landing_writers_this_month() through fetchLandingWritersThisMonth().
 * What it changes for data already saved: nothing. The note is optional, so every saved page
 * still passes its checks.
 */

/* ---------- 1. The hero's note ---------- */

/**
 * landing_block_field_rules: the text fields of every block kind with their limits (S1-E11-14),
 * now with the hero's note under its buttons (NEWLOOK-3d, board A10). The same table is
 * landingFieldRules in src/schemas/landingPages.ts.
 * Inputs: none. Returns one row per kind and field. Errors: none.
 * Where it fits: landing_page_problems().
 */
create or replace function public.landing_block_field_rules()
returns table (block_kind text, field_name text, longest integer, is_required boolean)
language sql
immutable
set search_path = ''
as $$
  values
    ('hero', 'title', 80, true), ('hero', 'intro', 300, false),
    -- BOOKS-A10: the kicker, the violet second line and the two buttons, all optional.
    ('hero', 'kicker', 80, false), ('hero', 'title_accent', 80, false),
    ('hero', 'button_label', 40, false), ('hero', 'member_button_label', 40, false),
    -- NEWLOOK-3d: the note under the buttons, optional (board A10).
    ('hero', 'note', 200, false),
    ('text', 'heading', 80, true), ('text', 'body', 4000, true),
    ('key_dates', 'heading', 80, true), ('key_dates', 'note', 300, false),
    ('who_can_enter', 'heading', 80, true), ('who_can_enter', 'body', 1000, true),
    ('prize', 'heading', 80, true), ('prize', 'body', 1000, true),
    ('how_to_enter', 'heading', 80, true), ('how_to_enter', 'body', 2000, true),
    ('rules', 'heading', 80, true), ('rules', 'body', 1000, false), ('rules', 'link_label', 80, true),
    ('questions', 'heading', 80, true),
    ('featured', 'heading', 80, true), ('featured', 'intro', 300, false),
    ('remind_me', 'heading', 80, true), ('remind_me', 'intro', 300, false),
    ('picture_text', 'heading', 80, true), ('picture_text', 'body', 2000, true),
    ('cards', 'heading', 80, true),
    ('steps', 'heading', 80, true),
    ('quote', 'quote', 300, true), ('quote', 'source', 80, false),
    ('call_to_action', 'heading', 80, true), ('call_to_action', 'body', 300, false),
    ('call_to_action', 'button_label', 40, true);
$$;

comment on function public.landing_block_field_rules() is
  'Internal: the text fields of each landing page block, with their limits (S1-E11-14).';

/* ---------- 2. How many writers wrote this month ---------- */

/**
 * landing_writers_this_month: how many writers wrote this month, Romanian time, for the line
 * under a landing page's live count (NEWLOOK-3d, board A10 "3,412 writers · updated every
 * minute").
 * Inputs: none. Returns the count, or null while fewer than five writers wrote this month, so
 * the line never points at a handful of people. Errors: none.
 * Where it fits: the public landing page (fetchLandingWritersThisMonth), every minute.
 * It reads writing_days, which only its writer may read, so it runs as its owner and returns a
 * count only, never who wrote.
 */
create or replace function public.landing_writers_this_month()
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select case when count(distinct writing_days.user_id) < 5 then null
              else count(distinct writing_days.user_id)::bigint end
  from public.writing_days
  where writing_days.day >= date_trunc('month', public.romania_today())::date
    and writing_days.words > 0;
$$;

comment on function public.landing_writers_this_month() is
  'How many writers wrote this month, for a landing page''s live count; null under five writers (NEWLOOK-3d).';

-- Visitors see the live count too, so anon may call it; it returns a count only.
revoke all on function public.landing_writers_this_month() from public;
grant execute on function public.landing_writers_this_month() to anon, authenticated;
