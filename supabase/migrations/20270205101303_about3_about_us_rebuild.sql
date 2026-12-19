-- ABOUT-3: the About us page rebuilt (Robert asked on 19 Dec 2026 in the ABOUT thread; board
-- v5.8 approved at 16:29 UTC: "this page should go next. I am happy with it"; final copy
-- 16:30-16:33 UTC). Handoff: 05_product-and-build/handoffs/2026-12-19_about-rebuild_*; where the
-- brief and the board differ, the board wins.
--
-- What it changes, and why:
-- 1. landing_block_field_rules(): nine new blocks staff edit like every other block in the
--    landing page editor (src/schemas/landingPages.ts landingFieldRules says the same):
--      mission_values  the mission and vision side by side, then three value cards with a
--                      credited photo behind each.
--      name_meanings   "What's in a name": four picture tiles, each opening its meaning, and the
--                      tangle line on pink.
--      founder_story   the founder's pull quote, his story and his photo, on yellow.
--      person_facts    "Meet Robert": a big line, a few words, a LinkedIn button and facts with
--                      line icons.
--      big_numbers     "Why it matters": up to four numbers that count up, a paragraph, sources.
--      goal_cards      the UN Sustainable Development Goals, with the UN's own icons unchanged.
--      journey         the thread from age 14 to a free library, one stop open at a time.
--      icon_tiles      the promises, each with an icon tile.
--      help_band       the dark band: who makes it and four ways to help.
--    Every earlier row stays as …101133_landing_fix_1b_one_look_per_page.sql left it.
-- 2. landing_about_problems(): the publish checks of the new blocks' lines (one item a line, its
--    parts split by "|", the same formats lib/aboutLines.ts reads), run by
--    landing_block_extra_problems(), which also learns the hero's new "cover_wall" picture.
-- 3. about_cover_wall(): up to 18 story cards for the About hero's wall of covers, shuffled on
--    every visit, members' stories and classics (Robert, 16:06 UTC).
-- 4. A new published version of /c/about from today with the board's sections in English and
--    Romanian, checked with the same rules as Publish in the editor. Staff can change any of it
--    afterwards; the earlier versions stay in the page's history and can be restored.
-- Who reads it: landing_page() for /c/about, the staff editor's field list and the About hero.

/* ---------- 1. The fields of the new blocks ---------- */

/*
 * landing_block_field_rules: the text fields of each landing page block, with their limits. The
 * same table as landingFieldRules in src/schemas/landingPages.ts. ABOUT-3 adds the About us
 * page's nine sections; every earlier row stays word for word.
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
    ('plan_table', 'rows', 8000, true), ('plan_table', 'note', 300, false),
    -- LANDING-FIX-1b: a hero's facts beside the title (Classes, board A10gp), one a line.
    ('hero', 'facts', 400, false),
    -- LANDING-FIX-1b: Write's one paragraph three ways (board A10dp).
    ('three_ways', 'heading', 80, true), ('three_ways', 'body', 200, false),
    ('three_ways', 'notes_label', 60, true), ('three_ways', 'notes_meta', 40, false),
    ('three_ways', 'editor_label', 60, true), ('three_ways', 'editor_title', 120, true),
    ('three_ways', 'published_label', 60, true), ('three_ways', 'published_title', 120, true),
    ('three_ways', 'passage', 300, true), ('three_ways', 'highlight', 200, false),
    ('three_ways', 'note_by', 40, false), ('three_ways', 'note', 200, false),
    -- LANDING-FIX-1b: Read's Trending and Completed shelves (board A10ep), a heading at most.
    ('story_shelves', 'heading', 80, false),
    -- LANDING-FIX-1b: Together's noticeboard (board A10fp).
    ('noticeboard', 'heading', 80, true),
    ('noticeboard', 'forums_heading', 120, true), ('noticeboard', 'forums', 800, true),
    ('noticeboard', 'spaces_heading', 120, true), ('noticeboard', 'spaces', 800, true),
    ('noticeboard', 'facts', 400, false),
    -- LANDING-FIX-1b: Classes' term on one line and the facts a head teacher asks (board A10gp).
    ('timeline', 'heading', 80, true),
    ('facts_table', 'heading', 80, true),
    -- ABOUT-3 (About us, board v5.8): the About us page's own sections. Their line-by-line
    -- fields are checked by landing_about_problems().
    ('mission_values', 'heading', 80, true), ('mission_values', 'mission_label', 40, true),
    ('mission_values', 'mission', 200, true), ('mission_values', 'vision_label', 40, true),
    ('mission_values', 'vision', 200, true), ('mission_values', 'values', 1200, true),
    ('name_meanings', 'heading', 80, true), ('name_meanings', 'intro', 300, false),
    ('name_meanings', 'meanings', 1200, true), ('name_meanings', 'quote', 200, false),
    ('founder_story', 'quote', 300, true), ('founder_story', 'body', 2000, true),
    ('founder_story', 'name', 40, true), ('founder_story', 'role', 40, false),
    ('founder_story', 'photo_alt', 200, true),
    ('person_facts', 'heading', 80, true), ('person_facts', 'statement', 200, false),
    ('person_facts', 'body', 400, false), ('person_facts', 'link_label', 40, false),
    ('person_facts', 'fact_lines', 1500, true),
    ('big_numbers', 'heading', 80, true), ('big_numbers', 'numbers', 1200, true),
    ('big_numbers', 'body', 600, false), ('big_numbers', 'sources', 1200, false),
    ('goal_cards', 'heading', 80, true), ('goal_cards', 'intro', 300, false),
    ('goal_cards', 'goals', 2500, true), ('goal_cards', 'note', 200, false),
    ('goal_cards', 'link_label', 40, false),
    ('journey', 'heading', 80, true), ('journey', 'intro', 300, false),
    ('journey', 'stops', 3000, true), ('journey', 'here_label', 40, false),
    ('journey', 'end_when', 40, false), ('journey', 'end_title', 80, false),
    ('journey', 'end_words', 300, false),
    ('icon_tiles', 'heading', 80, true), ('icon_tiles', 'tiles', 1500, true),
    ('help_band', 'heading', 80, true), ('help_band', 'body', 800, false),
    ('help_band', 'ways', 2000, true), ('help_band', 'button_label', 60, false);
$$;

comment on function public.landing_block_field_rules() is
  'Internal: the text fields of each landing page block, with their limits (S1-E11-14; LANDING-CTA adds the product picture words, a quote''s note, try_editor and first_chapter; PLANS-1 adds Plan cards and Plan table; LANDING-FIX-1b adds the hero''s facts, three_ways, story_shelves, noticeboard, timeline and facts_table; ABOUT-3 adds the About us sections).';
revoke all on function public.landing_block_field_rules() from public;

/* ---------- 2. The publish checks of the new blocks ---------- */

/*
 * landing_about_lines_problems: one line-by-line field of an About us block: how many lines it
 * holds in each language (landing_lines_problem) and whether every line has the right parts.
 * Inputs: the block, its path ("blocks.3"), the field, the fewest and most lines and the pattern
 *   a whole line must match (lines are trimmed, as landing_plan_lines() reads them).
 * Returns: the problems: "<path>.<field>:lines_wrong_number" and
 *   "<path>.<language>.<field>.<line number from 0>:bad_line"; empty when the field is fine.
 * Where it fits: landing_about_problems().
 */
create or replace function public.landing_about_lines_problems(
  block jsonb, block_path text, field_name text, fewest integer, most integer, line_pattern text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := array[public.landing_lines_problem(block, block_path, field_name, fewest, most)];
  language_code text;
  line text;
  line_number integer;
begin
  -- Step 1: every line of each language must match the field's format.
  foreach language_code in array array['ro', 'en'] loop
    line_number := 0;
    foreach line in array public.landing_plan_lines(block #>> array[language_code, field_name]) loop
      if line !~ line_pattern then
        problems := problems || (block_path || '.' || language_code || '.' || field_name || '.' || line_number || ':bad_line');
      end if;
      line_number := line_number + 1;
    end loop;
  end loop;
  -- A fine count gives null, which array_remove takes out.
  return array_remove(problems, null);
end;
$$;

comment on function public.landing_about_lines_problems(jsonb, text, text, integer, integer, text) is
  'Internal: an About us block''s line-by-line field with the wrong number of lines or a line in the wrong format (ABOUT-3).';
revoke all on function public.landing_about_lines_problems(jsonb, text, text, integer, integer, text) from public;

/*
 * landing_about_problems: the problems of ABOUT-3's blocks beyond their text fields.
 * Inputs: the block and its path. Returns: the problems, empty when there are none.
 * The line formats (lib/aboutLines.ts reads the same; src/schemas/landingPages.ts
 * landingLineCounts has the same counts). An icon is one of the Lucide drawings in
 * src/components/icons/AboutIcon.tsx; photos, pictures and goal icons are files in public/about/:
 *   mission_values values     3 lines   Title | words | notebook, journal or road | credit
 *   name_meanings  meanings   2 to 4    Name | meaning | yarn, fluff, cat or paper
 *   person_facts   fact_lines 1 to 8    icon | words
 *   big_numbers    numbers    2 to 4    value | words
 *   big_numbers    sources    0 to 6    label | https://address
 *   goal_cards     goals      1 to 5    4, 5, 8, 10 or 16 | name | words
 *   journey        stops      2 to 10   icon | when | title | words, and "| now" on today's stop
 *   icon_tiles     tiles      2 to 4    icon | title | words
 *   help_band      ways       1 to 4    icon | title | words
 * Meet Robert's and the UN goals' links follow the call to action's rule (one of our pages or an
 * https address), needed only when either language shows the link's words.
 * Where it fits: landing_block_extra_problems(), so Publish in the editor and the seeding below
 * both refuse a version that breaks them.
 */
create or replace function public.landing_about_problems(block jsonb, block_path text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  block_kind text := block ->> 'kind';
  -- The pieces of the patterns: an icon, a part with words and a part that may be empty.
  icon text := '\s*(pen|chat|book|spark|news|hands|building|bookmark|cap|library|globe|heart|languages|key|no_ai|eye_off|person_check|code|coins|mail)\s*';
  words text := '[^|]*[^|[:space:]][^|]*';
  any_words text := '[^|]*';
  problems text[] := '{}';
  block_link text := btrim(coalesce(block ->> 'link', ''));
begin
  -- Step 1: each kind's lines.
  problems := case block_kind
    when 'mission_values' then public.landing_about_lines_problems(block, block_path, 'values', 3, 3,
      '^' || words || '\|' || any_words || '\|\s*(notebook|journal|road)\s*\|' || any_words || '$')
    when 'name_meanings' then public.landing_about_lines_problems(block, block_path, 'meanings', 2, 4,
      '^' || words || '\|' || any_words || '\|\s*(yarn|fluff|cat|paper)\s*$')
    when 'person_facts' then public.landing_about_lines_problems(block, block_path, 'fact_lines', 1, 8,
      '^' || icon || '\|' || words || '$')
    when 'big_numbers' then
      public.landing_about_lines_problems(block, block_path, 'numbers', 2, 4,
        '^' || words || '\|' || any_words || '$')
      || public.landing_about_lines_problems(block, block_path, 'sources', 0, 6,
        '^' || words || '\|\s*https://[^[:space:]|]+\s*$')
    when 'goal_cards' then public.landing_about_lines_problems(block, block_path, 'goals', 1, 5,
      '^\s*(4|5|8|10|16)\s*\|' || words || '\|' || any_words || '$')
    when 'journey' then public.landing_about_lines_problems(block, block_path, 'stops', 2, 10,
      '^' || icon || '\|' || any_words || '\|' || words || '\|' || any_words || '(\|\s*now\s*)?$')
    when 'icon_tiles' then public.landing_about_lines_problems(block, block_path, 'tiles', 2, 4,
      '^' || icon || '\|' || words || '\|' || any_words || '$')
    when 'help_band' then public.landing_about_lines_problems(block, block_path, 'ways', 1, 4,
      '^' || icon || '\|' || words || '\|' || any_words || '$')
    else '{}'::text[]
  end;
  -- Step 2: Meet Robert's and the UN goals' link, when either language shows its words.
  if block_kind in ('person_facts', 'goal_cards')
     and (btrim(coalesce(block #>> '{ro,link_label}', '')) <> ''
          or btrim(coalesce(block #>> '{en,link_label}', '')) <> '') then
    if block_link = '' then
      problems := problems || (block_path || '.link:empty');
    elsif block_link !~ '^(/([a-z0-9_-][a-z0-9/_-]*)?|https://[^\s]+)$' then
      problems := problems || (block_path || '.link:bad_link');
    end if;
  end if;
  return problems;
end;
$$;

comment on function public.landing_about_problems(jsonb, text) is
  'Internal: the problems of the About us page''s blocks beyond their text fields: their line formats and links (ABOUT-3).';
revoke all on function public.landing_about_problems(jsonb, text) from public;

/*
 * landing_block_extra_problems: a block's problems beyond its text fields. The same steps as
 * …101133_landing_fix_1b_one_look_per_page.sql, plus landing_about_problems() and the About us
 * hero's "cover_wall" picture, which draws real covers and needs no link: its quiet button jumps
 * to the page's journey.
 */
create or replace function public.landing_block_extra_problems(block jsonb, block_path text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := public.landing_block_extra_problems_before_hero(block, block_path)
                     || public.landing_plan_problems(block, block_path)
                     || public.landing_signature_problems(block, block_path)
                     || public.landing_about_problems(block, block_path);
  hero_link text := btrim(coalesce(block ->> 'link', ''));
  showcase_kind text := btrim(coalesce(block ->> 'showcase', ''));
  has_button boolean;
  language_code text;
begin
  if block ->> 'kind' <> 'hero' then
    return problems;
  end if;
  -- Step 1 (LANDING-CTA): a product picture is one we draw, and says what it shows in both
  -- languages, because a screen reader reads that description instead of the drawing. ABOUT-3:
  -- the About us wall of covers is one of them; its description names the wall.
  if showcase_kind <> '' then
    if showcase_kind not in ('editor', 'reader', 'forum', 'class_space', 'cover_wall') then
      problems := problems || (block_path || '.showcase:unknown');
    end if;
    foreach language_code in array array['ro', 'en'] loop
      if btrim(coalesce(block #>> array[language_code, 'showcase_alt'], '')) = '' then
        problems := problems || (block_path || '.' || language_code || '.showcase_alt:empty');
      end if;
    end loop;
  end if;
  -- ABOUT-3: the cover wall's button jumps to the journey on the same page, so it has no link.
  if showcase_kind = 'cover_wall' then
    return problems;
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
  'Internal: a landing page block''s problems beyond its text fields, a hero''s button link, product picture and the plan, signature and About us blocks'' lines included (S1-E11-14, BOOKS-A10, LANDING-CTA, PLANS-1, LANDING-FIX-1b, ABOUT-3).';
revoke all on function public.landing_block_extra_problems(jsonb, text) from public;

/* ---------- 3. The About hero's wall of covers ---------- */

/*
 * about_cover_wall: the covers on the About us hero's wall (board v5.8; Robert, 19 Dec 2026,
 * 16:06 UTC: every cover linked, shuffled on every visit, from any public story, members' and
 * classics).
 * Inputs: none. Returns: jsonb, a list of up to 18 story cards (story_card_json), in a new random
 *   order on every call: up to 9 members' stories first, then classics to fill the wall.
 * The rules, the same as the join prompt's covers (board A19), because a visitor reads this page
 * signed out: rated All ages only (never 13+, 16+ or 18+, and so never Erotica); public and not
 * only for a class; written by a member aged 18 or over, so no minor's work is put on show; not
 * held back by moderation (featured_ineligible_reason); never a story hidden in the visitor's
 * country (COUNTRY-1). The cheap checks run first, then a random 60 of each go through the slower
 * ones, so the page doesn't wait on twenty thousand classics.
 * Errors: none. Where it fits: src/features/landing-pages/api/aboutCoverWall.ts, once per visit.
 */
create or replace function public.about_cover_wall()
returns jsonb
language sql
volatile
security definer
set search_path = ''
as $$
  with classics_account as (
    select profiles.id from public.profiles
    where profiles.handle = (public.setting_value('classics_account_handle') #>> '{}')
      and profiles.deleted_at is null
  ),
  open_stories as (
    select stories.id, stories.user_id, stories.hidden_in_countries,
           stories.user_id in (select classics_account.id from classics_account) as is_classic
    from public.stories
    where stories.rating = 'all_ages'
      and stories.deleted_at is null
      and stories.visibility = 'public'
      and not stories.class_only
  ),
  member_pool as (
    select * from open_stories where not open_stories.is_classic order by random() limit 60
  ),
  classic_pool as (
    select * from open_stories where open_stories.is_classic order by random() limit 60
  ),
  members_picked as (
    select member_pool.id from member_pool
    where public.featured_ineligible_reason(member_pool.id) is null
      and public.age_band_of(member_pool.user_id) = '18_plus'
      and not public.story_hidden_here(member_pool.hidden_in_countries, member_pool.user_id)
    limit 9
  ),
  classics_picked as (
    select classic_pool.id from classic_pool
    where public.featured_ineligible_reason(classic_pool.id) is null
      and not public.story_hidden_here(classic_pool.hidden_in_countries, classic_pool.user_id)
    limit 18
  ),
  wall as (
    select chosen.id from (
      select members_picked.id, 0 as turn from members_picked
      union all
      select classics_picked.id, 1 as turn from classics_picked
    ) as chosen
    order by chosen.turn, random()
    limit 18
  )
  select coalesce(jsonb_agg(public.story_card_json(wall.id) order by random()), '[]'::jsonb)
  from wall;
$$;

comment on function public.about_cover_wall() is
  'Up to 18 story covers for the About us hero, shuffled on every call: All ages, public, members aged 18 or over and classics, never hidden here (ABOUT-3).';
revoke all on function public.about_cover_wall() from public;
grant execute on function public.about_cover_wall() to anon, authenticated;

/* ---------- 4. The new About us page ---------- */

/*
 * pg_temp.rebuild_about: publishes, from today, a new version of /c/about whose blocks are the
 * board's sections, keeping the page's other settings (theme, search words). A temporary
 * function, gone when the migration's session ends.
 * It does nothing when the page doesn't exist or has no live version, and adds no version when
 * one with exactly this content already starts today, so running it twice adds nothing.
 * Errors: raises check_violation when the new content would not pass Publish in the editor.
 */
create function pg_temp.rebuild_about(new_blocks jsonb)
returns void
language plpgsql
as $$
declare
  found_page_id uuid;
  found_page_type text;
  page_content jsonb;
  content_problems text[];
begin
  -- Step 1: the page and its live version; nothing to do without them.
  select pages.id, pages.page_type, live.content into found_page_id, found_page_type, page_content
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug = 'about' and live.id is not null;
  if found_page_id is null then
    return;
  end if;
  page_content := jsonb_set(page_content, '{blocks}', new_blocks);
  -- Step 2: the same checks as Publish in the editor; nothing goes live with a problem.
  content_problems := public.landing_page_problems(found_page_type, page_content);
  if cardinality(content_problems) > 0 then
    raise exception 'The about page has problems: %', content_problems using errcode = 'check_violation';
  end if;
  -- Step 3: one published version from today, unless it is already there.
  insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
  select found_page_id, page_content, 'published', public.romania_today(), clock_timestamp()
  where not exists (
    select 1 from public.landing_page_versions as versions
    where versions.page_id = found_page_id and versions.show_from = public.romania_today()
      and versions.content = page_content);
end;
$$;

/* The board's sections in order: hero, mission and values, the name, the founder, Meet Robert,
   why it matters, the UN goals, the journey, the promises, the help band and Contact us. */
select pg_temp.rebuild_about($about$
[
 {
  "id": "about-hero",
  "kind": "hero",
  "showcase": "cover_wall",
  "en": {
   "title": "Every story starts as a",
   "title_accent": "tangle.",
   "intro": "{{productName}} is a free home for stories, poems, plays and non-fiction. Writers post chapter by chapter, readers follow along and talk about it, and teachers open a private space for a class. Here's who makes it, why it exists and where it's heading.",
   "button_label": "Follow the thread",
   "showcase_alt": "Stories on {{productName}}, shuffled on every visit"
  },
  "ro": {
   "title": "Orice poveste începe ca un",
   "title_accent": "ghem încâlcit.",
   "intro": "{{productName}} este o casă gratuită pentru povești, poezii, piese de teatru și non-ficțiune. Scriitorii publică pe capitole, cititorii îi urmăresc și discută, iar profesorii deschid un spațiu privat pentru clasă. Aici afli cine îl face, de ce există și încotro merge.",
   "button_label": "Urmează firul",
   "showcase_alt": "Povești de pe {{productName}}, amestecate la fiecare vizită"
  }
 },
 {
  "id": "about-mission",
  "kind": "mission_values",
  "en": {
   "heading": "Mission, vision and values",
   "mission_label": "Our mission",
   "mission": "Bring writers and readers together, in a place where they can nurture the craft of literature.",
   "vision_label": "Our vision",
   "vision": "A world where anyone can write, anyone can read and writers keep what they make.",
   "values": "Creatively free | Stories, poems, plays and essays, in any genre and any language. Write the thing only you would write, and keep every right to it. | notebook | Photo: Nasim Keshmiri on Unsplash\nPrivacy-focused | Made in Europe with European privacy. No tracking ads, no data sold, and members' stories never train AI. | journal | Photo: Tamika Rybinski on Unsplash\nFuture-obsessed | Today is stage one of seven. We build for the writer you'll be in ten years, and for the readers who haven't found you yet. | road | Photo: Rafael Peier on Unsplash"
  },
  "ro": {
   "heading": "Misiune, viziune și valori",
   "mission_label": "Misiunea noastră",
   "mission": "Aducem împreună scriitori și cititori, într-un loc unde pot cultiva arta literaturii.",
   "vision_label": "Viziunea noastră",
   "vision": "O lume în care oricine poate scrie, oricine poate citi, iar scriitorii păstrează ce creează.",
   "values": "Liber să creezi | Povești, poezii, piese și eseuri, în orice gen și în orice limbă. Scrie lucrul pe care doar tu l-ai scrie și păstrează toate drepturile asupra lui. | notebook | Fotografie: Nasim Keshmiri pe Unsplash\nPune intimitatea pe primul loc | Făcut în Europa, cu intimitate europeană. Fără reclame care te urmăresc, fără date vândute, iar poveștile membrilor nu antrenează niciodată AI. | journal | Fotografie: Tamika Rybinski pe Unsplash\nObsedat de viitor | Azi suntem la etapa unu din șapte. Construim pentru scriitorul care vei fi peste zece ani și pentru cititorii care încă nu te-au găsit. | road | Fotografie: Rafael Peier pe Unsplash"
  }
 },
 {
  "id": "about-name",
  "kind": "name_meanings",
  "en": {
   "heading": "What's in a name",
   "intro": "If we can pronounce Häagen-Dazs, people can pronounce {{productName}}. See what it means. It's Romanian.",
   "meanings": "Ball of yarn | A ghem is a small ball of yarn. Add -otoc and it gets smaller and softer. | yarn\nBall of fluff | A {{productName}} is a little ball of fluff, the kind you find in a pocket. | fluff\nCurled-up cat | A cat curled up asleep, tucked into a {{productName}}. | cat\nCrumpled page | A page you rip from a notebook, screw into a ball and throw away. A lot of writing starts with that page. | paper",
   "quote": "Every story starts as a tangle of ideas; here it becomes a thread someone can follow."
  },
  "ro": {
   "heading": "Ce e într-un nume",
   "intro": "Dacă putem pronunța Häagen-Dazs, putem pronunța și {{productName}}. Vezi ce înseamnă. E românesc.",
   "meanings": "Ghem de lână | Ghem înseamnă un ghem mic de lână. Adaugă -otoc și devine și mai mic, și mai moale. | yarn\n{{productName}} de puf | Un {{productName}} e un mic ghem de puf, ca acela pe care îl găsești în buzunar. | fluff\nPisică ghemuită | O pisică ce doarme ghemuită, strânsă {{productName}}. | cat\nPagină mototolită | Pagina pe care o rupi din caiet, o mototolești și o arunci. Mult scris începe cu pagina aceea. | paper",
   "quote": "Orice poveste începe ca un ghem de idei; aici devine un fir pe care cineva îl poate urma."
  }
 },
 {
  "id": "about-founder",
  "kind": "founder_story",
  "en": {
   "quote": "I started writing at 14. The place that made it feel possible was a Harry Potter fan-fiction forum.",
   "body": "I wanted to be a writer or a journalist. On forums, strangers read my chapters, argued about my characters and waited for the next one. For a teenager in Romania, that was a whole new world.\nYears later, I sat down to write my own book and couldn't find one place that did it all: write, plan, find readers and talk about the chapters. And keep my rights, without being afraid that people would copy what I wrote. That's why I started building one.\nI build {{productName}} for that 14-year-old, and for everyone with a story lost somewhere. I'd like people to open {{productName}} on their commute, on their break or while waiting for a date to show up, instead of doomscrolling. And one day say: this is where I found my voice.",
   "name": "Robert",
   "role": "Founder",
   "photo_alt": "Robert, the founder of {{productName}}, smiling, in glasses and a pink jumper against a green background."
  },
  "ro": {
   "quote": "Am început să scriu la 14 ani. Locul care m-a făcut să cred că pot a fost un forum de fan-fiction Harry Potter.",
   "body": "Voiam să fiu scriitor sau jurnalist. Pe forumuri, niște străini îmi citeau capitolele, se certau pe personajele mele și așteptau următorul. Pentru un adolescent din România, era o lume cu totul nouă.\nAni mai târziu, m-am apucat de propria carte și n-am găsit un singur loc care să facă totul: să scriu, să planific, să găsesc cititori și să discut capitolele. Și să-mi păstrez drepturile, fără teama că alții vor copia ce scriu. De aceea am început să construiesc unul.\nConstruiesc {{productName}} pentru acel copil de 14 ani și pentru oricine are o poveste pierdută undeva. Mi-ar plăcea ca oamenii să deschidă {{productName}} în drum spre serviciu, în pauză sau când își așteaptă întâlnirea, în loc să dea scroll la nesfârșit. Și, într-o zi, să spună: aici mi-am găsit vocea.",
   "name": "Robert",
   "role": "Fondator",
   "photo_alt": "Robert, fondatorul {{productName}}, zâmbind, cu ochelari și un pulover roz, pe un fundal verde."
  }
 },
 {
  "id": "about-meet",
  "kind": "person_facts",
  "link": "https://www.linkedin.com/in/robertmstanescu",
  "en": {
   "heading": "Meet Robert",
   "statement": "{{productName}} is **migrant** and **LGBTQIA+** built, led and owned.",
   "body": "Wherever we're from, whatever we believe in, we all want to be listened to. Come here and share your thoughts with like-minded people.",
   "link_label": "Robert on LinkedIn",
   "fact_lines": "globe | Romanian, living in Sweden for six years.\nheart | Openly queer. Has volunteered with CinemaQueer, Stockholm's queer film festival.\ncap | Studied sociology (Coventry), social anthropology (Stockholm, with a thesis on Romanian women who moved abroad) and media, democracy and human rights (Linnaeus). Now studying management in Stockholm.\nchat | Worked in people, culture and internal communications at global companies, writing for colleagues in more than 30 countries.\nlanguages | Speaks Romanian, English, French and Spanish. Learning Swedish."
  },
  "ro": {
   "heading": "Cunoaște-l pe Robert",
   "statement": "{{productName}} este construit, condus și deținut de un **migrant** și o persoană **LGBTQIA+**.",
   "body": "Oriunde ne-am născut, orice am crede, toți vrem să fim ascultați. Vino aici și împărtășește-ți gândurile cu oameni care simt ca tine.",
   "link_label": "Robert pe LinkedIn",
   "fact_lines": "globe | Român, trăiește în Suedia de șase ani.\nheart | Este queer, asumat. A fost voluntar la CinemaQueer, festivalul de film queer din Stockholm.\ncap | A studiat sociologie (Coventry), antropologie socială (Stockholm, cu o teză despre femeile românce plecate în străinătate) și media, democrație și drepturile omului (Linnaeus). Acum studiază management la Stockholm.\nchat | A lucrat în resurse umane, cultură organizațională și comunicare internă la companii globale, scriind pentru colegi din peste 30 de țări.\nlanguages | Vorbește română, engleză, franceză și spaniolă. Învață suedeză."
  }
 },
 {
  "id": "about-why",
  "kind": "big_numbers",
  "en": {
   "heading": "Why it matters",
   "numbers": "28 | points lost in reading across OECD countries since 2015, the lowest PISA has measured (OECD, 2026).\n754 m | adults worldwide can't read. Almost two in three are women (United Nations, 2025).\n1 in 3 | 8 to 18-year-olds in the UK enjoy reading, the lowest in 20 years (National Literacy Trust, 2025).\n2 → 1 | Lessons that join reading and writing improve both (Graham et al., 2018).",
   "body": "Fewer young people read for pleasure each year, and millions never learnt to read at all. Research points to a way back: reading and writing get better together. So {{productName}} puts both in one place. Write a chapter, find readers, then read the writer next to you.",
   "sources": "OECD, 2026 | https://www.oecd.org/en/publications/pisa-2025-results-volume-i_73451bc5-en.html\nUnited Nations, 2025 | https://unstats.un.org/sdgs/report/2025/Goal-04/\nNational Literacy Trust, 2025 | https://literacytrust.org.uk/research-services/research-reports/children-and-young-peoples-reading-in-2025\nGraham et al., 2018 | https://doi.org/10.1002/rrq.194"
  },
  "ro": {
   "heading": "De ce contează",
   "numbers": "28 | de puncte pierdute la citire în țările OCDE din 2015, cel mai slab rezultat măsurat vreodată de PISA (OECD, 2026).\n754 mil. | de adulți din lume nu știu să citească. Aproape două treimi sunt femei (Organizația Națiunilor Unite, 2025).\n1 din 3 | copii și tineri de 8–18 ani din Marea Britanie citesc cu plăcere, cel mai puțin din ultimii 20 de ani (National Literacy Trust, 2025).\n2 → 1 | Lecțiile care leagă cititul de scris le îmbunătățesc pe amândouă (Graham et al., 2018).",
   "body": "Tot mai puțini tineri citesc de plăcere, iar milioane de oameni n-au învățat niciodată să citească. Cercetările arată o cale de întoarcere: cititul și scrisul cresc împreună. De aceea {{productName}} le pune pe amândouă în același loc. Scrie un capitol, găsește cititori, apoi citește-l pe scriitorul de lângă tine.",
   "sources": "OECD, 2026 | https://www.oecd.org/en/publications/pisa-2025-results-volume-i_73451bc5-en.html\nOrganizația Națiunilor Unite, 2025 | https://unstats.un.org/sdgs/report/2025/Goal-04/\nNational Literacy Trust, 2025 | https://literacytrust.org.uk/research-services/research-reports/children-and-young-peoples-reading-in-2025\nGraham et al., 2018 | https://doi.org/10.1002/rrq.194"
  }
 },
 {
  "id": "about-goals",
  "kind": "goal_cards",
  "link": "https://sdgs.un.org/goals",
  "en": {
   "heading": "The UN goals we work towards",
   "intro": "Five of the United Nations Sustainable Development Goals match what {{productName}} does every day. Here's how.",
   "goals": "4 | Quality education | Free stories, guides and private class spaces help young people read more and write better. **Targets 4.6 and 4.7:** literacy and learning for everyone.\n5 | Gender equality | Almost two in three adults who can't read are women. A free, safe place to read and write, moderated by people, helps close that gap. **Target 5.b:** technology that empowers women.\n8 | Decent work and economic growth | Writers keep every right to their work, and the next stages bring paid work for writers, editors and freelancers. **Target 8.3:** creativity and small creative businesses.\n10 | Reduced inequalities | Free to read and write, in any language, from any country. Built by a migrant and queer founder, for people often left out. **Target 10.2:** inclusion for all.\n16 | Peace, justice and strong institutions | Free expression with people moderating, a newsroom to come and a free public library at the end of the road. **Target 16.10:** public access to information.",
   "note": "{{productName}} is a supporter of the United Nations Sustainable Development Goals.",
   "link_label": "About the goals"
  },
  "ro": {
   "heading": "Obiectivele ONU pentru care lucrăm",
   "intro": "Cinci dintre Obiectivele de Dezvoltare Durabilă ale Națiunilor Unite se potrivesc cu ce face {{productName}} în fiecare zi. Iată cum.",
   "goals": "4 | Educație de calitate | Povești gratuite, ghiduri și spații private pentru clase îi ajută pe tineri să citească mai mult și să scrie mai bine. **Țintele 4.6 și 4.7:** alfabetizare și învățare pentru toți.\n5 | Egalitate de gen | Aproape două treimi dintre adulții care nu știu să citească sunt femei. Un loc gratuit și sigur pentru citit și scris, moderat de oameni, ajută la reducerea acestui decalaj. **Ținta 5.b:** tehnologie care le dă putere femeilor.\n8 | Muncă decentă și creștere economică | Scriitorii își păstrează toate drepturile, iar următoarele etape aduc muncă plătită pentru scriitori, editori și freelanceri. **Ținta 8.3:** creativitate și mici afaceri creative.\n10 | Reducerea inegalităților | Gratuit pentru citit și scris, în orice limbă, din orice țară. Construit de un fondator migrant și queer, pentru oameni lăsați adesea deoparte. **Ținta 10.2:** incluziune pentru toți.\n16 | Pace, justiție și instituții eficiente | Libertate de exprimare cu moderare făcută de oameni, o redacție în curând și o bibliotecă publică gratuită la capătul drumului. **Ținta 16.10:** acces public la informație.",
   "note": "{{productName}} susține Obiectivele de Dezvoltare Durabilă ale Națiunilor Unite.",
   "link_label": "Despre obiective"
  }
 },
 {
  "id": "about-journey",
  "kind": "journey",
  "en": {
   "heading": "The journey so far, and what's next",
   "intro": "See where we're at, check our journey, and see where we're heading.",
   "stops": "pen | Age 14 | A fan-fiction forum | Robert posts chapters and strangers read them. Writing with readers becomes the idea.\nbook | Years later | A book, and no one place for it | Writing, planning, readers and rights were spread across too many tools. So he starts building one.\nspark | Stage 1 · Now | The platform | Writing, reading, comments, forums, private messages and class spaces, plus {{classicsCount}} classics free beside new writing. Open to writers everywhere, made in Europe with European privacy. | now\nnews | Stage 2 | Newsroom | Essays, opinion and journalism get a section of their own, and writers send newsletters without giving out a personal email.\nhands | Stage 3 | Freelancers | Editors, translators and ghostwriters find paid work with writers, and clients can commission scripts and plays. A licensed provider moves the money.\nbuilding | Stage 4 | Publishers | Publishers scout new writers and send offers. Writers choose, and can always publish elsewhere.\nbookmark | Stage 5 | Our own imprint | A publishing house writers apply to. It pays for the editor, designer and marketing of every book it takes on, and later opens newspapers country by country.\ncap | Stage 6 | Academia | Open preprints, a board for PhD places and journals with their own peer review.\nlibrary | Stage 7 | A free library | A separate non-profit for a free digital library open to every school child, a reading school and, one day, a free university.",
   "here_label": "We are here",
   "end_when": "Then",
   "end_title": "Not written yet",
   "end_words": "We don't know what comes after the library yet. But it's surely going to be something, and you can help make it happen."
  },
  "ro": {
   "heading": "Drumul de până acum și ce urmează",
   "intro": "Vezi unde suntem, parcurge drumul nostru și află încotro mergem.",
   "stops": "pen | La 14 ani | Un forum de fan-fiction | Robert publică capitole, iar străinii le citesc. Scrisul alături de cititori devine ideea.\nbook | Ani mai târziu | O carte și niciun loc pentru ea | Scrisul, planificarea, cititorii și drepturile erau împrăștiate în prea multe aplicații. Așa că începe să construiască unul singur.\nspark | Etapa 1 · Acum | Platforma | Scris, citit, comentarii, forumuri, mesaje private și spații pentru clase, plus {{classicsCount}} clasici gratuiți lângă scrisul nou. Deschis scriitorilor de pretutindeni, făcut în Europa, cu intimitate europeană. | now\nnews | Etapa 2 | Redacția | Eseurile, opiniile și jurnalismul primesc o secțiune proprie, iar scriitorii trimit newslettere fără să-și dea adresa personală de email.\nhands | Etapa 3 | Freelanceri | Editori, traducători și ghostwriteri găsesc muncă plătită alături de scriitori, iar clienții pot comanda scenarii și piese. Banii trec printr-un furnizor autorizat.\nbuilding | Etapa 4 | Edituri | Editurile descoperă scriitori noi și le trimit oferte. Scriitorii aleg și pot publica oricând și în altă parte.\nbookmark | Etapa 5 | Propria editură | O editură la care scriitorii aplică. Plătește editorul, designerul și promovarea fiecărei cărți pe care o preia, iar mai târziu deschide ziare, țară cu țară.\ncap | Etapa 6 | Mediul academic | Preprinturi deschise, un panou pentru locuri la doctorat și reviste cu propria evaluare colegială.\nlibrary | Etapa 7 | O bibliotecă gratuită | Un ONG separat pentru o bibliotecă digitală gratuită, deschisă fiecărui elev, o școală de lectură și, într-o zi, o universitate gratuită.",
   "here_label": "Aici suntem",
   "end_when": "Apoi",
   "end_title": "Încă nescris",
   "end_words": "Nu știm încă ce urmează după bibliotecă. Dar sigur va exista ceva, iar tu ne poți ajuta să-l scriem."
  }
 },
 {
  "id": "about-promises",
  "kind": "icon_tiles",
  "en": {
   "heading": "Our promises",
   "tiles": "key | Writers keep the rights | Every story belongs to the person who wrote it. Publish it anywhere else, download it or delete it at any time.\nno_ai | Stories never train AI | Members' stories are never used to train AI, and never sold or handed over for it.\neye_off | Ads never follow anyone | Ads are never personalised, never inside a story and never in class spaces.\nperson_check | People moderate, not bots | A person reads every report, decides what happens and says why."
  },
  "ro": {
   "heading": "Promisiunile noastre",
   "tiles": "key | Scriitorii își păstrează drepturile | Fiecare poveste aparține celui care a scris-o. O poți publica oriunde altundeva, descărca sau șterge oricând.\nno_ai | Poveștile nu antrenează AI | Poveștile membrilor nu sunt folosite niciodată pentru a antrena AI și nu sunt vândute sau cedate în acest scop.\neye_off | Reclamele nu urmăresc pe nimeni | Reclamele nu sunt niciodată personalizate, nu apar în povești și nu apar în spațiile pentru clase.\nperson_check | Moderează oamenii, nu roboții | Un om citește fiecare raportare, decide ce se întâmplă și explică de ce."
  }
 },
 {
  "id": "about-help",
  "kind": "help_band",
  "en": {
   "heading": "Made by a small team, shaped by members",
   "body": "{{productName}} was founded by Robert and is made by a small, independent team. Members' ideas and feedback go straight into what gets built next.\n{{productName}} doesn't make money yet, so every bit of help counts. Here are four ways in.",
   "ways": "pen | Write, read and share | Post a chapter, leave a note on a line you loved and send a story to a friend. Every reader who stays makes the next stage possible.\ncode | Lend a skill | Design, code, translation, illustration, marketing, moderation or law. Tell us what you do and how many hours you have, and we'll find a fit.\nhands | Partner with us | Schools, libraries, publishers, writing groups and literacy charities: run a class space, a contest or a reading programme with us.\ncoins | Fund the next stage | Grant makers, angel investors and impact funds who care about reading: we'd like to show you the plan for the seven stages.",
   "button_label": "Write to {{contactEmail}}"
  },
  "ro": {
   "heading": "Făcut de o echipă mică, modelat de membri",
   "body": "{{productName}} a fost fondat de Robert și e făcut de o echipă mică și independentă. Ideile și părerile membrilor ajung direct în ce construim mai departe.\n{{productName}} nu face încă bani, așa că orice ajutor contează. Iată patru moduri în care poți ajuta.",
   "ways": "pen | Scrie, citește și distribuie | Publică un capitol, lasă o notă pe un rând care ți-a plăcut și trimite o poveste unui prieten. Fiecare cititor care rămâne face posibilă etapa următoare.\ncode | Oferă-ne o abilitate | Design, programare, traduceri, ilustrație, marketing, moderare sau drept. Spune-ne ce faci și câte ore ai, iar noi găsim ce ți se potrivește.\nhands | Fii partenerul nostru | Școli, biblioteci, edituri, grupuri de scriitori și ONG-uri pentru lectură: organizați cu noi un spațiu pentru clasă, un concurs sau un program de lectură.\ncoins | Finanțează etapa următoare | Finanțatori, investitori angel și fonduri de impact cărora le pasă de lectură: ne-ar plăcea să vă arătăm planul celor șapte etape.",
   "button_label": "Scrie-ne la {{contactEmail}}"
  }
 },
 {
  "id": "about-contact",
  "kind": "call_to_action",
  "link": "/contact",
  "en": {
   "heading": "Questions or ideas?",
   "body": "A person reads every message and replies by email.",
   "button_label": "Contact us"
  },
  "ro": {
   "heading": "Întrebări sau idei?",
   "body": "Un om citește fiecare mesaj și răspunde pe email.",
   "button_label": "Contactează-ne"
  }
 }
]

$about$::jsonb);

drop function pg_temp.rebuild_about(jsonb);
