/*
 * Migration: the page "Where to post your writing online", /c/where-to-post-your-writing (story
 * S1-E20-22; Sasha's drawing and words, approved by Robert, 31 Dec 2026).
 *
 * Why: people who look for a place to post a story, a poem or a play found no page of ours that
 * answers them.
 * What it does:
 *   1. A new landing page block, icon_cards: two to four cards with an icon, a few words and links.
 *   2. A hero can draw the choice of who can read a story (who_can_read), and a "More to try" box
 *      takes up to four links instead of three.
 *   3. The page in ten languages, live from today.
 *   4. Two links to it: "More to try" on Write, and the Help page on who can read a story.
 * Who reads it: landing_page() for the page and the staff editor, published_help_pages() for Help.
 * Personal data: none. RLS and grants: unchanged.
 * Errors: raises check_violation when a page would not pass the checks that Publish runs.
 * Tested in: supabase/tests/database/733-where-to-post-page.test.sql.
 */

/* ---------- 1. The blocks and their publish checks ---------- */

/*
 * landing_tool_field_rules: the text fields of the product pages' own blocks, with their limits.
 * The same rows as in landingFieldRules in src/schemas/landingPages.ts.
 * Inputs: none. Returns: one row per field. Errors: none.
 * Where it fits: landing_block_field_rules() adds these rows to its own.
 */
create or replace function public.landing_tool_field_rules()
returns table (block_kind text, field_name text, longest integer, is_required boolean)
language sql
immutable
set search_path = ''
as $$
  values
    ('picture_cards', 'heading', 80, true), ('picture_cards', 'cards', 2000, true),
    ('closing', 'heading', 80, true), ('closing', 'body', 300, false),
    ('closing', 'second_label', 40, false),
    ('try_play', 'heading', 80, true), ('try_play', 'typed_label', 60, true),
    ('try_play', 'readers_label', 60, true), ('try_play', 'scene', 600, true),
    ('rename_cast', 'heading', 80, true), ('rename_cast', 'body', 300, false),
    ('rename_cast', 'field_label', 60, true), ('rename_cast', 'name', 24, true),
    ('rename_cast', 'scene', 600, true),
    -- S1-E11-100: the links to other pages.
    ('more_links', 'heading', 80, true), ('more_links', 'links', 800, true),
    -- S1-E11-93: the Story Atlas's map with a sample story.
    ('atlas_map', 'heading', 80, true), ('atlas_map', 'body', 300, false),
    ('atlas_map', 'link_label', 40, true), ('atlas_map', 'areas', 400, true),
    ('atlas_map', 'people', 1200, true), ('atlas_map', 'ties', 1600, true),
    -- S1-E11-99: a recipe to try, the cook view and a how-to guide's card.
    ('try_recipe', 'heading', 80, true), ('try_recipe', 'serves', 2, true),
    ('try_recipe', 'ingredients', 800, true), ('try_recipe', 'recipe_steps', 1200, true),
    ('cook_view', 'heading', 80, true), ('cook_view', 'body', 300, false),
    ('cook_view', 'recipe_steps', 1200, true),
    ('guide_card', 'heading', 80, true), ('guide_card', 'body', 300, false),
    ('guide_card', 'title', 80, true), ('guide_card', 'parts', 600, true),
    -- S1-E11-97: the planner's five parts with a sample story, what a reader sees of a shared plan,
    -- and a line under a questions block's contact address.
    ('try_atlas', 'heading', 80, true), ('try_atlas', 'areas', 400, true),
    ('try_atlas', 'cast_lines', 800, true), ('try_atlas', 'sheet_role', 80, true),
    ('try_atlas', 'sheet_lines', 1200, true), ('try_atlas', 'people', 1200, true),
    ('try_atlas', 'ties', 1600, true), ('try_atlas', 'world_names', 600, true),
    ('try_atlas', 'entry_text', 800, true), ('try_atlas', 'rules_label', 60, true),
    ('try_atlas', 'world_rules', 600, true), ('try_atlas', 'act_chapters', 1600, true),
    ('try_atlas', 'idea_lines', 1200, true),
    ('plan_share', 'heading', 80, true), ('plan_share', 'body', 300, false),
    ('plan_share', 'reached_label', 60, true), ('plan_share', 'title', 80, true),
    ('plan_share', 'story_name', 80, true), ('plan_share', 'shared_cast', 800, true),
    ('questions', 'note', 200, false),
    -- S1-E11-94: a passage to try the reader with, classics in their languages and the two story rows.
    ('try_reader', 'heading', 80, true), ('try_reader', 'passage_lines', 800, true),
    ('try_reader', 'note', 120, true), ('try_reader', 'link_label', 40, true),
    ('try_reader', 'chapter_path', 200, true),
    ('classics_languages', 'heading', 80, true), ('classics_languages', 'body', 300, false),
    ('classics_languages', 'link_label', 40, true), ('classics_languages', 'classic_lines', 1600, true),
    ('trending_row', 'heading', 80, true), ('completed_row', 'heading', 80, true),
    -- S1-E11-95: a story's lines with their comments, and two lists side by side.
    ('try_comments', 'heading', 80, true), ('try_comments', 'talk_lines', 1600, true),
    ('try_comments', 'note', 80, true),
    ('two_lists', 'heading', 80, true), ('two_lists', 'body', 300, false),
    ('two_lists', 'left_title', 80, true), ('two_lists', 'left_intro', 120, false),
    ('two_lists', 'left_lines', 800, true), ('two_lists', 'left_link', 120, true),
    ('two_lists', 'right_title', 80, true), ('two_lists', 'right_intro', 120, false),
    ('two_lists', 'right_lines', 800, true), ('two_lists', 'right_link', 120, true),
    -- S1-E11-96: a class space, class points and a certificate to change, and the closing band's
    -- own main button.
    ('class_room', 'heading', 80, true), ('class_room', 'room_meta', 80, false),
    ('class_room', 'task_title', 80, true), ('class_room', 'task_due', 60, true),
    ('class_room', 'task_reminder', 80, false), ('class_room', 'student_lines', 400, true),
    ('class_points', 'heading', 80, true), ('class_points', 'body', 300, true),
    ('class_points', 'point_lines', 400, true),
    ('try_certificate', 'heading', 80, true), ('try_certificate', 'body', 300, true),
    ('try_certificate', 'person_name', 40, true), ('try_certificate', 'programme_name', 80, true),
    ('try_certificate', 'class_name', 60, true), ('try_certificate', 'teacher_name', 60, true),
    ('closing', 'button_label', 40, false),
    -- S1-E11-98: a space to name and color.
    ('try_space', 'heading', 60, true), ('try_space', 'owner_name', 40, true),
    ('try_space', 'body', 300, true), ('try_space', 'thread_lines', 600, true),
    ('try_space', 'space_rules', 400, true),
    -- S1-E20-22: two to four cards with an icon.
    ('icon_cards', 'heading', 80, true), ('icon_cards', 'body', 200, false),
    ('icon_cards', 'icon_lines', 2000, true);
$$;

comment on function public.landing_tool_field_rules() is
  'Internal: the text fields of the product pages'' own landing page blocks, with their limits (S1-E11-92).';
revoke all on function public.landing_tool_field_rules() from public;

/*
 * landing_icon_card_problems: the lines of an icon_cards block (S1-E20-22), read by
 * src/features/landing-pages/lib/iconCardLines.ts. Inputs: the block and its path ("blocks.3").
 * Returns: the problems, empty when the block is fine or of another kind.
 *   - 2 to 4 cards, the same number in both languages, each "Title | words | icon | tint | links";
 *   - the icon is one the page can draw; the tint and the links may be left out;
 *   - a link is "Its words > /address", one of our own pages, and ";" stands between two links.
 * Where it fits: landing_tool_problems(). Errors: none.
 */
create or replace function public.landing_icon_card_problems(block jsonb, block_path text)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select case when block ->> 'kind' = 'icon_cards' then
    public.landing_about_lines_problems(block, block_path, 'icon_lines', 2, 4,
      '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\| *(key|eye|chat|tag|text_lines|members) *'
      || '(\| *(lilac|sky|yellow|pink|green)? *'
      || '(\| *[^|;>]*[^|;> ][^|;>]*> */[a-z0-9_-][a-z0-9/_-]* *'
      || '(; *[^|;>]*[^|;> ][^|;>]*> */[a-z0-9_-][a-z0-9/_-]* *)*)?)?$')
  else '{}'::text[] end;
$$;

comment on function public.landing_icon_card_problems(jsonb, text) is
  'Internal: the line format of the landing page block with icon cards, icon_cards (S1-E20-22).';
revoke all on function public.landing_icon_card_problems(jsonb, text) from public;

/*
 * landing_tool_problems: what the product pages' blocks need beyond their text fields.
 * Inputs: the block and its path ("blocks.3"). Returns: the problems, empty when the block is fine.
 *   - picture_cards: 2 to 6 lines, the same number in both languages, each
 *     "Title | words | picture | item ; item" with a picture the page can draw
 *     (pictureCardKinds in src/features/landing-pages/lib/pictureCardLines.ts), and a tint at the
 *     end if the card has its own (S1-E11-93);
 *   - atlas_map (S1-E11-93; read by lib/atlasSample.ts): 2 to 8 areas "Name | number", 2 to 12
 *     people "Name | who they are" with "| protagonist" for the lead, 1 to 20 ties
 *     "Name | kind | Name" between people of the list, with the staff's own words after kind custom;
 *   - try_recipe, cook_view and guide_card (S1-E11-99; read by lib/recipeSample.ts): 1 to 20
 *     ingredients "amount | unit | ingredient", 2 to 12 steps "words | minutes | start", 1 to 6
 *     guide parts "Name | words", and a recipe that serves 1 to 99;
 *   - try_atlas (S1-E11-97): the lines of atlas_map, plus those of landing_plan_sample_problems(),
 *     which also reads plan_share;
 *   - try_reader and classics_languages (S1-E11-94): landing_reading_sample_problems();
 *   - try_comments and two_lists (S1-E11-95): landing_together_problems();
 *   - class_room and class_points (S1-E11-96): landing_class_problems();
 *   - try_space (S1-E11-98): landing_space_problems();
 *   - icon_cards (S1-E20-22): landing_icon_card_problems();
 *   - more_links: one to four of our own pages, a name and a few words each;
 *   - a closing band with its own button (S1-E11-96) needs that button's link.
 *   - any block with a tint: one of the five tints (landingTints in src/schemas/landingPages.ts);
 *   - closing: a second link's words need an address, and the address is one of our own pages, a
 *     query allowed ("/discover/all/classics?category=plays"), or an https address; its picture is
 *     one of the four (landingClosingPictures). The links of atlas_map and
 *     classics_languages follow the same rule.
 * Where it fits: landing_block_extra_problems(), for every block. Errors: none.
 */
create or replace function public.landing_tool_problems(block jsonb, block_path text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := '{}';
  second_link text := btrim(coalesce(block ->> 'link', ''));
  has_second_label boolean;
  language_code text;
  tie text;
  people text[];
begin
  -- Step 1: the cards' lines.
  if block ->> 'kind' = 'picture_cards' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'cards', 2, 6,
      '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\| *(list|checks|pick|direction|cover|message|devices|byline|link|search|series|tags|clock|lock|flag) *\|[^|]*[^| ][^|]*(\| *(lilac|sky|yellow|pink|green) *)?$');
  end if;
  -- Step 1b (S1-E11-100; up to four since S1-E20-22): the links to other pages, all our own, "/" once at the start.
  if block ->> 'kind' = 'more_links' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'links', 1, 4,
      '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\| */[a-z0-9_-][a-z0-9/_-]*(\?[a-z0-9_=&-]+)? *$');
  end if;
  -- Step 1c (S1-E11-93): the Story Atlas's sample story.
  if block ->> 'kind' in ('atlas_map', 'try_atlas') then
    problems := problems
      || public.landing_about_lines_problems(block, block_path, 'areas', 2, 8,
        '^[^|]*[^| ][^|]*\| *[0-9]+ *$')
      || public.landing_about_lines_problems(block, block_path, 'people', 2, 12,
        '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*(\| *protagonist *)?$')
      || public.landing_about_lines_problems(block, block_path, 'ties', 1, 20,
        '^[^|]*[^| ][^|]*\| *((parent_of|sibling_of|partner_of|cousin_of|loves|made|friend_of|ally_of|mentors|works_for|enemy_of|resents|killed) *\|[^|]*[^| ][^|]*|custom *\|[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*)$');
    -- A tie names two people of the same language's list, or the map would leave it out.
    foreach language_code in array array['ro', 'en'] loop
      select array_agg(btrim(split_part(person, '|', 1))) into people
      from unnest(public.landing_plan_lines(block #>> array[language_code, 'people'])) as person;
      foreach tie in array public.landing_plan_lines(block #>> array[language_code, 'ties']) loop
        if not array[btrim(split_part(tie, '|', 1)), btrim(split_part(tie, '|', 3))] <@ people then
          problems := problems || (block_path || '.' || language_code || '.ties:bad_line');
        end if;
      end loop;
    end loop;
  end if;
  -- Step 1d (S1-E11-99): the sample recipe, the cook view and the guide's card.
  if block ->> 'kind' = 'try_recipe' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'ingredients', 1, 20,
      '^ *([0-9]+([.,/][0-9]+)?)? *\|[^|]*\|[^|]*[^| ][^|]*$');
    foreach language_code in array array['ro', 'en'] loop
      if coalesce(block #>> array[language_code, 'serves'], '') !~ '^ *[1-9][0-9]? *$' then
        problems := problems || (block_path || '.' || language_code || '.serves:bad_line');
      end if;
    end loop;
  end if;
  if block ->> 'kind' in ('try_recipe', 'cook_view') then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'recipe_steps', 2, 12,
      '^[^|]*[^| ][^|]*(\| *[0-9]{0,3} *(\| *start *)?)?$');
  end if;
  if block ->> 'kind' = 'guide_card' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'parts', 1, 6,
      '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*$');
  end if;
  -- Step 1e (S1-E11-97): the sample plan and the plan a reader sees.
  problems := problems || public.landing_plan_sample_problems(block, block_path);
  -- Step 1f (S1-E11-94): the passage to try the reader with, and the classics in their languages.
  problems := problems || public.landing_reading_sample_problems(block, block_path);
  -- Step 1g (S1-E11-95): a story's lines with their comments, and the two lists.
  problems := problems || public.landing_together_problems(block, block_path);
  -- Step 1h (S1-E11-96): the class and its points, and the link of the closing band's own button.
  problems := problems || public.landing_class_problems(block, block_path);
  if block ->> 'kind' = 'closing' and coalesce(block #>> '{en,button_label}', '') <> ''
     and coalesce(block ->> 'link', '') = '' then
    problems := problems || (block_path || '.link:empty');
  end if;
  -- Step 1i (S1-E11-98): the threads and the rules of a space.
  problems := problems || public.landing_space_problems(block, block_path);
  -- Step 1j (S1-E20-22): the cards with an icon.
  problems := problems || public.landing_icon_card_problems(block, block_path);
  -- Step 2: the band's tint, when one is set.
  if block ? 'tint' and coalesce(block ->> 'tint', '') not in ('lilac', 'sky', 'yellow', 'pink', 'green') then
    problems := problems || (block_path || '.tint:unknown');
  end if;
  -- Step 2b (S1-E11-93): the closing band's picture, when one is set.
  if block ? 'closing_picture'
    and coalesce(block ->> 'closing_picture', '') not in ('unravel', 'paper', 'yarn', 'fluff') then
    problems := problems || (block_path || '.closing_picture:unknown');
  end if;
  -- Step 3: the closing band's second link, and the links of the Atlas map and the classics.
  if block ->> 'kind' in ('closing', 'atlas_map', 'classics_languages') then
    has_second_label := btrim(coalesce(block #>> '{ro,second_label}', '')) <> ''
      or btrim(coalesce(block #>> '{en,second_label}', '')) <> ''
      or block ->> 'kind' in ('atlas_map', 'classics_languages');
    if second_link = '' and has_second_label then
      problems := problems || (block_path || '.link:empty');
    elsif second_link <> ''
      and second_link !~ '^(/([a-z0-9_-][a-z0-9/_-]*(\?[a-z0-9_=&-]+)?)?|https://[^\s]+)$' then
      problems := problems || (block_path || '.link:bad_link');
    end if;
  end if;
  return problems;
end;
$$;

comment on function public.landing_tool_problems(jsonb, text) is
  'Internal: a product page block''s problems beyond its text fields: line formats, tint, picture and link (S1-E11-92, S1-E11-93).';
revoke all on function public.landing_tool_problems(jsonb, text) from public;

/*
 * landing_block_extra_problems: a block's problems beyond its text fields. The same body as before;
 * S1-E20-22 adds the hero that shows who can read a story.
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
                     || public.landing_about_problems(block, block_path)
                     || public.landing_tool_problems(block, block_path);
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
  -- S1-E11-92: a product page's hero ("tool") draws the page's own try box, which is read as text
  -- and has its own words, so there is no picture to describe.
  if showcase_kind not in ('', 'tool') then
    if showcase_kind not in ('editor', 'reader', 'forum', 'class_space', 'cover_wall', 'who_can_read') then
      problems := problems || (block_path || '.showcase:unknown');
    end if;
    foreach language_code in array array['ro', 'en'] loop
      if btrim(coalesce(block #>> array[language_code, 'showcase_alt'], '')) = '' then
        problems := problems || (block_path || '.' || language_code || '.showcase_alt:empty');
      end if;
    end loop;
  end if;
  -- S1-E20-22: the card with a writer's choice has its own words: a title, one to three choices, one
  -- a line, and what the first one means.
  if showcase_kind = 'who_can_read' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'showcase_lines', 1, 3,
      '^[^|]*[^| ][^|]*$');
    foreach language_code in array array['ro', 'en'] loop
      if btrim(coalesce(block #>> array[language_code, 'showcase_title'], '')) = '' then
        problems := problems || (block_path || '.' || language_code || '.showcase_title:empty');
      end if;
      if btrim(coalesce(block #>> array[language_code, 'showcase_text'], '')) = '' then
        problems := problems || (block_path || '.' || language_code || '.showcase_text:empty');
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
  'Internal: a landing page block''s problems beyond its text fields, a hero''s button link, product picture and the plan, signature, About us and product page blocks'' lines included (S1-E11-14, BOOKS-A10, LANDING-CTA, PLANS-1, LANDING-FIX-1b, ABOUT-3, S1-E11-92, S1-E20-22).';
revoke all on function public.landing_block_extra_problems(jsonb, text) from public;

/* ---------- 2. The page ---------- */

/*
 * pg_temp.publish_page: publishes, from today, one information landing page with the content given.
 * A page that doesn't exist yet is made first. A page that is live keeps its own "More to try" box
 * (more_links, S1-E11-100), put back before the last block, so its links stay as they are.
 * A temporary function, gone at the end of this file.
 * Inputs: page_slug (the address after /c/) and page_content (the theme, search words and blocks).
 * Errors: raises check_violation when the content would not pass Publish in the editor.
 */
create function pg_temp.publish_page(page_slug text, page_content jsonb)
returns void
language plpgsql
as $$
declare
  found_page_id uuid;
  more_links jsonb;
  blocks jsonb := page_content -> 'blocks';
  content_problems text[];
begin
  -- Step 1: the page, made now when it is new.
  insert into public.landing_pages (slug, page_type)
  values (page_slug, 'information')
  on conflict (slug) do nothing;
  select pages.id into found_page_id from public.landing_pages as pages where pages.slug = page_slug;
  -- Step 2: the live page's "More to try" box, unless the new content brings its own.
  select live_block.value into more_links
  from public.landing_page_live_version(found_page_id) as live
  cross join lateral jsonb_array_elements(live.content -> 'blocks') as live_block (value)
  where live_block.value ->> 'kind' = 'more_links'
  limit 1;
  if more_links is not null and not blocks @> '[{"kind": "more_links"}]'::jsonb then
    blocks := jsonb_insert(blocks, array[(jsonb_array_length(blocks) - 1)::text], more_links);
  end if;
  page_content := jsonb_set(page_content, '{blocks}', blocks);
  -- Step 3: the same checks as Publish in the editor; nothing goes live with a problem.
  content_problems := public.landing_page_problems('information', page_content);
  if cardinality(content_problems) > 0 then
    raise exception 'The % page has problems: %', page_slug, content_problems
      using errcode = 'check_violation';
  end if;
  -- Step 4: one published version from today, unless it is already there.
  insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
  select found_page_id, page_content, 'published', public.romania_today(), clock_timestamp()
  where not exists (
    select 1 from public.landing_page_versions as versions
    where versions.page_id = found_page_id and versions.show_from = public.romania_today()
      and versions.content = page_content);
end;
$$;

select pg_temp.publish_page('where-to-post-your-writing', $json$
{
 "theme": "plum",
 "search": {
  "hidden": false,
  "en": {
   "title": "Where to post your writing online: 4 things to check",
   "description": "Where to post stories, poems and plays online, and four things to check before you do. On {{productName}} posting is free, and the text stays yours."
  },
  "ro": {
   "title": "Unde îți publici textele online: 4 lucruri de verificat",
   "description": "Unde poți publica povești, poezii și piese de teatru online și ce să verifici înainte. Pe {{productName}} publici gratuit, iar textul rămâne al tău."
  },
  "sv": {
   "title": "Publicera texter på nätet: 4 saker att kolla först",
   "description": "Var du kan publicera berättelser, dikter och pjäser på nätet, och fyra saker att kolla först. På {{productName}} är det gratis, och texten är fortfarande din."
  },
  "nb": {
   "title": "Publisere tekster på nett: 4 ting å sjekke først",
   "description": "Hvor du kan publisere fortellinger, dikt og skuespill på nett, og fire ting å sjekke først. På {{productName}} er det gratis, og teksten er fortsatt din."
  },
  "da": {
   "title": "Udgiv dine tekster på nettet: 4 ting at tjekke først",
   "description": "Hvor du kan udgive fortællinger, digte og skuespil på nettet, og fire ting at tjekke først. På {{productName}} er det gratis, og teksten er stadig din."
  },
  "de": {
   "title": "Texte online veröffentlichen: 4 Dinge vorab prüfen",
   "description": "Wo du Geschichten, Gedichte und Theaterstücke online veröffentlichst und was du vorher prüfst. Auf {{productName}} ist es kostenlos, und der Text bleibt deiner."
  },
  "fr": {
   "title": "Où publier tes textes en ligne : 4 points à vérifier",
   "description": "Où publier des histoires, des poèmes et des pièces en ligne, et quatre points à vérifier avant. Sur {{productName}}, c’est gratuit, et le texte reste à toi."
  },
  "es": {
   "title": "Dónde publicar tus textos en línea: 4 cosas que revisar",
   "description": "Dónde publicar historias, poemas y obras de teatro en línea, y cuatro cosas que revisar antes. En {{productName}} es gratis y el texto sigue siendo tuyo."
  },
  "it": {
   "title": "Dove pubblicare i tuoi testi online: 4 cose da controllare",
   "description": "Dove pubblicare storie, poesie e testi teatrali online, e quattro cose da controllare prima. Su {{productName}} è gratis e il testo resta tuo."
  },
  "pt": {
   "title": "Onde publicar seus textos online: 4 coisas para conferir",
   "description": "Onde publicar histórias, poemas e peças de teatro online, e quatro coisas para conferir antes. No {{productName}} é grátis, e o texto continua seu."
  }
 },
 "blocks": [
  {
   "id": "where-hero",
   "kind": "hero",
   "link": "/write/new",
   "showcase": "who_can_read",
   "tint": "green",
   "en": {
    "title": "Where to post your writing online",
    "intro": "That story has been in a folder long enough. Post it here for free. It stays yours, readers can comment, and you can delete it when you want.",
    "button_label": "Start a story",
    "member_button_label": "Start a story",
    "showcase_title": "Who can read it",
    "showcase_lines": "Public\nUnlisted\nPrivate",
    "showcase_text": "Found in Read, search, tags and on the profile.",
    "showcase_alt": "The choice a writer makes when publishing: Public, Unlisted or Private. Public is picked."
   },
   "ro": {
    "title": "Unde îți publici textele online",
    "intro": "Povestea aia a stat destul într-un folder. Publică-o aici, gratuit. Rămâne a ta, cititorii pot comenta și o poți șterge când vrei.",
    "button_label": "Începe o poveste",
    "member_button_label": "Începe o poveste",
    "showcase_title": "Cine o poate citi",
    "showcase_lines": "Publică\nNelistată\nPrivată",
    "showcase_text": "Apare în Citește, căutare, etichete și pe profil.",
    "showcase_alt": "Alegerea de la publicare: Publică, Nelistată sau Privată. Este aleasă opțiunea Publică."
   },
   "sv": {
    "title": "Var kan jag publicera mina texter på nätet?",
    "intro": "Den där berättelsen har legat i en mapp länge nog. Publicera den här, gratis. Den är fortfarande din, läsarna kan kommentera och du kan radera den när du vill.",
    "button_label": "Börja på en berättelse",
    "member_button_label": "Börja på en berättelse",
    "showcase_title": "Vem kan läsa den",
    "showcase_lines": "Offentlig\nOlistad\nPrivat",
    "showcase_text": "Går att hitta i Läs, i sökningen, bland taggarna och på profilen.",
    "showcase_alt": "Valet när en berättelse publiceras: Offentlig, Olistad eller Privat. Offentlig är valt."
   },
   "nb": {
    "title": "Hvor kan jeg publisere tekstene mine på nett?",
    "intro": "Den fortellingen har ligget lenge nok i en mappe. Publiser den her, gratis. Den er fortsatt din, leserne kan kommentere, og du kan slette den når du vil.",
    "button_label": "Begynn på en fortelling",
    "member_button_label": "Begynn på en fortelling",
    "showcase_title": "Hvem kan lese den",
    "showcase_lines": "Offentlig\nIkke listet\nPrivat",
    "showcase_text": "Finnes i Les, i søk, under emneord og på profilen.",
    "showcase_alt": "Valget når en fortelling publiseres: Offentlig, Ikke listet eller Privat. Offentlig er valgt."
   },
   "da": {
    "title": "Hvor kan jeg udgive mine tekster på nettet?",
    "intro": "Den fortælling har ligget længe nok i en mappe. Læg den op her, gratis. Den er stadig din, læserne kan kommentere, og du kan slette den, når du vil.",
    "button_label": "Begynd på en fortælling",
    "member_button_label": "Begynd på en fortælling",
    "showcase_title": "Hvem kan læse den",
    "showcase_lines": "Offentlig\nIkke listet\nPrivat",
    "showcase_text": "Findes i Læs, søgningen, emneord og på profilen.",
    "showcase_alt": "Valget, når en fortælling publiceres: Offentlig, Ikke listet eller Privat. Offentlig er valgt."
   },
   "de": {
    "title": "Wo kann ich meine Texte online veröffentlichen?",
    "intro": "Diese Geschichte liegt schon lange genug in einem Ordner. Veröffentliche sie hier, kostenlos. Sie bleibt deine, Lesende können sie kommentieren, und du kannst sie löschen, wann du willst.",
    "button_label": "Geschichte beginnen",
    "member_button_label": "Geschichte beginnen",
    "showcase_title": "Wer sie lesen kann",
    "showcase_lines": "Öffentlich\nNicht gelistet\nPrivat",
    "showcase_text": "Zu finden unter „Lesen“, in der Suche, bei den Schlagwörtern und im Profil.",
    "showcase_alt": "Die Auswahl beim Veröffentlichen: Öffentlich, Nicht gelistet oder Privat. Öffentlich ist ausgewählt."
   },
   "fr": {
    "title": "Où publier tes textes en ligne",
    "intro": "Cette histoire dort dans un dossier depuis assez longtemps. Publie-la ici, gratuitement. Elle reste à toi, on peut la commenter, et tu peux la supprimer quand tu veux.",
    "button_label": "Commencer une histoire",
    "member_button_label": "Commencer une histoire",
    "showcase_title": "Qui peut la lire",
    "showcase_lines": "Publique\nNon répertoriée\nPrivée",
    "showcase_text": "On la trouve dans Lire, la recherche, les tags et sur le profil.",
    "showcase_alt": "Le choix au moment de publier : Publique, Non répertoriée ou Privée. L’option Publique est sélectionnée."
   },
   "es": {
    "title": "Dónde publicar tus textos en línea",
    "intro": "Esa historia ya lleva demasiado tiempo en una carpeta. Publícala aquí, gratis. Sigue siendo tuya, los lectores pueden comentarla y puedes eliminarla cuando quieras.",
    "button_label": "Empezar una historia",
    "member_button_label": "Empezar una historia",
    "showcase_title": "Quién puede leerla",
    "showcase_lines": "Pública\nSolo con enlace\nPrivada",
    "showcase_text": "Se encuentra en Leer, en la búsqueda, en las etiquetas y en el perfil.",
    "showcase_alt": "La elección al publicar: Pública, Solo con enlace o Privada. Está seleccionada la opción Pública."
   },
   "it": {
    "title": "Dove pubblicare i tuoi testi online",
    "intro": "Quella storia è rimasta in una cartella abbastanza a lungo. Pubblicala qui, gratis. Resta tua, i lettori possono commentarla e puoi eliminarla quando vuoi.",
    "button_label": "Inizia una storia",
    "member_button_label": "Inizia una storia",
    "showcase_title": "Chi può leggerla",
    "showcase_lines": "Pubblica\nSolo con il link\nPrivata",
    "showcase_text": "Si trova in Leggi, nella ricerca, nei tag e sul profilo.",
    "showcase_alt": "La scelta al momento di pubblicare: Pubblica, Solo con il link o Privata. È selezionata l’opzione Pubblica."
   },
   "pt": {
    "title": "Onde publicar seus textos online",
    "intro": "Essa história já ficou tempo demais em uma pasta. Publique aqui, de graça. Ela continua sua, os leitores podem comentar e você pode excluí-la quando quiser.",
    "button_label": "Começar uma história",
    "member_button_label": "Começar uma história",
    "showcase_title": "Quem pode ler",
    "showcase_lines": "Pública\nNão listada\nPrivada",
    "showcase_text": "Aparece em Ler, na busca, nas tags e no perfil.",
    "showcase_alt": "A escolha na hora de publicar: Pública, Não listada ou Privada. A opção Pública está selecionada."
   }
  },
  {
   "id": "where-checks",
   "kind": "icon_cards",
   "en": {
    "heading": "Four things to check before you post",
    "body": "Check them anywhere, and here too.",
    "icon_lines": "Is it still yours? | Look for the word “exclusive”. It can mean that you can’t post the story anywhere else. | key\nWho can open it? | You don’t want your aunt to find the draft before it’s ready. | eye\nCan people comment? | If they can’t, you’ll never know which part made them laugh. | chat\nWhat does it cost? | If it isn’t free, ask what happens to the story when you stop paying. | tag"
   },
   "ro": {
    "heading": "Patru lucruri de verificat înainte să publici",
    "body": "Verifică-le oriunde, și aici la fel.",
    "icon_lines": "Mai e a ta? | Caută cuvântul „exclusiv”. Poate însemna că nu mai ai voie să publici povestea în altă parte. | key\nCine o poate deschide? | Nu vrei ca mătușa să găsească ciorna înainte să fie gata. | eye\nSe poate comenta? | Dacă nu, n-o să afli niciodată la ce parte au râs. | chat\nCât costă? | Dacă nu e gratuit, întreabă ce se întâmplă cu povestea când nu mai plătești. | tag"
   },
   "sv": {
    "heading": "Fyra saker att kolla innan du publicerar",
    "body": "Kolla dem var du än publicerar, även här.",
    "icon_lines": "Är den fortfarande din? | Leta efter ordet ”exklusiv”. Det kan betyda att du inte får publicera berättelsen någon annanstans. | key\nVem kan öppna den? | Du vill inte att din moster hittar utkastet innan det är klart. | eye\nGår det att kommentera? | Om inte får du aldrig veta vilket ställe de skrattade åt. | chat\nVad kostar det? | Om det inte är gratis, fråga vad som händer med berättelsen när du slutar betala. | tag"
   },
   "nb": {
    "heading": "Fire ting å sjekke før du publiserer",
    "body": "Sjekk dem uansett hvor du publiserer, også her.",
    "icon_lines": "Er den fortsatt din? | Se etter ordet «eksklusiv». Det kan bety at du ikke får publisere fortellingen noe annet sted. | key\nHvem kan åpne den? | Du vil ikke at tanta di skal finne utkastet før det er ferdig. | eye\nKan folk kommentere? | Hvis ikke får du aldri vite hvor de lo. | chat\nHva koster det? | Hvis det ikke er gratis, spør hva som skjer med fortellingen når du slutter å betale. | tag"
   },
   "da": {
    "heading": "Fire ting at tjekke, før du publicerer",
    "body": "Tjek dem alle steder, også her.",
    "icon_lines": "Er den stadig din? | Kig efter ordet »eksklusiv«. Det kan betyde, at du ikke må lægge fortællingen op andre steder. | key\nHvem kan åbne den? | Du vil ikke have, at din moster finder kladden, før den er færdig. | eye\nKan folk kommentere? | Hvis ikke, finder du aldrig ud af, hvor de grinede. | chat\nHvad koster det? | Hvis det ikke er gratis, så spørg, hvad der sker med fortællingen, når du holder op med at betale. | tag"
   },
   "de": {
    "heading": "Vier Dinge, die du vorher prüfen solltest",
    "body": "Prüfe sie überall, auch hier.",
    "icon_lines": "Gehört sie noch dir? | Achte auf das Wort „exklusiv“. Es kann heißen, dass du die Geschichte nirgendwo sonst veröffentlichen darfst. | key\nWer kann sie öffnen? | Deine Tante soll den Entwurf nicht finden, bevor er fertig ist. | eye\nKann man kommentieren? | Wenn nicht, erfährst du nie, an welcher Stelle gelacht wurde. | chat\nWas kostet es? | Wenn es nicht kostenlos ist, frag, was mit der Geschichte passiert, wenn du nicht mehr zahlst. | tag"
   },
   "fr": {
    "heading": "Quatre choses à vérifier avant de publier",
    "body": "Vérifie-les partout, et ici aussi.",
    "icon_lines": "Est-elle toujours à toi ? | Cherche le mot « exclusif ». Il peut vouloir dire que tu ne peux publier l’histoire nulle part ailleurs. | key\nQui peut l’ouvrir ? | Tu ne veux pas que ta tante trouve le brouillon avant qu’il soit prêt. | eye\nPeut-on la commenter ? | Sinon, tu ne sauras jamais quel passage a fait rire. | chat\nCombien ça coûte ? | Si ce n’est pas gratuit, demande ce que devient l’histoire quand tu arrêtes de payer. | tag"
   },
   "es": {
    "heading": "Cuatro cosas que revisar antes de publicar",
    "body": "Revísalas en cualquier sitio, y aquí también.",
    "icon_lines": "¿Sigue siendo tuya? | Busca la palabra “exclusiva”. Puede significar que no puedes publicar la historia en ningún otro lugar. | key\n¿Quién puede abrirla? | No quieres que tu tía encuentre el borrador antes de que esté listo. | eye\n¿Se puede comentar? | Si no se puede, nunca sabrás qué parte les hizo reír. | chat\n¿Cuánto cuesta? | Si no es gratis, pregunta qué pasa con la historia cuando dejes de pagar. | tag"
   },
   "it": {
    "heading": "Quattro cose da controllare prima di pubblicare",
    "body": "Controllale ovunque, anche qui.",
    "icon_lines": "È ancora tua? | Cerca la parola “esclusiva”. Può voler dire che non puoi pubblicare la storia da nessun’altra parte. | key\nChi può aprirla? | Non vuoi che tua zia trovi la bozza prima che sia pronta. | eye\nSi può commentare? | Se non si può, non saprai mai quale punto li ha fatti ridere. | chat\nQuanto costa? | Se non è gratis, chiedi che cosa succede alla storia quando smetti di pagare. | tag"
   },
   "pt": {
    "heading": "Quatro coisas para conferir antes de publicar",
    "body": "Confira em qualquer lugar, e aqui também.",
    "icon_lines": "Ela continua sua? | Procure a palavra “exclusiva”. Ela pode querer dizer que você não pode publicar a história em nenhum outro lugar. | key\nQuem pode abrir? | Você não quer que sua tia encontre o rascunho antes da hora. | eye\nDá para comentar? | Se não dá, você nunca vai saber em que parte as pessoas riram. | chat\nQuanto custa? | Se não é de graça, pergunte o que acontece com a história quando você parar de pagar. | tag"
   }
  },
  {
   "id": "where-here",
   "kind": "facts_table",
   "tint": "lilac",
   "en": {
    "heading": "How it works on {{productName}}",
    "entries": [
     {
      "title": "Who owns it",
      "body": "You do. Our permission to show it isn’t exclusive, so you can post it anywhere else too."
     },
     {
      "title": "Who can read it",
      "body": "Other members can’t see a draft. When you publish, you choose: public, only people with the link, or only you. Members old enough for the rating can read a public story. Visitors see the start of a chapter at most."
     },
     {
      "title": "Cost",
      "body": "Posting is free."
     },
     {
      "title": "Deleting",
      "body": "Delete a story, and our permission to show it ends. Copies can stay in backups for up to 30 days, or longer while a report is open."
     }
    ]
   },
   "ro": {
    "heading": "Cum funcționează pe {{productName}}",
    "entries": [
     {
      "title": "A cui e",
      "body": "A ta. Permisiunea noastră de a o arăta nu e exclusivă, așa că o poți publica oriunde altundeva."
     },
     {
      "title": "Cine o poate citi",
      "body": "Alți membri nu pot vedea o ciornă. Când publici, alegi: publică, doar pentru cine are linkul sau doar pentru tine. Membrii care au vârsta cerută de clasificare pot citi o poveste publică. Vizitatorii văd cel mult începutul unui capitol."
     },
     {
      "title": "Cost",
      "body": "Publicarea e gratuită."
     },
     {
      "title": "Ștergere",
      "body": "Când ștergi o poveste, permisiunea noastră de a o arăta se încheie. Copiile pot rămâne în copiile de siguranță cel mult 30 de zile sau mai mult cât timp o raportare e deschisă."
     }
    ]
   },
   "sv": {
    "heading": "Så fungerar det på {{productName}}",
    "entries": [
     {
      "title": "Vem äger den",
      "body": "Du. Vår tillåtelse att visa den är inte exklusiv, så du kan publicera den var du vill utöver här."
     },
     {
      "title": "Vem kan läsa den",
      "body": "Andra medlemmar kan inte se ett utkast. När du publicerar väljer du: offentlig, bara de som har länken, eller bara du. Medlemmar som är gamla nog för åldersgränsen kan läsa en offentlig berättelse. Besökare ser som mest början av ett kapitel."
     },
     {
      "title": "Kostnad",
      "body": "Det är gratis att publicera."
     },
     {
      "title": "Radering",
      "body": "När du raderar en berättelse upphör vår tillåtelse att visa den. Kopior kan finnas kvar i säkerhetskopior i upp till 30 dagar, eller längre medan en anmälan är öppen."
     }
    ]
   },
   "nb": {
    "heading": "Slik fungerer det på {{productName}}",
    "entries": [
     {
      "title": "Hvem eier den",
      "body": "Du. Tillatelsen vår til å vise den er ikke eksklusiv, så du kan publisere den hvor som helst ellers også."
     },
     {
      "title": "Hvem kan lese den",
      "body": "Andre medlemmer kan ikke se et utkast. Når du publiserer, velger du: offentlig, bare de som har lenken, eller bare du. Medlemmer som er gamle nok for aldersgrensen, kan lese en offentlig fortelling. Besøkende ser høyst begynnelsen av et kapittel."
     },
     {
      "title": "Pris",
      "body": "Det er gratis å publisere."
     },
     {
      "title": "Sletting",
      "body": "Når du sletter en fortelling, opphører tillatelsen vår til å vise den. Kopier kan bli liggende i sikkerhetskopier i opptil 30 dager, eller lenger mens en rapport er åpen."
     }
    ]
   },
   "da": {
    "heading": "Sådan fungerer det på {{productName}}",
    "entries": [
     {
      "title": "Hvem ejer den",
      "body": "Det gør du. Vores tilladelse til at vise den er ikke eksklusiv, så du kan også udgive den alle andre steder."
     },
     {
      "title": "Hvem kan læse den",
      "body": "Andre medlemmer kan ikke se en kladde. Når du publicerer, vælger du: offentlig, kun dem med linket eller kun dig. Medlemmer, der er gamle nok til aldersgrænsen, kan læse en offentlig fortælling. Besøgende ser højst begyndelsen af et kapitel."
     },
     {
      "title": "Pris",
      "body": "Det er gratis at publicere."
     },
     {
      "title": "Sletning",
      "body": "Når du sletter en fortælling, ophører vores tilladelse til at vise den. Kopier kan blive i sikkerhedskopier i op til 30 dage, eller længere, mens en rapport er åben."
     }
    ]
   },
   "de": {
    "heading": "So läuft es auf {{productName}}",
    "entries": [
     {
      "title": "Wem sie gehört",
      "body": "Dir. Unsere Erlaubnis, sie zu zeigen, ist nicht exklusiv. Du kannst sie also auch überall sonst veröffentlichen."
     },
     {
      "title": "Wer sie lesen kann",
      "body": "Andere Mitglieder können einen Entwurf nicht sehen. Beim Veröffentlichen wählst du: öffentlich, nur mit Link oder nur du. Mitglieder, die alt genug für die Altersfreigabe sind, können eine öffentliche Geschichte lesen. Ohne Konto sieht man höchstens den Anfang eines Kapitels."
     },
     {
      "title": "Kosten",
      "body": "Veröffentlichen ist kostenlos."
     },
     {
      "title": "Löschen",
      "body": "Wenn du eine Geschichte löschst, endet unsere Erlaubnis, sie zu zeigen. Kopien können bis zu 30 Tage in Sicherungskopien bleiben, oder länger, solange eine Meldung offen ist."
     }
    ]
   },
   "fr": {
    "heading": "Comment ça marche sur {{productName}}",
    "entries": [
     {
      "title": "À qui elle est",
      "body": "À toi. Notre permission de la montrer n’est pas exclusive, alors tu peux aussi la publier partout ailleurs."
     },
     {
      "title": "Qui peut la lire",
      "body": "Les autres membres ne peuvent pas voir un brouillon. Quand tu publies, tu choisis : publique, seulement avec le lien, ou seulement toi. Les membres qui ont l’âge de la classification peuvent lire une histoire publique. Sans compte, on voit au plus le début d’un chapitre."
     },
     {
      "title": "Prix",
      "body": "Publier est gratuit."
     },
     {
      "title": "Suppression",
      "body": "Quand tu supprimes une histoire, notre permission de la montrer prend fin. Des copies peuvent rester jusqu’à 30 jours dans les sauvegardes, ou plus longtemps tant qu’un signalement est en cours."
     }
    ]
   },
   "es": {
    "heading": "Cómo funciona en {{productName}}",
    "entries": [
     {
      "title": "De quién es",
      "body": "Tuya. Nuestro permiso para mostrarla no es exclusivo, así que también puedes publicarla en cualquier otro lugar."
     },
     {
      "title": "Quién puede leerla",
      "body": "Los demás miembros no pueden ver un borrador. Al publicar, eliges: pública, solo con el enlace o solo tú. Los miembros con edad suficiente para la clasificación pueden leer una historia pública. Los visitantes ven como mucho el principio de un capítulo."
     },
     {
      "title": "Precio",
      "body": "Publicar es gratis."
     },
     {
      "title": "Eliminar",
      "body": "Cuando eliminas una historia, termina nuestro permiso para mostrarla. Pueden quedar copias en las copias de seguridad hasta 30 días, o más tiempo mientras haya una denuncia abierta."
     }
    ]
   },
   "it": {
    "heading": "Come funziona su {{productName}}",
    "entries": [
     {
      "title": "Di chi è",
      "body": "Tua. Il nostro permesso di mostrarla non è esclusivo, quindi puoi pubblicarla anche da qualsiasi altra parte."
     },
     {
      "title": "Chi può leggerla",
      "body": "Gli altri membri non possono vedere una bozza. Quando pubblichi, scegli: pubblica, solo con il link o solo tu. I membri con l’età prevista dalla classificazione possono leggere una storia pubblica. Chi visita il sito vede al massimo l’inizio di un capitolo."
     },
     {
      "title": "Costo",
      "body": "Pubblicare è gratis."
     },
     {
      "title": "Eliminazione",
      "body": "Quando elimini una storia, il nostro permesso di mostrarla finisce. Delle copie possono restare nei backup fino a 30 giorni, o più a lungo finché una segnalazione è aperta."
     }
    ]
   },
   "pt": {
    "heading": "Como funciona no {{productName}}",
    "entries": [
     {
      "title": "De quem é",
      "body": "Sua. Nossa permissão para mostrá-la não é exclusiva, então você também pode publicá-la em qualquer outro lugar."
     },
     {
      "title": "Quem pode ler",
      "body": "Os outros membros não podem ver um rascunho. Ao publicar, você escolhe: pública, só para quem tem o link ou só para você. Membros com idade suficiente para a classificação podem ler uma história pública. Visitantes veem no máximo o começo de um capítulo."
     },
     {
      "title": "Preço",
      "body": "Publicar é grátis."
     },
     {
      "title": "Exclusão",
      "body": "Quando você exclui uma história, nossa permissão para mostrá-la acaba. Cópias podem ficar em backups por até 30 dias, ou por mais tempo enquanto uma denúncia estiver aberta."
     }
    ]
   }
  },
  {
   "id": "where-kinds",
   "kind": "icon_cards",
   "heading_hidden": true,
   "en": {
    "heading": "Feedback, poems and plays",
    "icon_lines": "How can I get feedback on my writing? | Your mom will say it’s lovely, because she’s your mom. Here, readers can comment on a chapter, or on the one line they stopped at. In the Feedback swap forum you can offer to read a chapter and ask somebody to read yours. | chat | sky | Feedback swap > /forums/feedback-swap ; Giving and getting feedback > /guides/edit-and-share/giving-and-getting-feedback\nWhere can I share my poems and get feedback? | Here too. A line ends where you end it, and people can comment on just that line. To swap a poem with another poet, go to Poetry swaps. | text_lines | pink | Poetry swaps > /forums/poetry-swaps\nWhere can I post a play? | Here as well. You write what they say, and the page takes care of the layout. | members | yellow | Plays > /c/plays"
   },
   "ro": {
    "heading": "Păreri, poezii și piese de teatru",
    "icon_lines": "Cum aflu ce cred alții despre textul meu? | Mama o să spună că e minunat, pentru că e mama. Aici, cititorii pot comenta la un capitol sau chiar la rândul la care s-au oprit. În forumul „Schimb de păreri” te poți oferi să citești un capitol și poți ruga pe cineva să-l citească pe al tău. | chat | sky | Schimb de păreri > /forums/feedback-swap ; Cum dai și cum primești păreri > /guides/edit-and-share/giving-and-getting-feedback\nUnde îmi pot publica poeziile și primi păreri? | Tot aici. Un vers se termină unde vrei tu, iar oamenii pot comenta exact la versul acela. Ca să faci schimb de poezii cu alt poet, mergi la „Schimburi de poezie”. | text_lines | pink | Schimburi de poezie > /forums/poetry-swaps\nUnde pot publica o piesă de teatru? | Și asta tot aici. Tu scrii ce spun personajele, iar pagina are grijă de așezare. | members | yellow | Piese de teatru > /c/plays"
   },
   "sv": {
    "heading": "Feedback, dikter och pjäser",
    "icon_lines": "Hur får jag feedback på det jag skriver? | Mamma säger att det är jättefint, för hon är din mamma. Här kan läsarna kommentera ett kapitel, eller just den rad där de stannade upp. I forumet ”Byt feedback” kan du erbjuda dig att läsa ett kapitel och be någon läsa ditt. | chat | sky | Byt feedback > /forums/feedback-swap ; Att ge och få feedback > /guides/edit-and-share/giving-and-getting-feedback\nVar kan jag dela mina dikter och få feedback? | Också här. En rad slutar där du slutar den, och man kan kommentera just den raden. Gå till ”Byt dikter med varandra” om du vill byta en dikt med någon annan som skriver. | text_lines | pink | Byt dikter med varandra > /forums/poetry-swaps\nVar kan jag publicera en pjäs? | Den med. Du skriver vad de säger, och sidan sköter layouten. | members | yellow | Pjäser > /c/plays"
   },
   "nb": {
    "heading": "Tilbakemeldinger, dikt og skuespill",
    "icon_lines": "Hvordan får jeg tilbakemelding på det jeg skriver? | Mamma sier at det er nydelig, for hun er mammaen din. Her kan leserne kommentere et kapittel, eller akkurat den linjen de stoppet ved. I forumet «Bytt tilbakemeldinger» kan du tilby deg å lese et kapittel og be noen lese ditt. | chat | sky | Bytt tilbakemeldinger > /forums/feedback-swap ; Å gi og få tilbakemelding > /guides/edit-and-share/giving-and-getting-feedback\nHvor kan jeg dele diktene mine og få tilbakemelding? | Også her. En linje slutter der du slutter den, og folk kan kommentere akkurat den linjen. Gå til «Bytt dikt med hverandre» hvis du vil bytte et dikt med en annen som skriver. | text_lines | pink | Bytt dikt med hverandre > /forums/poetry-swaps\nHvor kan jeg publisere et skuespill? | Her, det også. Du skriver hva de sier, og siden tar seg av oppsettet. | members | yellow | Skuespill > /c/plays"
   },
   "da": {
    "heading": "Feedback, digte og skuespil",
    "icon_lines": "Hvordan får jeg feedback på det, jeg skriver? | Din mor siger, at det er skønt, for hun er din mor. Her kan læserne kommentere et kapitel eller lige den linje, hvor de standsede op. I forummet »Byt feedback« kan du tilbyde at læse et kapitel og bede nogen om at læse dit. | chat | sky | Byt feedback > /forums/feedback-swap ; At give og få feedback > /guides/edit-and-share/giving-and-getting-feedback\nHvor kan jeg dele mine digte og få feedback? | Også her. En linje slutter, hvor du slutter den, og folk kan kommentere lige den linje. Gå til »Byt digte med hinanden«, hvis du vil bytte et digt med en anden, der skriver. | text_lines | pink | Byt digte med hinanden > /forums/poetry-swaps\nHvor kan jeg udgive et skuespil? | Det kan du også her. Du skriver, hvad de siger, og siden sørger for opsætningen. | members | yellow | Skuespil > /c/plays"
   },
   "de": {
    "heading": "Feedback, Gedichte und Theaterstücke",
    "icon_lines": "Wie bekomme ich Feedback zu meinen Texten? | Deine Mama findet es wunderschön, weil sie deine Mama ist. Hier können Lesende ein Kapitel kommentieren oder genau die Zeile, an der sie hängen geblieben sind. Im Forum „Feedback tauschen“ kannst du anbieten, ein Kapitel zu lesen, und jemanden bitten, deins zu lesen. | chat | sky | Feedback tauschen > /forums/feedback-swap ; Feedback geben und bekommen > /guides/edit-and-share/giving-and-getting-feedback\nWo kann ich meine Gedichte teilen und Feedback bekommen? | Auch hier. Eine Zeile endet da, wo du sie enden lässt, und man kann genau diese Zeile kommentieren. Wenn du ein Gedicht mit jemandem tauschen willst, geh zu „Gedichte tauschen“. | text_lines | pink | Gedichte tauschen > /forums/poetry-swaps\nWo kann ich ein Theaterstück veröffentlichen? | Ebenfalls hier. Du schreibst, was sie sagen, und die Seite kümmert sich um das Layout. | members | yellow | Theaterstücke > /c/plays"
   },
   "fr": {
    "heading": "Avis, poèmes et pièces de théâtre",
    "icon_lines": "Comment avoir un avis sur mes textes ? | Ta mère dira que c’est magnifique, parce que c’est ta mère. Ici, on peut commenter un chapitre, ou juste la ligne où on s’est arrêté. Dans le forum « Échanges d’avis », tu peux proposer de lire un chapitre et demander qu’on lise le tien. | chat | sky | Échanges d’avis > /forums/feedback-swap ; Donner et recevoir un avis > /guides/edit-and-share/giving-and-getting-feedback\nOù partager mes poèmes et avoir un avis ? | Ici aussi. Un vers finit là où tu le décides, et on peut commenter juste ce vers. Pour échanger un poème avec quelqu’un, va dans « Échanges de poèmes ». | text_lines | pink | Échanges de poèmes > /forums/poetry-swaps\nOù publier une pièce de théâtre ? | Ici encore. Tu écris ce que disent les personnages, et la page s’occupe de la mise en page. | members | yellow | Pièces de théâtre > /c/plays"
   },
   "es": {
    "heading": "Opiniones, poemas y obras de teatro",
    "icon_lines": "¿Cómo consigo opiniones sobre lo que escribo? | Tu mamá dirá que es precioso, porque es tu mamá. Aquí los lectores pueden comentar un capítulo, o justo la línea en la que se detuvieron. En el foro “Intercambio de opiniones” puedes ofrecerte a leer un capítulo y pedir que alguien lea el tuyo. | chat | sky | Intercambio de opiniones > /forums/feedback-swap ; Dar y recibir opiniones > /guides/edit-and-share/giving-and-getting-feedback\n¿Dónde puedo compartir mis poemas y recibir opiniones? | Aquí también. Un verso termina donde tú decides, y se puede comentar justo ese verso. Para intercambiar un poema con alguien, ve a “Intercambio de poemas”. | text_lines | pink | Intercambio de poemas > /forums/poetry-swaps\n¿Dónde puedo publicar una obra de teatro? | Aquí mismo. Tú escribes lo que dicen y la página se encarga del formato. | members | yellow | Obras de teatro > /c/plays"
   },
   "it": {
    "heading": "Pareri, poesie e testi teatrali",
    "icon_lines": "Come posso ricevere pareri su quello che scrivo? | Tua mamma dirà che è bellissimo, perché è tua mamma. Qui i lettori possono commentare un capitolo, o proprio la riga su cui si sono fermati. Nel forum “Scambio di pareri” puoi offrirti di leggere un capitolo e chiedere a qualcuno di leggere il tuo. | chat | sky | Scambio di pareri > /forums/feedback-swap ; Dare e ricevere pareri > /guides/edit-and-share/giving-and-getting-feedback\nDove posso condividere le mie poesie e ricevere pareri? | Anche qui. Un verso finisce dove decidi tu, e si può commentare proprio quel verso. Per scambiare una poesia con qualcuno, vai in “Scambio di poesie”. | text_lines | pink | Scambio di poesie > /forums/poetry-swaps\nDove posso pubblicare un testo teatrale? | Sempre qui. Tu scrivi quello che dicono, e la pagina pensa all’impaginazione. | members | yellow | Testi teatrali > /c/plays"
   },
   "pt": {
    "heading": "Opiniões, poemas e peças de teatro",
    "icon_lines": "Como recebo opiniões sobre o que escrevo? | Sua mãe vai dizer que está lindo, porque é sua mãe. Aqui, os leitores podem comentar um capítulo, ou exatamente a frase em que pararam. No fórum “Troca de opiniões”, você pode se oferecer para ler um capítulo e pedir que alguém leia o seu. | chat | sky | Troca de opiniões > /forums/feedback-swap ; Dar e receber opiniões > /guides/edit-and-share/giving-and-getting-feedback\nOnde posso compartilhar meus poemas e receber opiniões? | Aqui também. Um verso termina onde você decide, e dá para comentar só aquele verso. Para trocar um poema com alguém, vá em “Troca de poemas”. | text_lines | pink | Troca de poemas > /forums/poetry-swaps\nOnde posso publicar uma peça de teatro? | Aqui mesmo. Você escreve o que eles dizem, e a página cuida do formato. | members | yellow | Peças de teatro > /c/plays"
   }
  },
  {
   "id": "where-questions",
   "kind": "questions",
   "en": {
    "heading": "Questions",
    "items": [
     {
      "question": "Can I still send my story to a magazine?",
      "answer": "Check first. Some magazines and contests count a text posted online as published, so read their rules before you post."
     },
     {
      "question": "Is my writing used to train AI?",
      "answer": "We never use members’ stories to train AI. The editor has no AI that writes for you. Writers say whether AI helped with a story, and readers see the label."
     },
     {
      "question": "Do I have to use my real name?",
      "answer": "No. Pick a pen name, even a silly one."
     }
    ]
   },
   "ro": {
    "heading": "Întrebări",
    "items": [
     {
      "question": "Mai pot trimite povestea la o revistă?",
      "answer": "Verifică întâi. Pentru unele reviste și concursuri, un text pus online e deja publicat, așa că citește-le regulile înainte să publici."
     },
     {
      "question": "Textele mele sunt folosite ca să antreneze AI?",
      "answer": "Nu folosim niciodată poveștile membrilor ca să antrenăm AI. Editorul nu are niciun AI care să scrie în locul tău. Scriitorii spun dacă AI a ajutat la o poveste, iar cititorii văd eticheta."
     },
     {
      "question": "Trebuie să-mi folosesc numele real?",
      "answer": "Nu. Alege un pseudonim, chiar și unul caraghios."
     }
    ]
   },
   "sv": {
    "heading": "Frågor",
    "items": [
     {
      "question": "Kan jag ändå skicka berättelsen till en tidskrift?",
      "answer": "Kolla först. För en del tidskrifter och tävlingar räknas en text på nätet som publicerad, så läs deras regler innan du lägger ut den."
     },
     {
      "question": "Används mina texter för att träna AI?",
      "answer": "Vi använder aldrig medlemmarnas berättelser för att träna AI. Redigeraren har ingen AI som skriver åt dig. Skribenter anger om AI har hjälpt till med en berättelse, och läsarna ser märkningen."
     },
     {
      "question": "Måste jag använda mitt riktiga namn?",
      "answer": "Nej. Välj en pseudonym, gärna en fånig."
     }
    ]
   },
   "nb": {
    "heading": "Spørsmål",
    "items": [
     {
      "question": "Kan jeg fortsatt sende fortellingen til et tidsskrift?",
      "answer": "Sjekk først. Noen tidsskrifter og konkurranser regner en tekst på nett som publisert, så les reglene deres før du legger den ut."
     },
     {
      "question": "Blir tekstene mine brukt til å trene KI?",
      "answer": "Vi bruker aldri medlemmenes fortellinger til å trene KI. Redigeringen har ingen KI som skriver for deg. Skribenter oppgir om KI har hjulpet til med en fortelling, og leserne ser merkingen."
     },
     {
      "question": "Må jeg bruke mitt virkelige navn?",
      "answer": "Nei. Velg et pseudonym, gjerne et tøysete et."
     }
    ]
   },
   "da": {
    "heading": "Spørgsmål",
    "items": [
     {
      "question": "Kan jeg stadig sende min fortælling til et tidsskrift?",
      "answer": "Tjek først. Nogle tidsskrifter og konkurrencer regner en tekst på nettet som udgivet, så læs deres regler, før du lægger den op."
     },
     {
      "question": "Bliver mine tekster brugt til at træne AI?",
      "answer": "Vi bruger aldrig medlemmernes fortællinger til at træne AI. Editoren har ingen AI, der skriver for dig. Skribenter oplyser, om AI har hjulpet med en fortælling, og læserne ser mærkningen."
     },
     {
      "question": "Skal jeg bruge mit rigtige navn?",
      "answer": "Nej. Vælg et pseudonym, gerne et fjollet et."
     }
    ]
   },
   "de": {
    "heading": "Fragen",
    "items": [
     {
      "question": "Kann ich meine Geschichte noch an eine Zeitschrift schicken?",
      "answer": "Prüfe das zuerst. Für manche Zeitschriften und Wettbewerbe gilt ein Text im Netz als veröffentlicht. Lies also ihre Regeln, bevor du ihn einstellst."
     },
     {
      "question": "Wird mit meinen Texten KI trainiert?",
      "answer": "Wir nutzen die Geschichten der Mitglieder nie, um KI zu trainieren. Im Editor gibt es keine KI, die für dich schreibt. Wer schreibt, gibt an, ob KI bei einer Geschichte geholfen hat, und beim Lesen sieht man die Kennzeichnung."
     },
     {
      "question": "Muss ich meinen echten Namen verwenden?",
      "answer": "Nein. Nimm ein Pseudonym, gern auch ein albernes."
     }
    ]
   },
   "fr": {
    "heading": "Questions",
    "items": [
     {
      "question": "Puis-je encore envoyer mon histoire à une revue ?",
      "answer": "Vérifie d’abord. Pour certaines revues et certains concours, un texte mis en ligne est déjà publié, alors lis leur règlement avant."
     },
     {
      "question": "Mes textes servent-ils à entraîner une IA ?",
      "answer": "Nous n’utilisons jamais les histoires des membres pour entraîner une IA. L’éditeur n’a pas d’IA qui écrit à ta place. Les membres qui écrivent indiquent si une IA a aidé pour une histoire, et la mention est visible à la lecture."
     },
     {
      "question": "Dois-je utiliser mon vrai nom ?",
      "answer": "Non. Choisis un pseudonyme, même ridicule."
     }
    ]
   },
   "es": {
    "heading": "Preguntas",
    "items": [
     {
      "question": "¿Puedo enviar después la historia a una revista?",
      "answer": "Revísalo antes. Algunas revistas y concursos consideran publicado un texto que ya está en línea, así que lee sus bases antes de publicar."
     },
     {
      "question": "¿Se usan mis textos para entrenar IA?",
      "answer": "Nunca usamos las historias de los miembros para entrenar IA. El editor no tiene ninguna IA que escriba por ti. Quien escribe indica si la IA ayudó con una historia, y los lectores ven la etiqueta."
     },
     {
      "question": "¿Tengo que usar mi nombre real?",
      "answer": "No. Elige un seudónimo, aunque sea ridículo."
     }
    ]
   },
   "it": {
    "heading": "Domande",
    "items": [
     {
      "question": "Posso ancora mandare la mia storia a una rivista?",
      "answer": "Controlla prima. Per alcune riviste e alcuni concorsi un testo messo online è già pubblicato, quindi leggi le loro regole prima di pubblicare."
     },
     {
      "question": "I miei testi servono ad addestrare l’IA?",
      "answer": "Non usiamo mai le storie dei membri per addestrare l’IA. L’editor non ha un’IA che scrive al posto tuo. Chi scrive indica se l’IA ha aiutato con una storia, e i lettori vedono l’etichetta."
     },
     {
      "question": "Devo usare il mio vero nome?",
      "answer": "No. Scegli uno pseudonimo, anche buffo."
     }
    ]
   },
   "pt": {
    "heading": "Perguntas",
    "items": [
     {
      "question": "Ainda posso mandar minha história para uma revista?",
      "answer": "Confira antes. Para algumas revistas e concursos, um texto postado online já conta como publicado, então leia as regras deles antes de publicar."
     },
     {
      "question": "Meus textos servem para treinar IA?",
      "answer": "Nunca usamos as histórias dos membros para treinar IA. O editor não tem nenhuma IA que escreva por você. Quem escreve informa se a IA ajudou em uma história, e os leitores veem a etiqueta."
     },
     {
      "question": "Preciso usar meu nome verdadeiro?",
      "answer": "Não. Escolha um pseudônimo, até um bem bobo."
     }
    ]
   }
  },
  {
   "id": "where-end",
   "kind": "closing",
   "tint": "sky",
   "closing_picture": "fluff",
   "en": {
    "heading": "Post chapter one tonight",
    "body": "Chapter two can wait until tomorrow."
   },
   "ro": {
    "heading": "Publică primul capitol diseară",
    "body": "Al doilea poate aștepta până mâine."
   },
   "sv": {
    "heading": "Publicera kapitel ett i kväll",
    "body": "Kapitel två kan vänta till i morgon."
   },
   "nb": {
    "heading": "Publiser kapittel én i kveld",
    "body": "Kapittel to kan vente til i morgen."
   },
   "da": {
    "heading": "Læg kapitel et op i aften",
    "body": "Kapitel to kan vente til i morgen."
   },
   "de": {
    "heading": "Stell heute Abend Kapitel eins online",
    "body": "Kapitel zwei kann bis morgen warten."
   },
   "fr": {
    "heading": "Publie le chapitre un ce soir",
    "body": "Le chapitre deux peut attendre demain."
   },
   "es": {
    "heading": "Publica el capítulo uno esta noche",
    "body": "El capítulo dos puede esperar hasta mañana."
   },
   "it": {
    "heading": "Pubblica il capitolo uno stasera",
    "body": "Il capitolo due può aspettare domani."
   },
   "pt": {
    "heading": "Publique o capítulo um hoje à noite",
    "body": "O capítulo dois pode esperar até amanhã."
   }
  }
 ]
}
$json$::jsonb);

/* ---------- 3. The link on Write ---------- */

-- A fourth line at the end of Write's "More to try" box, in every language the box has. The box
-- stays as it is when staff took it away, filled it or already linked to the page.
do $$
declare
  page_address constant text := '/c/where-to-post-your-writing';
  new_lines constant jsonb := $json$
{
 "en": "Where to post your writing online | Four things to check before you post | /c/where-to-post-your-writing",
 "ro": "Unde îți publici textele online | Patru lucruri de verificat înainte să publici | /c/where-to-post-your-writing",
 "sv": "Var kan jag publicera mina texter på nätet? | Fyra saker att kolla innan du publicerar | /c/where-to-post-your-writing",
 "nb": "Hvor kan jeg publisere tekstene mine på nett? | Fire ting å sjekke før du publiserer | /c/where-to-post-your-writing",
 "da": "Hvor kan jeg udgive mine tekster på nettet? | Fire ting at tjekke, før du publicerer | /c/where-to-post-your-writing",
 "de": "Wo kann ich meine Texte online veröffentlichen? | Vier Dinge, die du vorher prüfen solltest | /c/where-to-post-your-writing",
 "fr": "Où publier tes textes en ligne | Quatre choses à vérifier avant de publier | /c/where-to-post-your-writing",
 "es": "Dónde publicar tus textos en línea | Cuatro cosas que revisar antes de publicar | /c/where-to-post-your-writing",
 "it": "Dove pubblicare i tuoi testi online | Quattro cose da controllare prima di pubblicare | /c/where-to-post-your-writing",
 "pt": "Onde publicar seus textos online | Quatro coisas para conferir antes de publicar | /c/where-to-post-your-writing"
}
$json$::jsonb;
  page_content jsonb;
  box jsonb;
  place integer;
  language_code text;
begin
  -- Step 1: the live box and its place among the blocks (from 0).
  select live.content, blocks.block, (blocks.place - 1)::integer into page_content, box, place
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  cross join lateral jsonb_array_elements(live.content -> 'blocks') with ordinality as blocks (block, place)
  where pages.slug = 'write' and blocks.block ->> 'kind' = 'more_links'
  limit 1;
  if box is null
    or cardinality(public.landing_plan_lines(box #>> '{en,links}')) >= 4
    or strpos(box #>> '{en,links}', page_address) > 0 then
    return;
  end if;
  -- Step 2: the new line under the others, and a new version from today.
  for language_code in select jsonb_object_keys(new_lines) loop
    if box #>> array[language_code, 'links'] is not null then
      box := jsonb_set(box, array[language_code, 'links'],
        to_jsonb((box #>> array[language_code, 'links']) || E'\n' || (new_lines ->> language_code)));
    end if;
  end loop;
  perform pg_temp.publish_page('write', jsonb_set(page_content, array['blocks', place::text], box));
end;
$$;

/* ---------- 4. The link on the Help page about who can read a story ---------- */

-- A line at the end of the page's first section, "Choose who can read it", as a new version from
-- today in each language. A page that has the link, or fewer than two sections, stays as it is.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
select live.content_kind, live.entry_key, live.market_code, live.language_code,
  jsonb_set(live.content, '{body}', to_jsonb(
    array_to_string(
      sections.texts[1:1] || (sections.texts[2] || E'\n' || help_links.line || E'\n') || sections.texts[3:],
      E'\n## '))),
  'published', public.romania_today(), clock_timestamp()
from public.cms_live_versions('help_page') as live
join (values
  ('en', $h$[Four things to check before you post](/c/where-to-post-your-writing)$h$),
  ('ro', $h$[Patru lucruri de verificat înainte să publici](/c/where-to-post-your-writing)$h$),
  ('sv', $h$[Fyra saker att kolla innan du publicerar](/c/where-to-post-your-writing)$h$),
  ('nb', $h$[Fire ting å sjekke før du publiserer](/c/where-to-post-your-writing)$h$),
  ('da', $h$[Fire ting at tjekke, før du publicerer](/c/where-to-post-your-writing)$h$),
  ('de', $h$[Vier Dinge, die du vor dem Veröffentlichen prüfen solltest](/c/where-to-post-your-writing)$h$),
  ('fr', $h$[Quatre choses à vérifier avant de publier](/c/where-to-post-your-writing)$h$),
  ('es', $h$[Cuatro cosas que revisar antes de publicar](/c/where-to-post-your-writing)$h$),
  ('it', $h$[Quattro cose da controllare prima di pubblicare](/c/where-to-post-your-writing)$h$),
  ('pt', $h$[Quatro coisas para conferir antes de publicar](/c/where-to-post-your-writing)$h$)
) as help_links (language_code, line) on help_links.language_code = live.language_code
-- The text before the first heading, then one text a section.
cross join lateral (select string_to_array(live.content ->> 'body', E'\n## ') as texts) as sections
where live.entry_key = 'how-to-choose-who-reads'
  and cardinality(sections.texts) >= 3
  and strpos(live.content ->> 'body', '/c/where-to-post-your-writing') = 0;
