-- S1-E11-98: the Book clubs and writing groups page (/c/book-clubs), new, from the drawing of
-- 23 Dec 2026.
--
-- What it does:
-- 1. A new landing page block, try_space: a visitor names a space, picks its banner color and how
--    people join, and sees it with threads and rules.
-- 2. The page in English and Romanian, live from today. It shows no member count and no price, and
--    the people in it are made-up pen names.
-- 3. Links to it: a line in the "More to try" box of Read and Together, and Together's "See how
--    spaces work", which opened the list of spaces until now.
-- Who reads it: landing_page() for /c/book-clubs and the staff editor. The menu and the footer are
-- in src/app/navigation.ts.
-- Personal data: none; what a visitor types stays in their browser. RLS and grants: unchanged.

/* ---------- 1. The new block and its publish checks ---------- */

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
    ('try_space', 'space_rules', 400, true);
$$;

comment on function public.landing_tool_field_rules() is
  'Internal: the text fields of the product pages'' own landing page blocks, with their limits (S1-E11-92).';
revoke all on function public.landing_tool_field_rules() from public;

/*
 * landing_space_problems: the lines of the Book clubs page's space (S1-E11-98), read by
 * lib/spaceLines.ts. Inputs: the block and its path ("blocks.3"). Returns: the problems, empty when
 * the block is fine or of another kind.
 *   - 1 to 5 threads, "title | pen name | what stands beside it" (the last part may be empty);
 *   - 1 to 6 rules, one a line.
 * Both have the same number of lines in both languages.
 * Where it fits: landing_tool_problems(). Errors: none.
 */
create or replace function public.landing_space_problems(block jsonb, block_path text)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select case when block ->> 'kind' = 'try_space' then
    public.landing_about_lines_problems(block, block_path, 'thread_lines', 1, 5,
      '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\|[^|]*$')
    || public.landing_about_lines_problems(block, block_path, 'space_rules', 1, 6,
      '^[^|]*[^| ][^|]*$')
  else '{}'::text[] end;
$$;

comment on function public.landing_space_problems(jsonb, text) is
  'Internal: the line formats of the Book clubs page''s block, try_space (S1-E11-98).';
revoke all on function public.landing_space_problems(jsonb, text) from public;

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
  -- Step 1i (S1-E11-98): the threads and the rules of a space.
  problems := problems || public.landing_space_problems(block, block_path);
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

select pg_temp.publish_page('book-clubs', $json${"theme": "plum",
  "search": {"hidden": false, "en": {"title": "Start an online book club or writing group", "description": "Start a space for a book, a series or a writing group. Choose who can join and post, write the rules and talk next to the stories. Free."}, "ro": {"title": "Club de carte și grup de scris online", "description": "Deschide un spațiu pentru o carte, o serie sau un grup de scris. Alegi cine intră și cine scrie, pui regulile și discutați lângă povești."}},
  "blocks": [
  {"id": "book-clubs-hero", "kind": "hero", "link": "/spaces/new", "showcase": "tool", "tint": "sky",
   "en": {"title": "Start a book club or writing group online", "intro": "Name it, pick a color and write the rules. It opens at once.", "button_label": "Create a space"},
   "ro": {"title": "Deschide un club de carte sau un grup de scris online", "intro": "Îi dai un nume, alegi o culoare și scrii regulile. Se deschide imediat.", "button_label": "Creează un spațiu"}},
  {"id": "book-clubs-space", "kind": "try_space",
   "en": {"heading": "Slow Readers Club", "owner_name": "inkwolf", "body": "One book a month, at the speed of the slowest reader.", "thread_lines": "Read first: how this club works | inkwolf | pinned\nChapters 1 to 5: who do we trust? | bookfox | last reply yesterday\nI am still on chapter 2 | teo_ink | last reply today", "space_rules": "Say which chapter you are on.\nNo endings in the title.\nNot finished the book? Come anyway."},
   "ro": {"heading": "Clubul cititorilor lenți", "owner_name": "inkwolf", "body": "O carte pe lună, în ritmul celui mai lent cititor.", "thread_lines": "Citește mai întâi: cum funcționează clubul | inkwolf | fixat\nCapitolele 1-5: pe cine credem? | bookfox | ultimul răspuns ieri\nEu sunt tot la capitolul 2 | teo_ink | ultimul răspuns azi", "space_rules": "Spune la ce capitol ești.\nNu dezvălui finalul în titlu.\nN-ai terminat cartea? Vino oricum."}},
  {"id": "book-clubs-cards", "kind": "picture_cards",
   "en": {"heading": "Book clubs and writing groups that fit in a space", "cards": "A book club | One book, one thread a chapter, and a spoiler rule. | list | Chapters 1 to 5 ; Chapters 6 to 10 | yellow\nA writing group | Post a chapter, read a chapter, say one useful thing. | message | Who reads mine this week? ; I read yours on Sunday. | pink\nReaders of one story | A writer opens a space for the people who follow the story. | cover | The Salt Mine Choir | green\nHelp with moderating | Choose moderators, and choose what each one can do. | checks | Answer join requests ; Remove a post | sky"},
   "ro": {"heading": "Un spațiu pentru clubul de carte sau grupul de scris", "cards": "Un club de carte | O carte, câte o discuție pentru fiecare capitol și o regulă despre spoilere. | list | Capitolele 1-5 ; Capitolele 6-10 | yellow\nUn grup de scris | Postezi un capitol, citești altul și spui un lucru util. | message | Cine mă citește săptămâna asta? ; Eu te citesc duminică. | pink\nCititorii unei povești | Un autor deschide un spațiu pentru cei care urmăresc povestea. | cover | Corul din salină | green\nAjutor la moderare | Alegi moderatori și ce poate face fiecare. | checks | Răspunde la cereri ; Șterge o postare | sky"}},
  {"id": "book-clubs-steps", "kind": "steps",
   "en": {"heading": "Start in 3 steps", "entries": [{"title": "Join free", "body": "With Google, Microsoft, Discord or an email address. The minimum age differs by country."}, {"title": "Create a space", "body": "A name, a color and three rules will do."}, {"title": "Send the link", "body": "To the two people who always say yes."}]},
   "ro": {"heading": "Începe în 3 pași", "entries": [{"title": "Înscrie-te gratuit", "body": "Cu Google, Microsoft, Discord sau o adresă de email. Vârsta minimă diferă de la o țară la alta."}, {"title": "Creează un spațiu", "body": "Un nume, o culoare și trei reguli sunt de ajuns."}, {"title": "Trimite linkul", "body": "Acelor doi oameni care spun mereu da."}]}},
  {"id": "book-clubs-questions", "kind": "questions",
   "en": {"heading": "Before you open the door", "items": [{"question": "Who can read a space?", "answer": "Anyone can read a space for members of 16 and over. Members under 16 have separate spaces, and the owner chooses who reads them."}, {"question": "Who can join and post?", "answer": "The owner decides: people join at once or by request, and the owner chooses who can post."}, {"question": "Is it free?", "answer": "Yes. Every member can create a space."}, {"question": "Can I hand the space to someone else?", "answer": "Yes, to one of its moderators."}]},
   "ro": {"heading": "Înainte să deschizi ușa", "items": [{"question": "Cine poate citi un spațiu?", "answer": "Oricine poate citi un spațiu pentru membri de la 16 ani. Membrii sub 16 ani au spații separate, iar proprietarul alege cine le citește."}, {"question": "Cine poate intra și posta?", "answer": "Proprietarul decide dacă se intră imediat sau la cerere și cine poate posta."}, {"question": "E gratuit?", "answer": "Da. Orice membru poate crea un spațiu."}, {"question": "Pot da spațiul altcuiva?", "answer": "Da, unuia dintre moderatori."}]}},
  {"id": "book-clubs-more", "kind": "more_links",
   "en": {"heading": "More to try", "links": "Read | Find the next book | /c/read\nTogether | See how comments work | /c/together"},
   "ro": {"heading": "Mai încearcă", "links": "Citește | Găsește cartea următoare | /c/read\nÎmpreună | Vezi cum funcționează comentariile | /c/together"}},
  {"id": "book-clubs-end", "kind": "closing", "link": "/forums", "tint": "yellow", "closing_picture": "yarn",
   "en": {"heading": "Two people make a group", "body": "Create a space and send one link.", "second_label": "See the forums"},
   "ro": {"heading": "Doi oameni sunt deja un grup", "body": "Creezi un spațiu și trimiți un link.", "second_label": "Vezi forumurile"}}]}$json$::jsonb);

/* ---------- 3. The links on the other pages ---------- */

/*
 * pg_temp.add_more_link: adds one link to the end of a live page's "More to try" box, or leaves the
 * page as it is when the box is gone, full (three links) or already has that address.
 * A temporary function, gone at the end of this file. Inputs: the page and the line
 * "Title | words | address" in each language. Errors: those of publish_page.
 */
create function pg_temp.add_more_link(page_slug text, english_line text, romanian_line text)
returns void
language plpgsql
as $$
declare
  page_content jsonb;
  box jsonb;
  place integer;
begin
  -- Step 1: the live box and its place among the blocks (from 0).
  select live.content, blocks.block, (blocks.place - 1)::integer into page_content, box, place
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  cross join lateral jsonb_array_elements(live.content -> 'blocks') with ordinality as blocks (block, place)
  where pages.slug = page_slug and blocks.block ->> 'kind' = 'more_links'
  limit 1;
  if box is null
    or cardinality(public.landing_plan_lines(box #>> '{en,links}')) >= 3
    or strpos(box #>> '{en,links}', btrim(split_part(english_line, '|', 3))) > 0 then
    return;
  end if;
  -- Step 2: the new line under the others, in both languages, as a new version from today.
  box := jsonb_set(box, '{en,links}', to_jsonb((box #>> '{en,links}') || E'\n' || english_line));
  box := jsonb_set(box, '{ro,links}', to_jsonb((box #>> '{ro,links}') || E'\n' || romanian_line));
  perform pg_temp.publish_page(page_slug,
    jsonb_set(page_content, array['blocks', place::text], box));
end;
$$;

/*
 * pg_temp.put_link_first: moves the link with this address to the top of a live page's "More to
 * try" box, as a new version from today; a page without that link stays as it is.
 * A temporary function, gone at the end of this file. Inputs: the page and the address.
 * Errors: those of publish_page.
 */
create function pg_temp.put_link_first(page_slug text, address text)
returns void
language plpgsql
as $$
declare
  page_content jsonb;
  language_code text;
  place integer;
begin
  -- Step 1: the live box that has the link, and its place among the blocks (from 0).
  select live.content, (blocks.place - 1)::integer into page_content, place
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  cross join lateral jsonb_array_elements(live.content -> 'blocks') with ordinality as blocks (block, place)
  where pages.slug = page_slug and blocks.block ->> 'kind' = 'more_links'
    and strpos(blocks.block #>> '{en,links}', address) > 0
  limit 1;
  if page_content is null then
    return;
  end if;
  -- Step 2: its line first, the others after it in their old order, in both languages.
  foreach language_code in array array['en', 'ro'] loop
    page_content := jsonb_set(page_content, array['blocks', place::text, language_code, 'links'],
      (select to_jsonb(string_agg(lines.words, E'\n'
         order by strpos(lines.words, address) = 0, lines.position))
       from regexp_split_to_table(
         page_content #>> array['blocks', place::text, language_code, 'links'], E'\n')
         with ordinality as lines (words, position)));
  end loop;
  perform pg_temp.publish_page(page_slug, page_content);
end;
$$;

/*
 * pg_temp.relink_page: points every link of a live page from one of our addresses to another, as a
 * new version from today, or leaves the page as it is when it has no such link.
 * A temporary function, gone at the end of this file. Inputs: the page and the two addresses.
 * Errors: those of publish_page.
 */
create function pg_temp.relink_page(page_slug text, old_address text, new_address text)
returns void
language plpgsql
as $$
declare
  page_content jsonb;
begin
  -- Step 1: the live version, only when it links to the old address.
  select live.content into page_content
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug = page_slug and strpos(live.content::text, old_address) > 0;
  if page_content is null then
    return;
  end if;
  -- Step 2: the same page with the new address.
  perform pg_temp.publish_page(page_slug,
    replace(page_content::text, old_address, new_address)::jsonb);
end;
$$;


select pg_temp.add_more_link('read', 'Book clubs | Read a book with a group | /c/book-clubs',
  'Cluburi de carte | Citește o carte împreună cu un grup | /c/book-clubs');
select pg_temp.add_more_link('together', 'Book clubs | Start a group | /c/book-clubs',
  'Cluburi de carte | Deschide un grup | /c/book-clubs');
select pg_temp.put_link_first('together', '/c/book-clubs');
select pg_temp.relink_page('together', '| /spaces"', '| /c/book-clubs"');

drop function pg_temp.relink_page(text, text, text);
drop function pg_temp.put_link_first(text, text);
drop function pg_temp.add_more_link(text, text, text);
drop function pg_temp.publish_page(text, jsonb);
