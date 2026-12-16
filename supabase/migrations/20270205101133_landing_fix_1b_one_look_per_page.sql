-- LANDING-FIX-1b: one look per landing page. Each of the four landing pages gets its own hero,
-- tint and one signature section, so they no longer look the same (Robert, 14 Dec 2026,
-- 09:15 UTC: "i approve the new landing pages"; doc "Landing pages: proposed changes", tab
-- "Layout: one look per page"; website canvas V110, boards A10dp to A10gp).
--
-- What it changes, and why:
-- 1. landing_block_field_rules(): five new blocks staff can edit like every other block, and an
--    optional "facts" field on the hero:
--      three_ways     Write: one paragraph in a notes app, in the editor and published with a
--                     reader's note (the step from "I have a draft" to "someone read it").
--      story_shelves  Read: the real Trending and Completed shelves (a heading at most).
--      noticeboard    Together: forum threads and spaces pinned side by side, then a few facts.
--      timeline       Classes: the term on one line, week by week.
--      facts_table    Classes: the questions a head teacher asks first, in a table.
--    Every row of …101124_plans_page_and_offer_banner.sql stays word for word.
-- 2. landing_signature_problems(): the publish checks of the new blocks' lists and lines (the
--    same number in both languages, and limits), run by landing_block_extra_problems().
-- 3. New published versions of /c/write, /c/read, /c/together and /c/teachers from today, laid
--    over the live version so any staff edit since LANDING-FIX-1a stays:
--      Write     a three ways block after the try-it editor (the editor itself moves into the
--                hero, which the website draws from the hero's "editor" product picture).
--      Read      the story shelves after the first chapter (which moves into the hero, with a
--                Night switch); the quote of Little Women goes, because the hero now shows a
--                real first chapter.
--      Together  the four cards become the noticeboard; the two facts that were cards ("Comment
--                on the exact line", "A person reads every report") stay, under the board.
--      Classes   three facts beside the title; the term becomes a timeline and the head
--                teacher's facts a table, with the same words.
-- The look of each hero needs no data: it comes from the hero's product picture, already set
-- (editor, reader, forum, class_space). The new versions are seeded (no staff author), checked
-- with the same rules as Publish in the editor, so staff can change any of it afterwards.
-- Who reads it: landing_page() for /c/<slug>, and the staff editor's field list.

/* ---------- 1. The fields of the new blocks ---------- */

/*
 * landing_block_field_rules: the text fields of each landing page block, with their limits. The
 * same table as landingFieldRules in src/schemas/landingPages.ts. LANDING-FIX-1b adds the hero's
 * facts and the five signature blocks; every earlier row stays as
 * …101124_plans_page_and_offer_banner.sql left it.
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
    ('facts_table', 'heading', 80, true);
$$;

comment on function public.landing_block_field_rules() is
  'Internal: the text fields of each landing page block, with their limits (S1-E11-14; LANDING-CTA adds the product picture words, a quote''s note, try_editor and first_chapter; PLANS-1 adds Plan cards and Plan table; LANDING-FIX-1b adds the hero''s facts, three_ways, story_shelves, noticeboard, timeline and facts_table).';
revoke all on function public.landing_block_field_rules() from public;

/* ---------- 2. The publish checks of the new blocks ---------- */

/*
 * landing_lines_problem: a line-by-line field that holds too few or too many lines, or a
 * different number in the two languages (the noticeboard's threads and spaces, the facts).
 * Inputs: the block, its path ("blocks.3"), the field and the fewest and most lines it may hold.
 * Returns: "<path>.<field>:lines_wrong_number", or null when the field is fine.
 * Where it fits: landing_signature_problems(). Lines are read as landing_plan_lines() reads them,
 * the same way lib/signatureLines.ts does in the browser.
 */
create or replace function public.landing_lines_problem(
  block jsonb, block_path text, field_name text, fewest integer, most integer)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when cardinality(public.landing_plan_lines(block #>> array['ro', field_name])) not between fewest and most
      or cardinality(public.landing_plan_lines(block #>> array['ro', field_name]))
         <> cardinality(public.landing_plan_lines(block #>> array['en', field_name]))
    then block_path || '.' || field_name || ':lines_wrong_number'
  end;
$$;

comment on function public.landing_lines_problem(jsonb, text, text, integer, integer) is
  'Internal: a landing block''s line-by-line field with too few or too many lines, or a different number per language (LANDING-FIX-1b).';
revoke all on function public.landing_lines_problem(jsonb, text, text, integer, integer) from public;

/*
 * landing_signature_problems: the problems of LANDING-FIX-1b's blocks beyond their text fields.
 * Inputs: the block and its path. Returns: the problems, empty when there are none.
 * The rules (src/schemas/landingPages.ts says the same, landingEntryCounts and landingLineCounts):
 *   timeline     2 to 6 entries, facts_table 2 to 8, the same number in both languages, each
 *                with a title of up to 80 characters and words of up to 300.
 *   noticeboard  1 to 6 threads and 1 to 6 spaces, up to 4 facts, the same number per language.
 *   hero         up to 4 facts, the same number per language.
 * Where it fits: landing_block_extra_problems(), so Publish in the editor and the seeding below
 * both refuse a version that breaks them.
 */
create or replace function public.landing_signature_problems(block jsonb, block_path text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := '{}';
  block_kind text := block ->> 'kind';
  entry_counts int4range;
  language_code text;
  item jsonb;
  item_number integer;
begin
  -- Step 1: the lists of entries of the Classes page's two blocks.
  if block_kind in ('timeline', 'facts_table') then
    entry_counts := case when block_kind = 'timeline' then int4range(2, 6, '[]') else int4range(2, 8, '[]') end;
    if not (jsonb_array_length(public.landing_json_list(block #> '{ro,entries}')) <@ entry_counts)
       or jsonb_array_length(public.landing_json_list(block #> '{ro,entries}'))
          <> jsonb_array_length(public.landing_json_list(block #> '{en,entries}')) then
      problems := problems || (block_path || '.entries:wrong_number');
    end if;
    foreach language_code in array array['ro', 'en'] loop
      item_number := 0;
      for item in select value from jsonb_array_elements(public.landing_json_list(block #> array[language_code, 'entries'])) loop
        if not public.landing_entry_text_ok(item -> 'title', 80)
           or not public.landing_entry_text_ok(item -> 'body', 300) then
          problems := problems || (block_path || '.' || language_code || '.entries.' || item_number || ':empty');
        end if;
        item_number := item_number + 1;
      end loop;
    end loop;
  -- Step 2: the noticeboard's pinned threads and spaces, and its facts.
  elsif block_kind = 'noticeboard' then
    problems := problems
      || public.landing_lines_problem(block, block_path, 'forums', 1, 6)
      || public.landing_lines_problem(block, block_path, 'spaces', 1, 6)
      || public.landing_lines_problem(block, block_path, 'facts', 0, 4);
  -- Step 3: a hero's facts beside the title.
  elsif block_kind = 'hero' then
    problems := problems || public.landing_lines_problem(block, block_path, 'facts', 0, 4);
  end if;
  -- A fine field gives null, which array_remove takes out.
  return array_remove(problems, null);
end;
$$;

comment on function public.landing_signature_problems(jsonb, text) is
  'Internal: the problems of LANDING-FIX-1b''s blocks beyond their text fields: the timeline''s and facts table''s entries, the noticeboard''s lines and a hero''s facts.';
revoke all on function public.landing_signature_problems(jsonb, text) from public;

/*
 * landing_block_extra_problems: a block's problems beyond its text fields. The same steps as
 * …101124_plans_page_and_offer_banner.sql, word for word, plus landing_signature_problems().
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
                     || public.landing_signature_problems(block, block_path);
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
  'Internal: a landing page block''s problems beyond its text fields, a hero''s button link, product picture and the plan and signature blocks'' lines included (S1-E11-14, BOOKS-A10, LANDING-CTA, PLANS-1, LANDING-FIX-1b).';
revoke all on function public.landing_block_extra_problems(jsonb, text) from public;

/* ---------- 3. Each page's own look: new versions of the four pages ---------- */

/*
 * pg_temp.lay_out_page: publishes, from today, a new version of one landing page made from its
 * live version with a few changes, so staff edits since LANDING-FIX-1a stay. A temporary
 * function, gone when the migration's session ends.
 * Inputs: the page's address after /c/ and the changes, in order, each one of:
 *   {"after": "<block id>", "block": {…}}    adds the block after that one (before the last
 *                                            block when staff removed it)
 *   {"replace": "<block id>", "block": {…}}  puts the block in that one's place (before the last
 *                                            block when staff removed it)
 *   {"drop": "<block id>"}                   removes the block, if it is still there
 *   {"merge": "<block id>", "fields": {…}}   lays the fields over the block ("kind", or the words
 *                                            of "en" and "ro"), if it is still there
 * It does nothing when the page doesn't exist or has no live version. A block the page already
 * holds word for word is not added again, and no version is added when one with exactly this
 * content already starts today, so running it twice adds nothing.
 * Errors: raises check_violation when the new content would not pass Publish in the editor.
 */
create function pg_temp.lay_out_page(page_slug text, changes jsonb)
returns void
language plpgsql
as $$
declare
  found_page_id uuid;
  page_content jsonb;
  blocks jsonb;
  change jsonb;
  target_id text;
  place integer;
  content_problems text[];
begin
  -- Step 1: the page and its live version; nothing to do without them.
  select pages.id, live.content into found_page_id, page_content
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug = page_slug and live.id is not null;
  if found_page_id is null then
    return;
  end if;
  blocks := page_content -> 'blocks';
  -- Step 2: each change in order, finding its block by id (positions start at 0).
  for change in select value from jsonb_array_elements(changes) loop
    -- A block the page already holds, word for word, is not added again (a second run).
    if change ? 'block' and blocks @> jsonb_build_array(change -> 'block') then
      continue;
    end if;
    target_id := coalesce(change ->> 'after', change ->> 'replace', change ->> 'drop', change ->> 'merge');
    select (each_block.place - 1)::integer into place
    from jsonb_array_elements(blocks) with ordinality as each_block (value, place)
    where each_block.value ->> 'id' = target_id;
    if change ? 'after' or change ? 'replace' then
      -- A block staff removed: the new one goes before the page's last block (its call to action).
      if place is null then
        blocks := jsonb_insert(blocks, array[(jsonb_array_length(blocks) - 1)::text], change -> 'block');
      elsif change ? 'after' then
        blocks := jsonb_insert(blocks, array[place::text], change -> 'block', true);
      else
        blocks := jsonb_set(blocks, array[place::text], change -> 'block');
      end if;
    elsif place is not null and change ? 'drop' then
      blocks := blocks - place;
    elsif place is not null and change ? 'merge' then
      blocks := jsonb_set(blocks, array[place::text],
        (blocks -> place) || ((change -> 'fields') - 'en' - 'ro')
        || jsonb_build_object(
             'en', coalesce(blocks -> place -> 'en', '{}'::jsonb) || coalesce(change #> '{fields,en}', '{}'::jsonb),
             'ro', coalesce(blocks -> place -> 'ro', '{}'::jsonb) || coalesce(change #> '{fields,ro}', '{}'::jsonb)));
    end if;
  end loop;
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

/* Write (/c/write, board A10dp): the try-it editor fills the hero; one paragraph three ways. */
select pg_temp.lay_out_page('write', $json$[
 {
  "after": "write-try",
  "block": {
   "id": "write-ways",
   "kind": "three_ways",
   "en": {
    "heading": "From notes app to chapter 1",
    "body": "One paragraph, three steps.",
    "notes_label": "1 · In the notes app",
    "notes_meta": "Notes · 23:14",
    "editor_label": "2 · In the editor",
    "editor_title": "Chapter 1 · The forty-first voice",
    "published_label": "3 · Published, with a note",
    "published_title": "The Salt Mine Choir · Chapter 1",
    "passage": "Ana counted the voices again. Forty. Then, from the deepest gallery, one more.",
    "highlight": "Then, from the deepest gallery, one more.",
    "note_by": "@bookfox",
    "note": "Read it twice on the bus."
   },
   "ro": {
    "heading": "De la notițe la capitolul 1",
    "body": "Un paragraf, trei pași.",
    "notes_label": "1 · În aplicația de notițe",
    "notes_meta": "Notițe · 23:14",
    "editor_label": "2 · În editor",
    "editor_title": "Capitolul 1 · Al patruzeci și unulea glas",
    "published_label": "3 · Publicat, cu o notă",
    "published_title": "Corul din salină · Capitolul 1",
    "passage": "Ana a numărat din nou glasurile. Patruzeci. Apoi, din galeria cea mai adâncă, încă unul.",
    "highlight": "Apoi, din galeria cea mai adâncă, încă unul.",
    "note_by": "@bookfox",
    "note": "Am citit-o de două ori în autobuz."
   }
  }
 }
]$json$::jsonb);

/* Read (/c/read, board A10ep): the first chapter fills the hero; real shelves under it. */
select pg_temp.lay_out_page('read', $json$[
 {"drop": "read-quote"},
 {
  "after": "read-first",
  "block": {"id": "read-shelves", "kind": "story_shelves", "en": {}, "ro": {}}
 }
]$json$::jsonb);

/* Together (/c/together, board A10fp): the cards become a noticeboard. */
select pg_temp.lay_out_page('together', $json$[
 {
  "replace": "together-cards",
  "block": {
   "id": "together-board",
   "kind": "noticeboard",
   "en": {
    "heading": "Where the talking happens",
    "forums_heading": "Forums for genres, tips and book talk.",
    "forums": "Who is the forty-first voice? | Mystery · chapter 3 spoilers\nWriting a villain who thinks he is right | Writing tips\nSwap: two chapters for two chapters | Swaps\nWhat are you reading on the commute? | Book talk",
    "spaces_heading": "Spaces for one book, series or group.",
    "spaces": "The Salt Mine Choir readers | One book · anyone can read, members post\nPoetry Tuesday | One group · invite only\nThe Map Keeper series | One series · anyone can read\nYear 8 writing club | A class space · private",
    "facts": "Comment on the exact line. | The writer sees what worked.\nA person reads every report. | Report anything, no account needed."
   },
   "ro": {
    "heading": "Unde se discută",
    "forums_heading": "Forumuri pentru genuri, sfaturi și discuții despre cărți.",
    "forums": "Cine e al patruzeci și unulea glas? | Mister · spoilere din capitolul 3\nUn răufăcător convins că are dreptate | Sfaturi de scris\nSchimb: două capitole pentru două capitole | Schimburi\nCe citești în drum spre școală sau serviciu? | Discuții despre cărți",
    "spaces_heading": "Spații pentru o carte, o serie sau un grup.",
    "spaces": "Cititorii Corului din salină | O carte · oricine citește, membrii scriu\nPoezie de marți | Un grup · intri cu o invitație\nSeria Păstrătorul hărților | O serie · oricine citește\nClubul de scris al clasei a VIII-a | Un spațiu de clasă · privat",
    "facts": "Comentezi exact rândul. | Scriitorul vede ce a mers.\nUn om citește fiecare raportare. | Raportezi orice, fără cont."
   }
  }
 }
]$json$::jsonb);

/* Classes (/c/teachers, board A10gp): facts beside the title, the term on one line, a table. */
select pg_temp.lay_out_page('teachers', $json$[
 {
  "merge": "teachers-hero",
  "fields": {
   "en": {
    "facts": "Priced per school. | Ask for a quote.\nPupils’ data stays in the EU. | Ireland, under a data agreement.\nNo real names stored. | Pupils’ data is never sold."
   },
   "ro": {
    "facts": "Preț pentru fiecare școală. | Cere o ofertă.\nDatele elevilor rămân în UE. | Irlanda, cu un acord de prelucrare a datelor.\nNu păstrăm nume reale. | Datele elevilor nu se vând niciodată."
   }
  }
 },
 {"merge": "teachers-term", "fields": {"kind": "timeline"}},
 {
  "replace": "teachers-facts",
  "block": {
   "id": "teachers-facts",
   "kind": "facts_table",
   "en": {
    "heading": "What a head teacher asks first",
    "entries": [
     {"title": "Price", "body": "Priced per school. Ask for a quote."},
     {"title": "Pupils’ data", "body": "We store no real names. An account holds a username, an email and a date of birth. Kept in the EU (Ireland), under a data agreement."},
     {"title": "Ads", "body": "None. Every pupil gets Premium free."},
     {"title": "Age and consent", "body": "A date of birth; a parent agrees where the law asks."},
     {"title": "Countries", "body": "Schools in Sweden, Denmark, Norway, Romania and Moldova."}
    ]
   },
   "ro": {
    "heading": "Ce întreabă întâi un director",
    "entries": [
     {"title": "Preț", "body": "Stabilit pentru fiecare școală. Cere o ofertă."},
     {"title": "Datele elevilor", "body": "Nu păstrăm nume reale. Un cont are un nume de utilizator, un email și data nașterii. Datele stau în UE (Irlanda), cu un acord de prelucrare a datelor."},
     {"title": "Reclame", "body": "Niciuna. Fiecare elev primește Premium gratuit."},
     {"title": "Vârstă și acord", "body": "Data nașterii; un părinte își dă acordul unde cere legea."},
     {"title": "Țări", "body": "Școli din Suedia, Danemarca, Norvegia, România și Moldova."}
    ]
   }
  }
 }
]$json$::jsonb);

drop function pg_temp.lay_out_page(text, jsonb);
