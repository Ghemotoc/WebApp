-- S1-E11-97: the Story Atlas page (/c/story-atlas), new.
--
-- What it does:
-- 1. Two new landing page blocks: try_atlas (the planner's five parts with a sample story, one open
--    at a time) and plan_share (which characters a reader sees at the chapter they reached). Three
--    new pictures for a card: link, search and series. A questions block may have a line of its own
--    under the contact address.
-- 2. The page itself, live from today in English and Romanian (Anna's drawing of 23 Dec 2026). The
--    sample story is the Write page's, invented. No line says that the Story Atlas fills itself in,
--    finds mistakes or opens a character beside the chapter, because it does none of these.
-- 3. The Write and Plays pages link to it instead of to the Help page.
-- Who reads it: landing_page() for /c/story-atlas and the staff editor.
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
    ('questions', 'note', 200, false);
$$;

comment on function public.landing_tool_field_rules() is
  'Internal: the text fields of the product pages'' own landing page blocks, with their limits (S1-E11-92).';
revoke all on function public.landing_tool_field_rules() from public;

/*
 * landing_plan_sample_problems: the lines of the Story Atlas page's own blocks (S1-E11-97), read by
 * lib/planSample.ts. Inputs: the block and its path ("blocks.3"). Returns: the problems, empty when
 * the block is fine or of another kind.
 *   - try_atlas: 5 areas (the page has five parts to open), 1 to 8 characters "Name | who they are",
 *     1 to 8 parts of the open character's page "part | words" with a part the page can name, 1 to
 *     10 world entries, 1 to 6 rules, 1 to 12 chapters "Act | number | title | who tells it | words |
 *     published or draft" and 1 to 8 notes "kind | about | words" with "| done" for a ticked one;
 *   - plan_share: 2 to 8 characters "Name | who they are | chapter".
 * Where it fits: landing_tool_problems(). Errors: none.
 */
create or replace function public.landing_plan_sample_problems(block jsonb, block_path text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := '{}';
  language_code text;
begin
  -- Step 1: the five parts of the plan.
  if block ->> 'kind' = 'try_atlas' then
    foreach language_code in array array['ro', 'en'] loop
      if cardinality(public.landing_plan_lines(block #>> array[language_code, 'areas'])) <> 5 then
        problems := problems || (block_path || '.' || language_code || '.areas:count');
      end if;
    end loop;
    problems := problems
      || public.landing_about_lines_problems(block, block_path, 'cast_lines', 1, 8,
        '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*$')
      || public.landing_about_lines_problems(block, block_path, 'sheet_lines', 1, 8,
        '^ *(appearance|voice|personality|wants|needs|fear_or_wound|secrets|backstory) *\|[^|]*[^| ][^|]*$')
      || public.landing_about_lines_problems(block, block_path, 'world_names', 1, 10,
        '^[^|]*[^| ][^|]*$')
      || public.landing_about_lines_problems(block, block_path, 'world_rules', 1, 6,
        '^[^|]*[^| ][^|]*$')
      || public.landing_about_lines_problems(block, block_path, 'act_chapters', 1, 12,
        '^[^|]*[^| ][^|]*\| *[1-9][0-9]{0,2} *\|[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\| *[0-9]{1,6} *\| *(published|draft) *$')
      || public.landing_about_lines_problems(block, block_path, 'idea_lines', 1, 8,
        '^ *(question|idea|todo|decision) *\|[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*(\| *done *)?$');
  end if;
  -- Step 2: the characters a reader sees, each from a chapter.
  if block ->> 'kind' = 'plan_share' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'shared_cast', 2, 8,
      '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\| *[1-9][0-9]{0,2} *$');
  end if;
  return problems;
end;
$$;

comment on function public.landing_plan_sample_problems(jsonb, text) is
  'Internal: the line formats of the Story Atlas page''s blocks, try_atlas and plan_share (S1-E11-97).';
revoke all on function public.landing_plan_sample_problems(jsonb, text) from public;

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
 *   - any block with a tint: one of the five tints (landingTints in src/schemas/landingPages.ts);
 *   - closing: a second link's words need an address, and the address is one of our own pages, a
 *     query allowed ("/discover/all/classics?category=plays"), or an https address; its picture is
 *     one of the four (landingClosingPictures). atlas_map's link follows the same rule.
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
      '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\| *(list|checks|pick|direction|cover|message|devices|byline|link|search|series) *\|[^|]*[^| ][^|]*(\| *(lilac|sky|yellow|pink|green) *)?$');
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
  -- Step 2: the band's tint, when one is set.
  if block ? 'tint' and coalesce(block ->> 'tint', '') not in ('lilac', 'sky', 'yellow', 'pink', 'green') then
    problems := problems || (block_path || '.tint:unknown');
  end if;
  -- Step 2b (S1-E11-93): the closing band's picture, when one is set.
  if block ? 'closing_picture'
    and coalesce(block ->> 'closing_picture', '') not in ('unravel', 'paper', 'yarn', 'fluff') then
    problems := problems || (block_path || '.closing_picture:unknown');
  end if;
  -- Step 3: the closing band's second link and the Atlas map's link.
  if block ->> 'kind' in ('closing', 'atlas_map') then
    has_second_label := btrim(coalesce(block #>> '{ro,second_label}', '')) <> ''
      or btrim(coalesce(block #>> '{en,second_label}', '')) <> ''
      or block ->> 'kind' = 'atlas_map';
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

select pg_temp.publish_page('story-atlas', $json${"theme": "plum",
  "search": {"hidden": false, "en": {"title": "Story planner for writers: Story Atlas", "description": "Plan a story in one place: characters, relationships, places, storyline and ideas. The plan stays private until you turn an area on for readers."}, "ro": {"title": "Planificator de povești: Atlasul poveștii", "description": "Planifică o poveste într-un singur loc: personaje, relații, locuri, fir narativ și idei. Planul rămâne privat până activezi o zonă pentru cititori."}},
  "blocks": [
  {"id": "story-atlas-hero", "kind": "hero", "link": "/plan", "showcase": "tool", "tint": "lilac",
   "en": {"title": "A story planner for characters, places and plot", "intro": "Story Atlas keeps the plan beside the chapters: who everyone is, how they are related and what happens when.", "button_label": "Join free", "member_button_label": "Open the Story Atlas"},
   "ro": {"title": "Un planificator de povești pentru personaje, locuri și intrigă", "intro": "În Atlasul poveștii ai planul chiar lângă capitole: cine e fiecare personaj, ce legături au între ele și ce se întâmplă când.", "button_label": "Înscrie-te gratuit", "member_button_label": "Deschide Atlasul poveștii"}},
  {"id": "story-atlas-plan", "kind": "try_atlas",
   "en": {"heading": "Story Atlas: The Salt Mine Choir", "areas": "Characters | 10\nRelationships | 11\nStory world | 11\nStoryline | 16\nIdeas | 6", "cast_lines": "Mara Rus | Counts everything, sings alto\nTeo Stan | Best friend, never whispers\nMrs. Dobre | Leads the choir, keeps the register\nIlie Pavel | The fifteenth voice\nElena Rus | Mara’s mother, a nurse", "sheet_role": "Protagonist · tells 10 chapters", "sheet_lines": "appearance | Short, with a green scarf she never takes off underground.\nvoice | Counts under her breath. Taps the elevator rail twice.\nwants | To prove the fifteenth child is real.\nsecrets | She took a page from the register in chapter 9.", "people": "Ana Pavel | grandmother\nIon Pavel | ex-miner\nIlie Pavel | the fifteenth voice\nMihai Rus | bus driver\nElena Rus | nurse\nMara Rus | protagonist | protagonist\nTeo Stan | best friend\nBianca Ene | throat sweets\nMrs. Dobre | choir leader\nCorina Lup | first soprano", "ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Mrs. Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Mrs. Dobre\nMrs. Dobre | custom | Ilie Pavel | knows about", "world_names": "The salt mine\nChoir hall\nThe elevator\nThe Thursday choir\nThe 1974 flood\nThe fifteenth voice: rules", "entry_text": "The air stays at twelve degrees all year. Sound carries a long way: a note sung at the far wall comes back almost three seconds later. This is how Mara first hears the fifteenth voice.", "rules_label": "Rules to keep", "world_rules": "The elevator takes eight children, so it makes two trips.\nPhones have no signal below the ticket office.", "act_chapters": "Act 1 · Fifteen | 1 | Fifteen | Mara Rus | 2400 | published\nAct 1 · Fifteen | 2 | The boy in the gray sweater | Mara Rus | 1980 | published\nAct 1 · Fifteen | 3 | Mara asks around | Mara Rus | 2500 | published\nAct 2 · The search | 6 | The tourists’ photos | Mara Rus | 2200 | published\nAct 2 · The search | 8 | The elevator stops halfway | Mrs. Dobre | 2520 | published\nAct 3 · The fifteenth name | 14 | The register | Mara Rus | 1840 | published\nAct 3 · The fifteenth name | 16 | Spring | Mara Rus | 240 | draft", "idea_lines": "question | Mara Rus | Is Mara’s count ever wrong?\nidea | the salt mine | The echo is shorter when Ilie is in the hall.\ntodo | the elevator | Check the elevator timetable for 1974.\ndecision | Mrs. Dobre | Mrs. Dobre knew. Reveal it in chapter 15. | done"},
   "ro": {"heading": "Atlasul poveștii: Corul din salină", "areas": "Personaje | 10\nRelații | 11\nLumea poveștii | 11\nFirul poveștii | 16\nIdei | 6", "cast_lines": "Mara Rus | Numără tot, cântă alto\nTeo Stan | Cel mai bun prieten, nu șoptește niciodată\nDoamna Dobre | Conduce corul, ține catalogul\nIlie Pavel | Al cincisprezecelea glas\nElena Rus | Mama Marei, asistentă medicală", "sheet_role": "Protagonistă · povestește 10 capitole", "sheet_lines": "appearance | Scundă, cu un fular verde pe care nu-l scoate niciodată în subteran.\nvoice | Numără în șoaptă. Bate de două ori în bara liftului.\nwants | Să dovedească că al cincisprezecelea copil există.\nsecrets | A luat o pagină din catalog în capitolul 9.", "people": "Ana Pavel | bunica\nIon Pavel | fost miner\nIlie Pavel | al 15-lea glas\nMihai Rus | șofer de autobuz\nElena Rus | asistentă\nMara Rus | protagonistă | protagonist\nTeo Stan | cel mai bun prieten\nBianca Ene | bomboane de gât\nDoamna Dobre | conduce corul\nCorina Lup | prima soprană", "ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Doamna Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Doamna Dobre\nDoamna Dobre | custom | Ilie Pavel | știe de", "world_names": "Salina\nSala corului\nLiftul\nCorul de joi\nInundația din 1974\nAl cincisprezecelea glas: reguli", "entry_text": "În salină sunt douăsprezece grade tot anul. Sunetul ajunge departe: o notă cântată la peretele din fund se întoarce după aproape trei secunde. Așa aude Mara prima dată al cincisprezecelea glas.", "rules_label": "Reguli de respectat", "world_rules": "Liftul ia opt copii, așa că face două drumuri.\nTelefoanele nu au semnal sub casa de bilete.", "act_chapters": "Actul 1 · Cincisprezece | 1 | Cincisprezece | Mara Rus | 2400 | published\nActul 1 · Cincisprezece | 2 | Băiatul cu pulover gri | Mara Rus | 1980 | published\nActul 1 · Cincisprezece | 3 | Mara pune întrebări | Mara Rus | 2500 | published\nActul 2 · Căutarea | 6 | Pozele turiștilor | Mara Rus | 2200 | published\nActul 2 · Căutarea | 8 | Liftul se oprește la jumătate | doamna Dobre | 2520 | published\nActul 3 · Al cincisprezecelea nume | 14 | Catalogul | Mara Rus | 1840 | published\nActul 3 · Al cincisprezecelea nume | 16 | Primăvara | Mara Rus | 240 | draft", "idea_lines": "question | Mara Rus | Greșește Mara vreodată la numărat?\nidea | salină | Ecoul e mai scurt când Ilie e în sală.\ntodo | lift | Verifică orarul liftului din 1974.\ndecision | doamna Dobre | Doamna Dobre știa. Dezvăluie asta în capitolul 15. | done"}},
  {"id": "story-atlas-share", "kind": "plan_share", "tint": "sky",
   "en": {"heading": "Share the plan without spoilers", "body": "The plan stays private until an area is turned on for readers. Then each character shows from the chapter you pick.", "reached_label": "A reader who has reached:", "title": "Shared by the writer", "story_name": "The Salt Mine Choir", "shared_cast": "Mara Rus | Counts everything, sings alto | 1\nTeo Stan | Best friend, never whispers | 1\nElena Rus | Mara’s mother, a nurse | 3\nMrs. Dobre | Leads the choir, keeps the register | 9"},
   "ro": {"heading": "Arată planul fără să dezvălui finalul", "body": "Planul rămâne privat până când arăți o parte cititorilor. Apoi fiecare personaj apare din capitolul ales de tine.", "reached_label": "Un cititor ajuns la:", "title": "Arătate de autor", "story_name": "Corul din salină", "shared_cast": "Mara Rus | Numără tot, cântă alto | 1\nTeo Stan | Cel mai bun prieten, nu șoptește niciodată | 1\nElena Rus | Mama Marei, asistentă medicală | 3\nDoamna Dobre | Conduce corul, ține catalogul | 9"}},
  {"id": "story-atlas-cards", "kind": "picture_cards",
   "en": {"heading": "Characters, places and plot, connected", "cards": "Link a name to its page | Write a name in double brackets and it becomes a link. | link | Is [[Mara Rus]] ever wrong? ; Typed as [[Mara Rus]] | pink\nSearch the whole plan | Characters, places, chapters, scenes and notes. | search | elevator ; The elevator ; Story world ; The elevator stops halfway ; Chapter 8 | green\nOne Atlas for a whole series | The books share characters and places. | series | Book 1 ; Book 2 ; Book 3 | yellow\nTake it along as a PDF | Choose the parts to download. | checks | Characters ; Story world ; Storyline ; Ideas | sky"},
   "ro": {"heading": "Personaje, locuri și intrigă, legate între ele", "cards": "Leagă un nume de pagina lui | Scrii un nume între paranteze duble și devine link. | link | Greșește [[Mara Rus]] vreodată? ; Se scrie [[Mara Rus]] | pink\nCaută în tot planul | Personaje, locuri, capitole, scene și notițe. | search | lift ; Liftul ; Lumea poveștii ; Liftul se oprește la jumătate ; Capitolul 8 | green\nUn singur Atlas pentru toată seria | Cărțile au în comun personajele și locurile. | series | Cartea 1 ; Cartea 2 ; Cartea 3 | yellow\nIa-l cu tine ca PDF | Alegi ce părți descarci. | checks | Personaje ; Lumea poveștii ; Firul poveștii ; Idei | sky"}},
  {"id": "story-atlas-steps", "kind": "steps",
   "en": {"heading": "Start in 3 steps", "entries": [{"title": "Join free", "body": "With Google, Microsoft, Discord or an email address. The minimum age differs by country."}, {"title": "Name the story", "body": "The Atlas opens with it."}, {"title": "Add the first character", "body": "A name is enough. The rest can wait."}]},
   "ro": {"heading": "Începe în 3 pași", "entries": [{"title": "Înscrie-te gratuit", "body": "Cu Google, Microsoft, Discord sau o adresă de email. Vârsta minimă diferă de la o țară la alta."}, {"title": "Dă-i un nume poveștii", "body": "Atlasul se deschide odată cu ea."}, {"title": "Adaugă primul personaj", "body": "E de ajuns un nume. Restul poate aștepta."}]}},
  {"id": "story-atlas-questions", "kind": "questions",
   "en": {"heading": "Before you start planning", "items": [{"question": "How do I keep track of my characters?", "answer": "Give each one a page in Story Atlas with looks, voice, wishes and secrets. The relationship map and the family tree show how they are connected."}, {"question": "Can readers see the plan?", "answer": "Only the areas turned on for readers, and only up to the chapter they have reached. A single character or place can stay private."}, {"question": "Is Story Atlas free?", "answer": "Yes. Until plans start, every member uses all of it free."}], "note": "[How the Story Atlas works](/help/how-to-story-atlas)"},
   "ro": {"heading": "Înainte să începi planul", "items": [{"question": "Cum țin evidența personajelor?", "answer": "Dă-i fiecăruia o pagină în Atlasul poveștii, cu înfățișare, voce, dorințe și secrete. Harta relațiilor și arborele genealogic arată cum sunt legați între ei."}, {"question": "Văd cititorii planul?", "answer": "Doar părțile pe care le arăți cititorilor și doar până la capitolul la care au ajuns. Un singur personaj sau loc poate rămâne privat."}, {"question": "Atlasul poveștii e gratuit?", "answer": "Da. Până pornesc planurile, fiecare membru îl folosește gratuit, în întregime."}], "note": "[Cum funcționează Atlasul poveștii](/ro/help/how-to-story-atlas)"}},
  {"id": "story-atlas-more", "kind": "more_links",
   "en": {"heading": "More to try", "links": "Write | Try the editor | /c/write\nWriting guides | How to build a character | /guides"},
   "ro": {"heading": "Mai încearcă", "links": "Scrie | Încearcă editorul | /c/write\nGhiduri de scris | Cum construiești un personaj | /guides"}},
  {"id": "story-atlas-end", "kind": "closing", "link": "/s/romeo-and-juliet-fa7byr/atlas/map", "tint": "yellow", "closing_picture": "unravel", "offer_line": true,
   "en": {"heading": "Start with one name", "body": "", "second_label": "See a finished Atlas"},
   "ro": {"heading": "Începe cu un nume", "body": "", "second_label": "Vezi un Atlas terminat"}}]}$json$::jsonb);

/* ---------- 3. The links on the other pages ---------- */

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

select pg_temp.relink_page('write', '/help/how-to-story-atlas', '/c/story-atlas');
select pg_temp.relink_page('plays', '/help/how-to-story-atlas', '/c/story-atlas');

drop function pg_temp.relink_page(text, text, text);
drop function pg_temp.publish_page(text, jsonb);
