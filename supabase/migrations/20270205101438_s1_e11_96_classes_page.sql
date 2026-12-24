-- S1-E11-96: the Classes page (/c/teachers), rebuilt from the drawing of 23 Dec 2026.
--
-- What it does:
-- 1. Three new landing page blocks: class_room (a class with one assignment), class_points (chapters
--    a visitor gives points to) and try_certificate (the live certificate, to change). The closing
--    band can have a main button of its own.
-- 2. The page's new content in English and Romanian, live from today, at the same address. Its
--    "More to try" box stays. The names are made-up pen names, and no line says schools join free.
-- Who reads it: landing_page() for /c/teachers and the staff editor.
-- Personal data: none; what a visitor types stays in their browser. RLS and grants: unchanged.

/* ---------- 1. The new blocks and their publish checks ---------- */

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
    ('closing', 'button_label', 40, false);
$$;

comment on function public.landing_tool_field_rules() is
  'Internal: the text fields of the product pages'' own landing page blocks, with their limits (S1-E11-92).';
revoke all on function public.landing_tool_field_rules() from public;

/*
 * landing_class_problems: the lines of the Classes page's own blocks (S1-E11-96), read by
 * lib/classLines.ts. Inputs: the block and its path ("blocks.3"). Returns: the problems, empty when
 * the block is fine or of another kind.
 *   - class_room: 2 to 6 students, "pen name | what they did";
 *   - class_points: 2 to 5 chapters, "title | pen name | 0 to 3"; all together at most the week's
 *     10 points, the rule of live class points (S1-E8-13).
 * Both have the same number of lines in both languages.
 * Where it fits: landing_tool_problems(). Errors: none.
 */
create or replace function public.landing_class_problems(block jsonb, block_path text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := '{}';
  language_code text;
  points_given integer;
begin
  -- Step 1: the students.
  if block ->> 'kind' = 'class_room' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'student_lines',
      2, 6, '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*$');
  end if;
  -- Step 2: the chapters and the points they start with.
  if block ->> 'kind' = 'class_points' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'point_lines',
      2, 5, '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\| *[0-3] *$');
    foreach language_code in array array['ro', 'en'] loop
      select coalesce(sum(matches.digits[1]::integer), 0) into points_given
      from regexp_matches(coalesce(block #>> array[language_code, 'point_lines'], ''),
        '\| *([0-3]) *$', 'gn') as matches (digits);
      if points_given > 10 then
        problems := problems || (block_path || '.' || language_code || '.point_lines:bad_line');
      end if;
    end loop;
  end if;
  return problems;
end;
$$;

comment on function public.landing_class_problems(jsonb, text) is
  'Internal: the line formats of the Classes page''s blocks, class_room and class_points (S1-E11-96).';
revoke all on function public.landing_class_problems(jsonb, text) from public;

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
  -- Step 1b (S1-E11-100): the links to other pages, one to three of our own, "/" once at the start.
  if block ->> 'kind' = 'more_links' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'links', 1, 3,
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

select pg_temp.publish_page('teachers', $json${"theme": "plum",
  "search": {"hidden": false, "en": {"title": "Creative writing for classes, in a private space", "description": "A private writing space for each class. Teachers set assignments with due dates, run competitions without rankings and give certificates. No ads in class spaces."}, "ro": {"title": "Scriere creativă la clasă, într-un spațiu privat", "description": "Un spațiu privat de scris pentru fiecare clasă. Profesorii dau teme cu termen, organizează concursuri fără clasamente și oferă diplome. Fără reclame la clasă."}},
  "blocks": [
  {"id": "teachers-hero", "kind": "hero", "link": "/contact", "button_direct": true, "showcase": "tool", "tint": "green",
   "en": {"title": "Creative writing for schools, in a private space", "intro": "Students write, read and comment on each other’s lines. Only the class gets in.", "button_label": "Start a class space"},
   "ro": {"title": "Scriere creativă pentru școli, într-un spațiu privat", "intro": "Elevii scriu, citesc și comentează rândurile colegilor. În spațiu intră doar clasa.", "button_label": "Deschide un spațiu de clasă"}},
  {"id": "teachers-room", "kind": "class_room",
   "en": {"heading": "Creative writing", "room_meta": "Private · 24 students", "task_title": "A ghost story in 500 words", "task_due": "Due Friday, 23:59", "task_reminder": "Reminder on Thursday", "student_lines": "Wren Moss | Handed in on Tuesday\nInk & Ivy | Draft, 640 words\nTeo Vale | Handed in on Monday"},
   "ro": {"heading": "Scriere creativă", "room_meta": "Privat · 24 de elevi", "task_title": "O poveste cu fantome în 500 de cuvinte", "task_due": "Termen: vineri, 23:59", "task_reminder": "Reamintire: joi", "student_lines": "Wren Moss | Predat marți\nInk & Ivy | Ciornă, 640 de cuvinte\nTeo Vale | Predat luni"}},
  {"id": "teachers-term", "kind": "timeline",
   "en": {"heading": "Writing assignments for the first four weeks", "entries": [{"title": "Set up the class", "body": "Open a class space and hand out the code. Students join with it."}, {"title": "Set a first assignment", "body": "A task, a due date and a reminder the day before."}, {"title": "Swap notes", "body": "Students comment on a classmate’s line and give class points. No rankings."}, {"title": "Print certificates", "body": "For everyone who finished, or for a class competition."}]},
   "ro": {"heading": "Teme de scris pentru primele patru săptămâni", "entries": [{"title": "Pregătește clasa", "body": "Deschizi un spațiu de clasă și dai codul. Elevii intră cu el."}, {"title": "Dă prima temă", "body": "O temă, un termen și o reamintire cu o zi înainte."}, {"title": "Schimb de păreri", "body": "Elevii comentează un rând al unui coleg și dau puncte. Fără clasamente."}, {"title": "Tipărește diplomele", "body": "Pentru toți cei care au terminat sau pentru un concurs al clasei."}]}},
  {"id": "teachers-points", "kind": "class_points", "tint": "yellow",
   "en": {"heading": "Class points for writing that stands out", "body": "Each student has 10 points a week and gives 1 to 3 to a classmate’s chapter. The writer sees the points and the note, never who sent them. The teacher turns points on.", "point_lines": "The house at number 0 | Wren Moss | 2\nA polite ghost | Teo Vale | 1\nMidnight homework | Ink & Ivy | 0"},
   "ro": {"heading": "Puncte pentru textele care ies în evidență", "body": "Fiecare elev are 10 puncte pe săptămână și dă între 1 și 3 puncte capitolului unui coleg. Autorul vede punctele și notița, dar niciodată cine le-a trimis. Profesorul hotărăște dacă pornește punctele.", "point_lines": "Casa de la numărul 0 | Wren Moss | 2\nO fantomă politicoasă | Teo Vale | 1\nTema de la miezul nopții | Ink & Ivy | 0"}},
  {"id": "teachers-certificate", "kind": "try_certificate", "tint": "lilac",
   "en": {"heading": "Certificates for students, in the school’s own look", "body": "Pick a color, a pattern and the seal: our cat or the school crest. A certificate shows the pen name. A teacher can type real names for the printed copies, and {{productName}} never saves them.", "person_name": "Wren Moss", "programme_name": "the Ghost Story Contest", "class_name": "Creative writing", "teacher_name": "Ms. Ionescu"},
   "ro": {"heading": "Diplome pentru elevi, cu aspectul ales de școală", "body": "Alegi culoarea, modelul și sigiliul: pisica noastră sau stema școlii. Diploma arată pseudonimul. Profesorul poate scrie numele reale pentru exemplarele tipărite, iar {{productName}} nu le salvează niciodată.", "person_name": "Wren Moss", "programme_name": "Concursul de povești cu fantome", "class_name": "Scriere creativă", "teacher_name": "Prof. Ionescu"}},
  {"id": "teachers-facts", "kind": "facts_table",
   "en": {"heading": "What a principal asks first", "entries": [{"title": "Price", "body": "Per school. Write to us for a quote."}, {"title": "Students’ data", "body": "No real names. We keep a username, an email address and a date of birth, stored in the EU, in Ireland."}, {"title": "Ads", "body": "None in class spaces."}, {"title": "Age and consent", "body": "Every student gives a date of birth. A parent agrees where the law asks for it."}, {"title": "Countries", "body": "Open to schools worldwide."}]},
   "ro": {"heading": "Ce întreabă mai întâi un director", "entries": [{"title": "Preț", "body": "Se plătește pe școală. Scrie-ne pentru o ofertă."}, {"title": "Datele elevilor", "body": "Fără nume reale. Păstrăm numele de utilizator, adresa de email și data nașterii, în UE, în Irlanda."}, {"title": "Reclame", "body": "Niciuna în spațiile de clasă."}, {"title": "Vârstă și acord", "body": "Fiecare elev își scrie data nașterii. Acolo unde legea o cere, își dă acordul și un părinte."}, {"title": "Țări", "body": "Pentru școli din toată lumea."}]}},
  {"id": "teachers-questions", "kind": "questions",
   "en": {"heading": "Before the first class", "items": [{"question": "Who can see what students write?", "answer": "The teacher and the students of that class. Our moderation team can open it to handle a report. Search engines can’t."}, {"question": "How do students join a class?", "answer": "With the class code or link from the teacher. The teacher can make a new code at any time, and the old one stops working."}, {"question": "Is it free for schools?", "answer": "No. Every school, state or private, pays for a class space license. The license keeps ads out of class. Students’ data is never sold."}]},
   "ro": {"heading": "Înainte de prima oră", "items": [{"question": "Cine vede ce scriu elevii?", "answer": "Profesorul și elevii clasei. Echipa noastră de moderare poate deschide spațiul ca să rezolve o raportare. Motoarele de căutare nu au acces."}, {"question": "Cum intră elevii în clasă?", "answer": "Cu codul sau linkul clasei, de la profesor. Profesorul poate face oricând un cod nou, iar cel vechi nu mai merge."}, {"question": "E gratuit pentru școli?", "answer": "Nu. Fiecare școală, de stat sau privată, plătește o licență pentru spațiul de clasă. Datorită licenței, în clasă nu apar reclame. Datele elevilor nu se vând niciodată."}]}},
  {"id": "teachers-end", "kind": "closing", "link": "/contact", "tint": "green", "closing_picture": "paper",
   "en": {"heading": "Start a class space", "body": "Tell us the school and the number of classes.", "button_label": "Write to us"},
   "ro": {"heading": "Deschide un spațiu de clasă", "body": "Spune-ne școala și numărul de clase.", "button_label": "Scrie-ne"}}]}$json$::jsonb);

drop function pg_temp.publish_page(text, jsonb);
