/*
 * Migration: the Plans page at /c/plans and the offer banner for visitors (bundle PLANS-1, boards
 * A10b and A10c of the website new look, canvas Versions 61, 64, 67, 68 and 78; copy from the
 * CONTENT copy doc, "Plans" tab, en and ro; Robert, 12 Dec 2026).
 *
 * Why: Robert asked for one page that explains Free, Pro and Premium, says Pro and Premium are
 * coming soon and says every member gets Premium until payments exist; and for a slim lilac strip
 * above the top bar that tells visitors about the early-member offer (Pro free for 12 months for
 * everyone who joins by 31 January 2027; 24 months through an invite link) and links to the page.
 * Website page text comes only from the CMS (CLAUDE.md rule 4), so:
 *   - the page is an information landing page staff edit in Website › Landing pages, with two new
 *     block kinds, Plan cards and Plan table (no prices, no Buy buttons, no earnings row);
 *   - the banner's words are staff-edited promotion lines with an end date, stored in the same
 *     table as the join prompt's promotion line (join_prompt_promotions, board A19), with a new
 *     placement column that says which of the two places a line belongs to. Staff edit it in
 *     Website › Offer banner; it hides itself after its end date.
 *
 * What it adds or changes:
 *   join_prompt_promotions.placement         'join_prompt' (every older line) or 'offer_banner'
 *   promotion_line_now(placement, language)  internal: the live line of one place
 *   join_prompt_promotion_now(language)      now reads the join prompt's lines only
 *   offer_banner_now(language)               visitors: the banner's live line, or null
 *   admin_join_prompt_promotions()           also says each line's placement
 *   admin_save_join_prompt_promotion(...)    takes an optional placement (a new line defaults to
 *                                            the join prompt; a change keeps its placement)
 *   feature flag offer_banner                on from the start; staff switch it in Settings › Flags
 *   landing_block_field_rules()              the fields of Plan cards and Plan table
 *   landing_plan_lines(), landing_plan_card_count(), landing_plan_row_shape(),
 *   landing_plan_problems()                  the publish checks of the two new blocks
 *   landing_block_extra_problems()           now also runs landing_plan_problems()
 *   the page /c/plans                        one published version, en and ro
 *   the banner's lines                       en and ro, until 31 Jan 2027, 23:59 Romanian time
 *   "What do Pro and Premium add?"           gets its "See plans" link, once that FAQ answer
 *                                            exists (bundle OFFER-1) and nobody has edited it
 *
 * How the two new blocks store their words: as plain text fields, one line per item, so the
 * editor's ordinary text boxes edit them and the counters and limits work as for every block.
 *   Plan cards, field "plans":   "## Name | State line | Opening line" starts a card (the opening
 *                                line, such as "Everything in Free, plus:", is optional); every
 *                                line under it is one line of the card's list. 2 to 4 cards. The
 *                                last card is drawn lilac with a plum edge (board A10b: Premium).
 *   Plan table, field "columns": one line per plan, "Name | State line", 2 to 4 lines.
 *   Plan table, field "rows":    "# Group" starts a group; every other line is one feature,
 *                                "Feature | Benefit line | one value per plan | optional tip".
 *                                A value of ✓ (or yes) draws a tick, ✗ (or no) a grey cross, and
 *                                anything else is drawn as words.
 *   Both languages hold the same cards, columns and rows in the same order.
 * The public page parses them in src/features/landing-pages/lib/planBlocks.ts.
 *
 * Safe to run twice: the column, the page and the banner lines are added only when missing; the
 * FAQ link only replaces the exact seeded answer.
 * Who reads it: src/features/landing-pages (the page), src/features/join-prompt (the banner and
 * its staff tab).
 * Tests: supabase/tests/database/522-plans-page-offer-banner.test.sql.
 */

/* ---------- 1. The offer banner's lines live beside the join prompt's ---------- */

-- Step 1a: which place a promotion line belongs to. Every line written before today is the join
-- prompt's (board A19); the offer banner (board A10c) is the second place.
alter table public.join_prompt_promotions
  add column if not exists placement text not null default 'join_prompt';

alter table public.join_prompt_promotions
  drop constraint if exists join_prompt_promotions_placement_known;
alter table public.join_prompt_promotions
  add constraint join_prompt_promotions_placement_known
  check (placement in ('join_prompt', 'offer_banner'));

comment on column public.join_prompt_promotions.placement is
  'Where the line shows: join_prompt (the line in the join prompt for visitors, board A19) or offer_banner (the slim strip above the top bar for visitors, board A10c).';

comment on table public.join_prompt_promotions is
  'kind: platform
Staff-edited promotion lines for visitors, per language, with the moment each starts and ends: the join prompt''s line (board A19) and the offer banner above the top bar (board A10c). Website copy staff edit in Staff › Website; the audit log says who wrote each one.';

-- Step 1b: the live line is looked up by place and language, so the index leads with the place.
drop index if exists public.join_prompt_promotions_language_idx;
create index if not exists join_prompt_promotions_place_language_idx
  on public.join_prompt_promotions (placement, language_code, shows_from);

/*
 * promotion_line_now: the line live now in one place and one language.
 * Inputs: the place ('join_prompt' or 'offer_banner') and the interface language.
 * Returns: the words, or null when no line of that place is live.
 * Errors: none; an unknown place has no lines, so it returns null.
 * Where it fits: join_prompt_promotion_now() and offer_banner_now(). It falls back to English when
 * the language has no line of its own in that place at all, as interface text does; a language
 * whose line ended shows none (board A19).
 */
create or replace function public.promotion_line_now(wanted_placement text, wanted_language text)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  with chosen_language as (
    -- Step 1: the language's own lines when it has any in this place, otherwise English.
    select case
      when exists (select 1 from public.join_prompt_promotions
                   where join_prompt_promotions.placement = wanted_placement
                     and join_prompt_promotions.language_code = wanted_language) then wanted_language
      else 'en' end as code
  )
  -- Step 2: the newest line of that place and language that has started and not ended.
  select join_prompt_promotions.words
  from public.join_prompt_promotions, chosen_language
  where join_prompt_promotions.placement = wanted_placement
    and join_prompt_promotions.language_code = chosen_language.code
    and join_prompt_promotions.shows_from <= now()
    and (join_prompt_promotions.ends_at is null or join_prompt_promotions.ends_at > now())
  order by join_prompt_promotions.shows_from desc
  limit 1;
$$;

comment on function public.promotion_line_now(text, text) is
  'Internal: the promotion line live now in one place (join_prompt or offer_banner) and language, English when the language has none there, or null (boards A19 and A10c).';

revoke all on function public.promotion_line_now(text, text) from public;

/*
 * join_prompt_promotion_now: the join prompt's line live now in a language (board A19), now read
 * from the join prompt's own lines only, so a banner line never shows inside the dialog.
 * Inputs: the interface language. Returns: the words, or null.
 */
create or replace function public.join_prompt_promotion_now(wanted_language text)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select public.promotion_line_now('join_prompt', wanted_language);
$$;

comment on function public.join_prompt_promotion_now(text) is
  'Internal: the join prompt''s promotion line live now in a language (English when the language has none), or null (board A19).';

revoke all on function public.join_prompt_promotion_now(text) from public;

/*
 * offer_banner_now: the offer banner's line live now (board A10c), for a visitor's top of page.
 * Inputs: the interface language ("en", "ro").
 * Returns: the words, or null when no banner line is live (after its end date it hides itself).
 * Errors: none; an unknown language reads the English line.
 * Where it fits: src/features/join-prompt/api/offerBanner.ts. The page shows it only to a visitor
 * who isn't logged in and only while the offer_banner flag is on (Robert: no plan copy in the
 * member flow); the answer holds nothing private, so signed-in reads are allowed too.
 */
create or replace function public.offer_banner_now(wanted_language text)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select public.promotion_line_now('offer_banner', wanted_language);
$$;

comment on function public.offer_banner_now(text) is
  'The offer banner for visitors: its line live now in the language (English when the language has none), or null (board A10c).';

revoke all on function public.offer_banner_now(text) from public;
grant execute on function public.offer_banner_now(text) to anon, authenticated;

/*
 * admin_join_prompt_promotions: every promotion line, of both places, newest first.
 * Returns: jsonb [{ id, placement, language_code, words, shows_from, ends_at, is_live }].
 * Errors: insufficient_privilege without the website area.
 * Where it fits: Staff › Website › Join prompt and › Offer banner, each showing its own lines.
 */
create or replace function public.admin_join_prompt_promotions()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Step 1: website staff only (decided 17 Oct 2026, 19:19: website copy is admin-only).
  if not public.staff_may('website_cms', 'view') then
    raise exception 'Only staff with the website area can see the join prompt.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: every line, with whether it shows now.
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'id', promotions.id,
             'placement', promotions.placement,
             'language_code', promotions.language_code,
             'words', promotions.words,
             'shows_from', promotions.shows_from,
             'ends_at', promotions.ends_at,
             'is_live', promotions.shows_from <= now()
                        and (promotions.ends_at is null or promotions.ends_at > now()))
           order by promotions.placement, promotions.language_code, promotions.shows_from desc)
    from public.join_prompt_promotions as promotions), '[]'::jsonb);
end;
$$;

comment on function public.admin_join_prompt_promotions() is
  'Staff with the website area: every promotion line of the join prompt and the offer banner, live or not (boards A19 and A10c).';

revoke all on function public.admin_join_prompt_promotions() from public;
grant execute on function public.admin_join_prompt_promotions() to authenticated;

-- The save function takes one more input, so the old five-input version goes first; calls by name
-- without the new input (the staff tab before this bundle, test 491) still work.
drop function if exists public.admin_save_join_prompt_promotion(text, text, uuid, timestamptz, timestamptz);

/*
 * admin_save_join_prompt_promotion: writes a new line, or changes one.
 * Inputs: the line's language and words; its ID (left out for a new line), start (left out for
 *   now), end (left out for none) and place (left out: a new line is the join prompt's, a changed
 *   line keeps its place).
 * Returns: the line's ID.
 * Errors: insufficient_privilege without the website area (act); check_violation for an unknown
 *   interface language or place, empty or long words or an end before the start (the table's
 *   checks); no_data_found for an ID that isn't there.
 * Where it fits: the Join prompt and Offer banner tabs; written to the audit log as
 *   join_prompt.promotion_saved, with the place in the before and after values.
 */
create or replace function public.admin_save_join_prompt_promotion(
  wanted_language text,
  new_words text,
  promotion_id uuid default null,
  new_shows_from timestamptz default null,
  new_ends_at timestamptz default null,
  new_placement text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  before_values jsonb;
  saved_id uuid;
begin
  -- Step 1: website staff only (decided 17 Oct 2026, 19:19: website copy is admin-only).
  if not public.staff_may('website_cms', 'act') then
    raise exception 'Only staff with the website area can change the join prompt.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: only an interface language a visitor can read the line in.
  if not exists (select 1 from public.languages
                 where languages.code = wanted_language and languages.is_interface) then
    raise exception 'Pick a language the website is shown in.' using errcode = 'check_violation';
  end if;
  -- Step 3: a new line, or the change of one that is there.
  if promotion_id is null then
    insert into public.join_prompt_promotions (language_code, words, shows_from, ends_at, placement)
    values (wanted_language, btrim(new_words), coalesce(new_shows_from, now()), new_ends_at,
            coalesce(new_placement, 'join_prompt'))
    returning id into saved_id;
  else
    select to_jsonb(promotions) into before_values
    from public.join_prompt_promotions as promotions where promotions.id = promotion_id for update;
    if before_values is null then
      raise exception 'That promotion line is not there any more.' using errcode = 'no_data_found';
    end if;
    update public.join_prompt_promotions
    set language_code = wanted_language, words = btrim(new_words),
        shows_from = coalesce(new_shows_from, now()), ends_at = new_ends_at,
        placement = coalesce(new_placement, join_prompt_promotions.placement)
    where join_prompt_promotions.id = promotion_id
    returning id into saved_id;
  end if;
  -- Step 4: the audit log, before and after.
  perform public.log_staff_action('join_prompt.promotion_saved', 'join_prompt_promotions', saved_id::text,
    null, null, before_values,
    (select to_jsonb(promotions) from public.join_prompt_promotions as promotions where promotions.id = saved_id));
  return saved_id;
end;
$$;

comment on function public.admin_save_join_prompt_promotion(text, text, uuid, timestamptz, timestamptz, text) is
  'Staff with the website area: writes or changes a promotion line of the join prompt or the offer banner, in the audit log (boards A19 and A10c).';

revoke all on function public.admin_save_join_prompt_promotion(text, text, uuid, timestamptz, timestamptz, text) from public;
grant execute on function public.admin_save_join_prompt_promotion(text, text, uuid, timestamptz, timestamptz, text) to authenticated;

-- Step 1c: the banner's lines (copy doc, "Offer banner"): every public page, to visitors only,
-- until 31 January 2027, 23:59 Romanian time (Robert, 12 Dec 2026: the offer's end moved from
-- 31 Dec 2026 to 31 Jan 2027). Added only when the place has no line in that language yet.
-- The start is a fixed date, the day the banner was decided, and not now(): with now(), a database
-- built after 31 January 2027 had a start later than its end, the table's check refused the rows and
-- this whole file was undone (S1-E1-16). The live database ran this file before the change.
insert into public.join_prompt_promotions (placement, language_code, words, shows_from, ends_at)
select 'offer_banner', banner.language_code, banner.words,
  timestamp '2026-12-12 05:48:00' at time zone 'UTC',
  timestamp '2027-01-31 23:59:00' at time zone 'Europe/Bucharest'
from (values
  ('en', 'Join by 31 January: Pro free for 12 months once plans open.'),
  ('ro', 'Înscrie-te până pe 31 ianuarie: Pro gratuit 12 luni când se deschid planurile.')
) as banner (language_code, words)
where not exists (
  select 1 from public.join_prompt_promotions as existing
  where existing.placement = 'offer_banner' and existing.language_code = banner.language_code);

-- Step 1d: the switch, on from the start (board A10c approved for every visitor). The seed turns
-- it off, so the older end-to-end tests of visitor pages see no strip above the top bar;
-- e2e/plans-page.spec.ts turns it on for itself.
insert into public.feature_flags (key, is_enabled, is_public, description)
values
  ('offer_banner', true, true,
   'While on, a visitor who isn''t logged in sees the offer banner above the top bar, until its line ends (board A10c).')
on conflict (key) do nothing;

/* ---------- 2. Two new landing page blocks: Plan cards and Plan table ---------- */

/*
 * landing_block_field_rules: the text fields of each landing page block, with their limits. The
 * same table as landingFieldRules in src/schemas/landingPages.ts. PLANS-1 adds Plan cards (a
 * heading and the cards, one line per item) and Plan table (a heading, the plans' columns, the
 * rows and an optional line under the table). It keeps every row of
 * …101123_landing_pages_write_read_together_classes.sql (LANDING-CTA), which ran just before.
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
    -- LANDING-CTA: the words inside the product picture beside the title (boards A10d to A10g).
    -- Optional here; landing_block_extra_problems() asks for the description once a picture is on.
    ('hero', 'showcase_alt', 200, false), ('hero', 'showcase_label', 80, false),
    ('hero', 'showcase_status', 80, false), ('hero', 'showcase_title', 120, false),
    ('hero', 'showcase_text', 600, false), ('hero', 'showcase_lines', 600, false),
    ('hero', 'showcase_meta', 120, false),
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
    -- LANDING-CTA: the line beside a quote, optional (boards A10d to A10g).
    ('quote', 'note', 200, false),
    ('call_to_action', 'heading', 80, true), ('call_to_action', 'body', 300, false),
    ('call_to_action', 'button_label', 40, true),
    -- LANDING-CTA: try the editor (board A10d) and read a first chapter now (board A10e).
    ('try_editor', 'kicker', 80, false), ('try_editor', 'heading', 80, true),
    ('try_editor', 'body', 300, false), ('try_editor', 'button_label', 40, true),
    ('first_chapter', 'kicker', 80, false), ('first_chapter', 'heading', 80, true),
    ('first_chapter', 'body', 300, false), ('first_chapter', 'button_label', 40, true),
    -- PLANS-1 (board A10b): the plan cards and the plans side by side.
    ('plan_cards', 'heading', 80, true), ('plan_cards', 'plans', 3000, true),
    ('plan_table', 'heading', 80, true), ('plan_table', 'columns', 400, true),
    ('plan_table', 'rows', 8000, true), ('plan_table', 'note', 300, false);
$$;

comment on function public.landing_block_field_rules() is
  'Internal: the text fields of each landing page block, with their limits (S1-E11-14; LANDING-CTA adds the product picture words, a quote''s note, try_editor and first_chapter; PLANS-1 adds Plan cards and Plan table).';

/*
 * landing_plan_lines: the non-empty lines of a plan block's text field, trimmed, in order.
 * Inputs: the field's words. Returns: the lines (an empty array for empty words).
 * Where it fits: the checks below; the page's parser (lib/planBlocks.ts) reads lines the same way.
 */
create or replace function public.landing_plan_lines(words text)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select coalesce(array_agg(btrim(lines.line) order by lines.place)
                    filter (where btrim(lines.line) <> ''), '{}')
  from regexp_split_to_table(coalesce(words, ''), '\r?\n') with ordinality as lines (line, place);
$$;

comment on function public.landing_plan_lines(text) is
  'Internal: the trimmed, non-empty lines of a Plan cards or Plan table field (PLANS-1).';
revoke all on function public.landing_plan_lines(text) from public;

/*
 * landing_plan_card_count: how many cards a Plan cards field holds, or -1 when it is broken.
 * Inputs: the field's words.
 * Returns: the number of cards; -1 when the words don't start with a card ("## Name | …"), a card
 *   has no name or a card has no line under it.
 * Where it fits: landing_plan_problems().
 */
create or replace function public.landing_plan_card_count(words text)
returns integer
language plpgsql
immutable
set search_path = ''
as $$
declare
  card_lines text[] := public.landing_plan_lines(words);
  line text;
  card_count integer := 0;
  item_count integer := 0;
begin
  -- Step 1: nothing written is no cards (the required-field check names the empty field).
  if cardinality(card_lines) = 0 then
    return 0;
  end if;
  -- Step 2: the first line must start a card.
  if card_lines[1] !~ '^## ' then
    return -1;
  end if;
  -- Step 3: each card needs a name and at least one line before the next card starts.
  foreach line in array card_lines loop
    if line ~ '^## ' then
      if card_count > 0 and item_count = 0 then
        return -1;
      end if;
      if btrim(split_part(substr(line, 4), '|', 1)) = '' then
        return -1;
      end if;
      card_count := card_count + 1;
      item_count := 0;
    else
      item_count := item_count + 1;
    end if;
  end loop;
  -- Step 4: the last card needs a line too.
  if item_count = 0 then
    return -1;
  end if;
  return card_count;
end;
$$;

comment on function public.landing_plan_card_count(text) is
  'Internal: the number of cards in a Plan cards field, or -1 when its lines are broken (PLANS-1).';
revoke all on function public.landing_plan_card_count(text) from public;

/*
 * landing_plan_row_shape: the shape of a Plan table's rows, to compare the two languages.
 * Inputs: the rows field's words and the number of plan columns.
 * Returns: one letter per row, "g" for a group and "f" for a feature (for example "gffgf"), or
 *   null when a row is broken: a group with no name, a feature without its name, benefit line and
 *   one non-empty value per column, or a feature with more than one extra part (the tip).
 * Where it fits: landing_plan_problems().
 */
create or replace function public.landing_plan_row_shape(words text, column_count integer)
returns text
language plpgsql
immutable
set search_path = ''
as $$
declare
  line text;
  parts text[];
  shape text := '';
  part_number integer;
begin
  foreach line in array public.landing_plan_lines(words) loop
    -- Step 1: "# Reading" starts a group; it needs a name.
    if line ~ '^# ' then
      if btrim(substr(line, 3)) = '' then
        return null;
      end if;
      shape := shape || 'g';
      continue;
    end if;
    -- Step 2: a feature: name, benefit, one value per plan, and an optional tip at the end.
    parts := string_to_array(line, '|');
    if cardinality(parts) not in (column_count + 2, column_count + 3) then
      return null;
    end if;
    -- Step 3: the name, the benefit line and every value are written (the tip may be empty).
    for part_number in 1 .. column_count + 2 loop
      if btrim(parts[part_number]) = '' then
        return null;
      end if;
    end loop;
    shape := shape || 'f';
  end loop;
  return shape;
end;
$$;

comment on function public.landing_plan_row_shape(text, integer) is
  'Internal: one letter per Plan table row (g for a group, f for a feature), or null when a row is broken (PLANS-1).';
revoke all on function public.landing_plan_row_shape(text, integer) from public;

/*
 * landing_plan_problems: a Plan cards or Plan table block's problems beyond its text fields.
 * Inputs: the block and its path ("blocks.2").
 * Returns: problems as "path:code", for example "blocks.2.en.plans:bad_format" or
 *   "blocks.3:rows_unequal"; empty for any other kind of block, and for an empty field (the
 *   required-field check already names it).
 * Where it fits: landing_block_extra_problems(), so Publish and the seed both refuse broken lines.
 */
create or replace function public.landing_plan_problems(block jsonb, block_path text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := '{}';
  language_code text;
  card_counts integer[] := '{}';
  column_counts integer[] := '{}';
  row_shapes text[] := '{}';
  card_count integer;
  column_count integer;
  row_shape text;
begin
  if block ->> 'kind' = 'plan_cards' then
    -- Step 1: 2 to 4 cards in each language, each with a name and at least one line.
    foreach language_code in array array['ro', 'en'] loop
      card_count := public.landing_plan_card_count(block #>> array[language_code, 'plans']);
      if card_count <> 0 and card_count not between 2 and 4 then
        problems := problems || (block_path || '.' || language_code || '.plans:bad_format');
      end if;
      card_counts := card_counts || card_count;
    end loop;
    -- Step 2: the same number of cards in both languages.
    if card_counts[1] between 2 and 4 and card_counts[2] between 2 and 4
       and card_counts[1] <> card_counts[2] then
      problems := problems || (block_path || ':plans_unequal');
    end if;
  elsif block ->> 'kind' = 'plan_table' then
    foreach language_code in array array['ro', 'en'] loop
      -- Step 3: 2 to 4 plan columns, each with a name.
      column_count := cardinality(public.landing_plan_lines(block #>> array[language_code, 'columns']));
      if column_count <> 0 and (column_count not between 2 and 4 or exists (
          select 1 from unnest(public.landing_plan_lines(block #>> array[language_code, 'columns'])) as columns (line)
          where btrim(split_part(columns.line, '|', 1)) = '')) then
        problems := problems || (block_path || '.' || language_code || '.columns:bad_format');
      end if;
      column_counts := column_counts || column_count;
      -- Step 4: every row a group or a feature with one value per column.
      if btrim(coalesce(block #>> array[language_code, 'rows'], '')) = '' then
        row_shapes := row_shapes || ''::text;
        continue;
      end if;
      row_shape := public.landing_plan_row_shape(block #>> array[language_code, 'rows'], column_count);
      if row_shape is null or row_shape !~ 'f' or length(row_shape) > 60 then
        problems := problems || (block_path || '.' || language_code || '.rows:bad_format');
      end if;
      row_shapes := row_shapes || coalesce(row_shape, '');
    end loop;
    -- Step 5: the same columns and the same rows, in the same order, in both languages.
    if column_counts[1] <> column_counts[2] or row_shapes[1] <> row_shapes[2] then
      problems := problems || (block_path || ':rows_unequal');
    end if;
  end if;
  return problems;
end;
$$;

comment on function public.landing_plan_problems(jsonb, text) is
  'Internal: a Plan cards or Plan table block''s problems beyond its text fields: the lines'' format and the same cards, columns and rows in both languages (PLANS-1).';
revoke all on function public.landing_plan_problems(jsonb, text) from public;

/*
 * landing_block_extra_problems: a landing page block's problems beyond its text fields, a hero's
 * button link, its product picture (LANDING-CTA, …101123, kept as it was) and (PLANS-1) the plan
 * blocks' lines included.
 * Inputs: the block and its path. Returns: the problems as "path:code".
 */
create or replace function public.landing_block_extra_problems(block jsonb, block_path text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := public.landing_block_extra_problems_before_hero(block, block_path)
                     || public.landing_plan_problems(block, block_path);
  hero_link text := btrim(coalesce(block ->> 'link', ''));
  showcase_kind text := btrim(coalesce(block ->> 'showcase', ''));
  has_button boolean;
  language_code text;
begin
  if block ->> 'kind' <> 'hero' then
    return problems;
  end if;
  -- Step 1 (LANDING-CTA): a product picture is one we draw, and says what it shows in both
  -- languages, because a screen reader reads that description instead of the drawing.
  if showcase_kind <> '' then
    if showcase_kind not in ('editor', 'reader', 'forum', 'class_space') then
      problems := problems || (block_path || '.showcase:unknown');
    end if;
    foreach language_code in array array['ro', 'en'] loop
      if btrim(coalesce(block #>> array[language_code, 'showcase_alt'], '')) = '' then
        problems := problems || (block_path || '.' || language_code || '.showcase_alt:empty');
      end if;
    end loop;
  end if;
  -- Step 2: a hero needs a link only when either language shows a button.
  has_button := btrim(coalesce(block #>> '{ro,button_label}', '')) <> ''
    or btrim(coalesce(block #>> '{en,button_label}', '')) <> ''
    or btrim(coalesce(block #>> '{ro,member_button_label}', '')) <> ''
    or btrim(coalesce(block #>> '{en,member_button_label}', '')) <> '';
  if not has_button then
    return problems;
  end if;
  -- Step 3: the same rule as a call to action: one of our pages or an https address, never "//".
  if hero_link = '' then
    problems := problems || (block_path || '.link:empty');
  elsif hero_link !~ '^(/([a-z0-9_-][a-z0-9/_-]*)?|https://[^\s]+)$' then
    problems := problems || (block_path || '.link:bad_link');
  end if;
  return problems;
end;
$$;

comment on function public.landing_block_extra_problems(jsonb, text) is
  'Internal: a landing page block''s problems beyond its text fields, a hero''s button link, product picture and the plan blocks'' lines included (S1-E11-14, BOOKS-A10, LANDING-CTA, PLANS-1).';

/* ---------- 3. The Plans page (/c/plans) ---------- */

/*
 * seed_information_page: adds one information landing page with a published version, unless a
 * page with that address already exists. Internal to this migration (dropped at the end); the
 * same steps as …_about1_about_us_page.sql.
 * Inputs: page_slug (the address after /c/) and page_content (the theme and blocks).
 * Errors: raises check_violation when the content would not pass the publish checks, so a copy
 * mistake stops the migration instead of reaching the site.
 */
create function pg_temp.seed_information_page(page_slug text, page_content jsonb)
returns void
language plpgsql
as $$
declare
  new_page_id uuid;
  content_problems text[];
begin
  -- Step 1: the same checks as Publish in the editor; nothing goes live with a problem.
  content_problems := public.landing_page_problems('information', page_content);
  if cardinality(content_problems) > 0 then
    raise exception 'The % page has problems: %', page_slug, content_problems
      using errcode = 'check_violation';
  end if;
  -- Step 2: the page itself, unless staff (or an earlier run) already made one at this address.
  insert into public.landing_pages (slug, page_type)
  values (page_slug, 'information')
  on conflict (slug) do nothing
  returning id into new_page_id;
  if new_page_id is null then
    return;
  end if;
  -- Step 3: one published version, live from today (Romanian time).
  insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
  values (new_page_id, page_content, 'published', public.romania_today(), now());
end;
$$;

-- The copy, word for word from the CONTENT copy doc's "Plans" tab (en and ro). Two choices, noted
-- in the pull request: the cards' lines follow board A10b (V67), which drops "Reading and writing
-- together" and "Ads stay" from the Pro card now that it opens with "Everything in Free, plus:";
-- and the search title names no product, because the link preview doesn't fill {{productName}}.
-- No prices, no Buy buttons and no earnings row (Robert, 12 Dec 2026). {{productName}} in the
-- page's words is filled from the brand config (lib/brandWords.ts).
select pg_temp.seed_information_page('plans', $json${"theme": "plum",
  "search": {"hidden": false,
    "ro": {"title": "Planurile Gratuit, Pro și Premium", "description": "Compară Gratuit, Pro și Premium. Cititul și scrisul rămân gratuite. Pro și Premium vin în curând, iar în perioada de probă fiecare membru are Premium."},
    "en": {"title": "Free, Pro and Premium plans", "description": "Compare Free, Pro and Premium. Reading and writing stay free. Pro and Premium are coming soon, and every member gets Premium during the tryout."}},
  "blocks": [
  {"id": "plans-hero", "kind": "hero", "link": "/discover",
   "ro": {"kicker": "Planuri", "title": "Planurile Gratuit, Pro și Premium", "title_accent": "Pro și Premium vin în curând",
          "intro": "Cititul, scrisul și discuțiile rămân gratuite. În perioada de probă, fiecare membru are Premium. Toate funcțiile sunt deschise acum.",
          "button_label": "Înscrie-te gratuit", "member_button_label": "Înapoi la citit"},
   "en": {"kicker": "Plans", "title": "Free, Pro and Premium plans", "title_accent": "Pro and Premium are coming soon",
          "intro": "Reading, writing and talking stay free. During the tryout, every member gets Premium. Every feature is open now.",
          "button_label": "Join free", "member_button_label": "Back to reading"}},
  {"id": "plans-cards", "kind": "plan_cards",
   "ro": {"heading": "Ce oferă fiecare plan",
          "plans": "## Gratuit | Deschis acum\nCitești, scrii și comentezi\nIntri pe forumuri și în spații\n3 rafturi a câte 10 povești\nStatistici pe 30 de zile\nIstoricul versiunilor pe 14 zile\nReclame când revin, niciodată personalizate\n## Pro | În curând | Tot ce are Gratuit, plus:\n10 rafturi, fără limită de povești\n30 de capitole offline în aplicații\nStatistici pe 12 luni, cu citirea până la capăt și țări\nIstoricul versiunilor pe 30 de zile\nStory Atlas pentru 2 serii\n## Premium | Deschis tuturor membrilor în perioada de probă | Tot ce are Pro, plus:\nFără reclame\nRafturi fără limită\nCapitole offline fără limită\nStory Atlas pentru fiecare serie\nIstoricul complet al versiunilor\nToate statisticile, cu descărcare CSV"},
   "en": {"heading": "What each plan gives",
          "plans": "## Free | Open now\nRead, write and comment\nJoin forums and spaces\n3 bookshelves of 10 stories\nStats for 30 days\nVersion history for 14 days\nAds once they return, never personalised\n## Pro | Coming soon | Everything in Free, plus:\n10 bookshelves, no story limit\n30 chapters offline in the apps\nStats for 12 months, with read-through and countries\nVersion history for 30 days\nStory Atlas for 2 series\n## Premium | Open to every member in the tryout | Everything in Pro, plus:\nNo ads\nBookshelves with no limit\nOffline chapters with no limit\nStory Atlas for every series\nFull version history\nEvery stat, with a CSV download"}},
  {"id": "plans-table", "kind": "plan_table",
   "ro": {"heading": "Planurile, unul lângă altul",
          "columns": "Gratuit | Deschis acum\nPro | În curând\nPremium | Deschis tuturor membrilor în perioada de probă",
          "rows": "# Citit\nPovești și clasici | Scriitori noi și mii de clasici, gratuit la citit | ✓ | ✓ | ✓\nCitire cu voce tare | Asculți orice capitol cât te plimbi sau gătești | ✓ | ✓ | ✓\nRafturi | Păstrezi ce citești mai departe, privat dacă nu îl împarți | 3 rafturi a câte 10 povești | 10 rafturi, fără limită de povești | Fără limită\nCapitole offline | Citești în avion sau la metrou, în aplicații | ✗ | 30 de capitole | Fără limită\nFără reclame | Nimic între tine și pagina următoare | ✗ | ✗ | ✓\n# Scris\nScrii, publici și discuți | Capitole, comentarii pe rânduri, forumuri și spații | ✓ | ✓ | ✓\nIstoricul versiunilor | Readuci orice ciornă mai veche a unui capitol | 14 zile | 30 de zile | Fiecare versiune\nStory Atlas | Personaje, locuri, idei și acte lângă ciornă | Fiecare parte, cu limite | Mai mult loc decât Gratuit | Fără limite | Părți: Distribuție, Lumea poveștii, Idei, Fir narativ, Planuri de capitol și Pagină de prezentare, pe orice plan și pe orice dispozitiv. Gratuit: până la 5 personaje pe poveste, 3 grupuri de detalii pe personaj, 30 de intrări în lumea poveștii, 10 idei și 3 acte. Pro: mai mult din fiecare decât Gratuit și un Atlas comun pentru o serie, până la 2 serii. Premium: nicio limită la nicio parte și un Atlas comun pentru fiecare serie. Nimic făcut înainte nu se șterge când se aplică o limită.\nSeries Atlas | O lume comună pentru toate cărțile dintr-o serie | ✗ | 2 serii | Fiecare serie\nAscunzi o poveste de motoarele de căutare | Cititorii de pe {{productName}} o găsesc în continuare | ✗ | ✗ | ✓\n# Cititori și statistici\nTotaluri de la capitolul 1 | Citiri, aprecieri și comentarii la fiecare poveste | ✓ | ✓ | ✓\nStatistici pe poveste | Vezi ce capitole țin cititorii aproape | 30 de zile | 12 luni | Toate statisticile, de la început\nCitire până la capăt și țări | Unde se opresc cititorii și de unde citesc | ✗ | ✓ | ✓\nAprecieri și comentarii la 100 de citiri | Compari corect capitolele, oricât de lungi ar fi | ✗ | ✓ | ✓\nDescarci statisticile ca CSV | Deschizi fiecare număr într-un tabel | ✗ | ✗ | ✓",
          "note": "Reclamele rămân oprite deocamdată. Când revin, nu sunt niciodată personalizate."},
   "en": {"heading": "Plans side by side",
          "columns": "Free | Open now\nPro | Coming soon\nPremium | Open to every member in the tryout",
          "rows": "# Reading\nStories and classics | New writers and thousands of classics, free to read | ✓ | ✓ | ✓\nRead aloud | Listen to any chapter while you walk or cook | ✓ | ✓ | ✓\nBookshelves | Keep what to read next, private unless you share it | 3 shelves of 10 stories | 10 shelves, no story limit | No limit\nOffline chapters | Read on a plane or the metro in the apps | ✗ | 30 chapters | No limit\nNo ads | Nothing between you and the next page | ✗ | ✗ | ✓\n# Writing\nWrite, publish and talk | Chapters, comments on lines, forums and spaces | ✓ | ✓ | ✓\nVersion history | Bring back any earlier draft of a chapter | 14 days | 30 days | Every version\nStory Atlas | Characters, places, ideas and acts beside the draft | Every part, with limits | More room than Free | No limits | Parts: Cast, Story world, Ideas, Storyline, Chapter plans and Marketing page, on every plan and every device. Free: up to 5 characters a story, 3 detail groups a character, 30 story world entries, 10 ideas and 3 acts. Pro: more of each than Free, and one Atlas shared by a series, for up to 2 series. Premium: no limit on any part, and a shared Atlas for every series. Nothing made earlier is deleted when a limit applies.\nSeries Atlas | One shared world for every book in a series | ✗ | 2 series | Every series\nHide a story from search engines | Readers on {{productName}} still find it | ✗ | ✗ | ✓\n# Readers and stats\nTotals since chapter 1 | Reads, likes and comments on every story | ✓ | ✓ | ✓\nStory stats | See which chapters keep readers going | 30 days | 12 months | Every stat, all time\nRead-through and countries | Where readers stop and where they read from | ✗ | ✓ | ✓\nLikes and comments per 100 reads | Compare chapters fairly, whatever their length | ✗ | ✓ | ✓\nDownload stats as a CSV | Open every number in a spreadsheet | ✗ | ✗ | ✓",
          "note": "Ads stay paused for now. When they return, they are never personalised."}},
  {"id": "plans-tryout", "kind": "text",
   "ro": {"heading": "Toate funcțiile sunt deschise în perioada de probă", "body": "Până se deschid Pro și Premium, Premium nu costă nimic. Prețurile apar întâi. Nimeni nu plătește fără să aleagă un plan."},
   "en": {"heading": "Every feature is open during the tryout", "body": "Until Pro and Premium open, Premium costs nothing. Prices come first. Nobody pays without picking a plan."}},
  {"id": "plans-questions", "kind": "questions",
   "ro": {"heading": "Înainte să alegi", "items": [
     {"question": "Cât vor costa Pro și Premium?", "answer": "Publicăm prețurile înainte să se deschidă planurile. Nimeni nu plătește acum."},
     {"question": "Ce se întâmplă când se termină perioada de probă?", "answer": "Rămâi pe Gratuit sau alegi un plan. Te înscrii până pe 31 ianuarie 2027 și ai Pro gratuit 12 luni. Cine a intrat cu link de invitație are 24."},
     {"question": "Elevii plătesc?", "answer": "Nu. Elevii unei școli cu spațiu de clasă primesc Premium gratuit."}]},
   "en": {"heading": "Before you pick", "items": [
     {"question": "How much will Pro and Premium cost?", "answer": "We publish prices before the plans open. Nobody pays now."},
     {"question": "What happens when the tryout ends?", "answer": "Stay on Free or pick a plan. Join by 31 January 2027 and get Pro free for 12 months. Invite-link joiners get 24."},
     {"question": "Do pupils pay?", "answer": "No. Pupils of a school with a class space get Premium free."}]}},
  {"id": "plans-join", "kind": "call_to_action", "link": "/sign-up",
   "ro": {"heading": "Încearcă acum toate funcțiile", "button_label": "Înscrie-te gratuit"},
   "en": {"heading": "Try every feature now", "button_label": "Join free"}}]}$json$::jsonb);

drop function pg_temp.seed_information_page(text, jsonb);

/* ---------- 4. "What do Pro and Premium add?" links to the page ---------- */

-- The FAQ answer bundle OFFER-1 adds ends where its "See plans" link waits for this page. When
-- that answer is live as seeded (no staff author) and still word for word, a new version from
-- today adds the link on its own line. On a database without OFFER-1 nothing matches, so nothing
-- changes; a staff-edited answer is left alone.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
select live.content_kind, live.entry_key, live.market_code, live.language_code,
  jsonb_set(live.content, array['answer'],
    to_jsonb(live.content ->> 'answer' || E'\n\n' || seeded.link)),
  'published', public.romania_today(), clock_timestamp()
from public.cms_live_versions('question') as live
join (values
  ('en', 'More room to read and write: more reading lists, longer version history, chapters saved for offline reading and fuller story stats. Premium has no ads and no limits.',
   '[See plans](/c/plans)'),
  ('ro', 'Mai mult loc pentru citit și scris: mai multe liste de lectură, istoric al versiunilor mai lung, capitole salvate pentru citit offline și statistici mai complete. Premium nu are reclame și nici limite.',
   '[Vezi planurile](/c/plans)')
) as seeded (language_code, answer, link)
  on seeded.language_code = live.language_code
where live.entry_key = 'pro-and-premium'
  and live.user_id is null
  and live.content ->> 'answer' = seeded.answer;
