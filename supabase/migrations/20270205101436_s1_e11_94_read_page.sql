-- S1-E11-94: the Read page (/c/read), rebuilt from the drawing of 23 Dec 2026.
--
-- What it does:
-- 1. Four new landing page blocks: try_reader (a passage with the reader's own paper, typeface, text
--    size and a bookmark), classics_languages (the first words of classics in their own languages),
--    trending_row and completed_row (the two rows of real stories apart from each other). Two new
--    pictures for a card: tags and clock.
-- 2. The page's new content in English and Romanian, live from today. Its "More to try" box stays.
--    The passages are the words of the editions on the site, so the link opens the same text.
-- Who reads it: landing_page() for /c/read and the staff editor.
-- Personal data: none. RLS and grants: unchanged.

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
    ('trending_row', 'heading', 80, true), ('completed_row', 'heading', 80, true);
$$;

comment on function public.landing_tool_field_rules() is
  'Internal: the text fields of the product pages'' own landing page blocks, with their limits (S1-E11-92).';
revoke all on function public.landing_tool_field_rules() from public;

/*
 * landing_reading_sample_problems: the lines of the Read page's own blocks (S1-E11-94), read by
 * lib/readingSample.ts. Inputs: the block and its path ("blocks.3"). Returns: the problems, empty
 * when the block is fine or of another kind.
 *   - try_reader: 3 to 8 lines of the passage, the same number in both languages, and the address
 *     of the chapter they come from in each language ("/s/a-christmas-carol-classic/k015c002");
 *   - classics_languages: 2 to 6 classics "language code | its own name | first words | book, author"
 *     with "| open" for the one shown first.
 * Where it fits: landing_tool_problems(). Errors: none.
 */
create or replace function public.landing_reading_sample_problems(block jsonb, block_path text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := '{}';
  language_code text;
begin
  -- Step 1: the passage, and the chapter it comes from.
  if block ->> 'kind' = 'try_reader' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'passage_lines', 3, 8,
      '^[^|]*[^| ][^|]*$');
    foreach language_code in array array['ro', 'en'] loop
      if coalesce(block #>> array[language_code, 'chapter_path'], '') !~ '^ */s/[a-z0-9-]+/[a-z0-9]+ *$' then
        problems := problems || (block_path || '.' || language_code || '.chapter_path:bad_line');
      end if;
    end loop;
  end if;
  -- Step 2: the classics.
  if block ->> 'kind' = 'classics_languages' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'classic_lines', 2, 6,
      '^ *[a-z]{2,3} *\|[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*(\| *open *)?$');
  end if;
  return problems;
end;
$$;

comment on function public.landing_reading_sample_problems(jsonb, text) is
  'Internal: the line formats of the Read page''s blocks, try_reader and classics_languages (S1-E11-94).';
revoke all on function public.landing_reading_sample_problems(jsonb, text) from public;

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
      '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\| *(list|checks|pick|direction|cover|message|devices|byline|link|search|series|tags|clock) *\|[^|]*[^| ][^|]*(\| *(lilac|sky|yellow|pink|green) *)?$');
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

select pg_temp.publish_page('read', $json${"theme": "plum",
  "search": {"hidden": false, "en": {"title": "Read stories and free classics online", "description": "Read stories and free classic books online, one chapter at a time. A free account opens where you stopped. Classics need no account."}, "ro": {"title": "Citește povești și clasici gratuiți online", "description": "Citește povești și cărți clasice gratuite online, capitol cu capitol. Un cont gratuit deschide unde ai rămas. Clasicii nu cer cont."}},
  "blocks": [
  {"id": "read-hero", "kind": "hero", "link": "/discover", "button_direct": true, "showcase": "tool", "tint": "sky",
   "en": {"title": "Read stories online, free. For the ride in and the ride home.", "intro": "Stop at any line. Pick up there tomorrow.", "button_label": "Start reading"},
   "ro": {"title": "Citește povești online, gratuit. Pentru drumul dus și drumul întors.", "intro": "Te oprești la orice rând, iar mâine continui de acolo.", "button_label": "Începe să citești"}},
  {"id": "read-try", "kind": "try_reader",
   "en": {"heading": "Marley’s Ghost", "passage_lines": "Marley was dead, to begin with.\nThere is no doubt whatever about that.\nThe register of his burial was signed by the clergyman, the clerk, the undertaker, and the chief mourner.\nScrooge signed it. And Scrooge’s name was good upon ’Change for anything he chose to put his hand to.\nOld Marley was as dead as a doornail.", "note": "Press a line to move the bookmark.", "link_label": "Read chapter 1", "chapter_path": "/s/a-christmas-carol-classic/k015c002"},
   "ro": {"heading": "Luceafărul", "passage_lines": "A fost odată ca-n povești,\nA fost ca niciodată,\nDin rude mari împărătești,\nO prea frumoasă fată.\nȘi era una la părinți", "note": "Apasă pe un rând ca să muți semnul de carte.", "link_label": "Citește Luceafărul", "chapter_path": "/s/luceafarul-classic/k006c001"}},
  {"id": "read-trending", "kind": "trending_row",
   "en": {"heading": "Trending stories this week"},
   "ro": {"heading": "Povești populare săptămâna asta"}},
  {"id": "read-classics", "kind": "classics_languages", "link": "/classics", "tint": "yellow",
   "en": {"heading": "Free classic books, in the language they were written in", "body": "{{classicsCount}} classics, with the source named on every one. No account needed.", "link_label": "Explore classics", "classic_lines": "en | English | Marley was dead, to begin with. There is no doubt whatever about that. | A Christmas Carol, Charles Dickens\nro | Română | A fost odată ca-n povești, a fost ca niciodată, din rude mari împărătești, o prea frumoasă fată. | Luceafărul, Mihai Eminescu\nfr | Français | Pendant la guerre fédérale des États-Unis, un nouveau club très-influent s’établit dans la ville de Baltimore, en plein Maryland. | De la Terre à la Lune, Jules Verne | open\nit | Italiano | C’era una volta…. — Un re! — diranno subito i miei piccoli lettori. — No, ragazzi, avete sbagliato. C’era una volta un pezzo di legno. | Le avventure di Pinocchio, Carlo Collodi"},
   "ro": {"heading": "Cărți clasice gratuite, în limba în care au fost scrise", "body": "{{classicsCount}} clasici, fiecare cu sursa indicată. Nu îți trebuie cont.", "link_label": "Descoperă clasicii", "classic_lines": "en | English | Marley was dead, to begin with. There is no doubt whatever about that. | A Christmas Carol, Charles Dickens\nro | Română | A fost odată ca-n povești, a fost ca niciodată, din rude mari împărătești, o prea frumoasă fată. | Luceafărul, Mihai Eminescu\nfr | Français | Pendant la guerre fédérale des États-Unis, un nouveau club très-influent s’établit dans la ville de Baltimore, en plein Maryland. | De la Terre à la Lune, Jules Verne | open\nit | Italiano | C’era una volta…. — Un re! — diranno subito i miei piccoli lettori. — No, ragazzi, avete sbagliato. C’era una volta un pezzo di legno. | Le avventure di Pinocchio, Carlo Collodi"}},
  {"id": "read-cards", "kind": "picture_cards",
   "en": {"heading": "Made for a short ride", "cards": "The next chapter finds you | Follow a story and get a notification for each new chapter. | message | Chapter 2 is out ; The Salt Mine Choir | pink\nPick a mood | Search by mood, genre, language or length. | tags | Feel-good ; Sad ; Scary ; Dark ; Hopeful ; Cozy ; Funny ; Romantic ; Tense | green\nKeep books on a shelf | Name it, fill it, share it or keep it private. | series | A Christmas Carol ; Goblin Market ; Dubliners | yellow\nNight by the clock | Chapters open on black paper between two times you choose. | clock | 22:00 ; until 07:00 | sky"},
   "ro": {"heading": "Bun pentru drumuri scurte", "cards": "Capitolul următor vine la tine | Urmărești o poveste și primești o notificare la fiecare capitol nou. | message | A apărut capitolul 2 ; Corul din salină | pink\nAlege o stare | Cauți după stare, gen, limbă sau lungime. | tags | Bună dispoziție ; Trist ; Înfricoșător ; Întunecat ; Plin de speranță ; Liniștitor ; Amuzant ; Romantic ; Tensionat | green\nPune cărțile pe un raft | Îi dai un nume, îl umpli, apoi îl arăți sau îl ții privat. | series | A Christmas Carol ; Goblin Market ; Dubliners | yellow\nModul de noapte pornește singur | Între orele alese de tine, capitolele se deschid pe hârtie neagră. | clock | 22:00 ; până la 07:00 | sky"}},
  {"id": "read-completed", "kind": "completed_row",
   "en": {"heading": "Completed stories"},
   "ro": {"heading": "Povești terminate"}},
  {"id": "read-questions", "kind": "questions",
   "en": {"heading": "Before you start", "items": [{"question": "Can I read stories without an account?", "answer": "Yes. Classics open in full without an account. Other stories show the start of each chapter, and a free account opens the rest."}, {"question": "Are the classic books free?", "answer": "Yes. Every classic and every story on {{productName}} is free to read."}, {"question": "Can I read on a phone?", "answer": "Yes, in the phone’s browser. The account remembers the line on every device."}, {"question": "Are there ads?", "answer": "No, {{productName}} shows no ads now. If ads come back, they will never be personalized and never appear in a story."}, {"question": "How does {{productName}} protect younger readers?", "answer": "A story rated above a member’s age stays hidden from that account. Any reader can report a chapter, and a person reads every report."}]},
   "ro": {"heading": "Înainte să începi", "items": [{"question": "Pot citi povești fără cont?", "answer": "Da. Clasicii se citesc întregi, fără cont. La celelalte povești se vede începutul fiecărui capitol, iar un cont gratuit deschide restul."}, {"question": "Cărțile clasice sunt gratuite?", "answer": "Da. Orice clasic și orice poveste de pe {{productName}} se citesc gratuit."}, {"question": "Pot citi pe telefon?", "answer": "Da, în browserul telefonului. Cu un cont, continui de la același rând pe orice dispozitiv."}, {"question": "Sunt reclame?", "answer": "Nu, {{productName}} nu are reclame acum. Dacă revin, nu vor fi niciodată personalizate și nu vor apărea niciodată într-o poveste."}, {"question": "Cum îi protejează {{productName}} pe cititorii mai tineri?", "answer": "Dacă o poveste are o clasificare peste vârsta unui membru, rămâne ascunsă pentru contul lui. Orice cititor poate raporta un capitol, iar un om citește fiecare raportare."}]}},
  {"id": "read-end", "kind": "closing", "link": "/sign-up", "tint": "pink", "closing_picture": "yarn",
   "en": {"heading": "Find something for tomorrow’s ride", "body": "Classics need no account. Join to follow stories.", "second_label": "Join free"},
   "ro": {"heading": "Găsește ceva pentru drumul de mâine", "body": "Pentru clasici nu îți trebuie cont. Înscrie-te ca să urmărești povești.", "second_label": "Înscrie-te gratuit"}}]}$json$::jsonb);

drop function pg_temp.publish_page(text, jsonb);
