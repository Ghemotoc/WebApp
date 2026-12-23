-- S1-E11-93: the Write page (/c/write) redrawn, with the editor on top.
--
-- What it does:
-- 1. A new landing page block, atlas_map: the Story Atlas's own relationship map with a sample
--    story. Picture cards get four more pictures and a tint of their own, and the closing band a
--    picture staff can pick.
-- 2. The Write page itself, a new version from today in English and Romanian (Anna's drawing of
--    23 Dec 2026): the working editor in the hero, a paragraph on its way from notes to a chapter,
--    the Story Atlas, four cards, three steps and the questions. Its "More to try" box stays.
--    The Story Atlas's link opens its Help page until its own page is live (S1-E11-97).
-- Who reads it: landing_page() for /c/write and the staff editor.
-- Personal data: none; the story and its people are invented. RLS and grants: unchanged.

/* ---------- 1. The new block, the new pictures and their publish checks ---------- */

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
    ('atlas_map', 'people', 1200, true), ('atlas_map', 'ties', 1600, true);
$$;

comment on function public.landing_tool_field_rules() is
  'Internal: the text fields of the product pages'' own landing page blocks, with their limits (S1-E11-92).';
revoke all on function public.landing_tool_field_rules() from public;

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
      '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\| *(list|pick|direction|cover|message|devices|byline) *\|[^|]*[^| ][^|]*(\| *(lilac|sky|yellow|pink|green) *)?$');
  end if;
  -- Step 1b (S1-E11-100): the links to other pages, one to three of our own, "/" once at the start.
  if block ->> 'kind' = 'more_links' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'links', 1, 3,
      '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\| */[a-z0-9_-][a-z0-9/_-]*(\?[a-z0-9_=&-]+)? *$');
  end if;
  -- Step 1c (S1-E11-93): the Story Atlas's sample story.
  if block ->> 'kind' = 'atlas_map' then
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

select pg_temp.publish_page('write', $json${"theme": "plum",
  "search": {"hidden": false, "en": {"title": "Write and publish stories online, free", "description": "Write stories, poems and essays online, free, one chapter at a time. Every word saves as you type. Keep characters and places straight with the Story Atlas."}, "ro": {"title": "Scrie și publică povești online, gratuit", "description": "Scrie povești, poezii și eseuri online, gratuit, capitol cu capitol. Fiecare cuvânt se salvează. Ții evidența personajelor și a locurilor în Atlasul poveștii."}},
  "blocks": [
  {"id": "write-hero", "kind": "hero", "link": "/write/new", "showcase": "tool", "tint": "yellow",
   "en": {"title": "Write stories online, one chapter at a time", "intro": "Find the people who want to read them. Readers follow the story and note the lines that work.", "note": "Go on, type something. Nothing is saved until you join.", "button_label": "Join free", "member_button_label": "Start a story"},
   "ro": {"title": "Scrie povești online, capitol cu capitol", "intro": "Găsește oamenii care vor să le citească. Cititorii urmăresc povestea și îți spun ce rânduri le-au plăcut.", "note": "Hai, scrie ceva. Nu se salvează nimic până nu îți faci cont.", "button_label": "Înscrie-te gratuit", "member_button_label": "Începe o poveste"}},
  {"id": "write-try", "kind": "try_editor",
   "en": {"heading": "Try the editor", "body": "", "button_label": "Keep it: join free"},
   "ro": {"heading": "Încearcă editorul", "body": "", "button_label": "Păstrează textul: înscrie-te gratuit"}},
  {"id": "write-ways", "kind": "three_ways",
   "en": {"heading": "From notes app to chapter one", "body": "One paragraph, three steps.", "notes_label": "In the notes app", "notes_meta": "Notes · 23:14", "editor_label": "In the editor", "editor_title": "Fifteen", "published_label": "Published, with a note", "published_title": "The Salt Mine Choir · Chapter 1", "passage": "Mara counted the voices again. Fourteen. Then, from the deepest gallery, one more.", "highlight": "Then, from the deepest gallery, one more.", "note": "Read it twice on the bus.", "note_by": "@bookfox"},
   "ro": {"heading": "De la notițe la primul capitol", "body": "Un paragraf, trei pași.", "notes_label": "În aplicația de notițe", "notes_meta": "Notițe · 23:14", "editor_label": "În editor", "editor_title": "Cincisprezece", "published_label": "Publicat, cu un comentariu", "published_title": "Corul din salină · Capitolul 1", "passage": "Mara a numărat din nou glasurile. Paisprezece. Apoi, din galeria cea mai adâncă, încă unul.", "highlight": "Apoi, din galeria cea mai adâncă, încă unul.", "note": "L-am citit de două ori în autobuz.", "note_by": "@bookfox"}},
  {"id": "write-atlas", "kind": "atlas_map", "link": "/help/how-to-story-atlas", "tint": "lilac",
   "en": {"heading": "Keep track of every character", "body": "The Story Atlas keeps characters, places, the storyline and ideas beside the chapters. It stays private until a part is turned on for readers.", "link_label": "See the Story Atlas", "areas": "Characters | 10\nRelationships | 11\nStory world | 11\nStoryline | 16\nIdeas | 6", "people": "Ana Pavel | grandmother\nIon Pavel | ex-miner\nIlie Pavel | the fifteenth voice\nMihai Rus | bus driver\nElena Rus | nurse\nMara Rus | protagonist | protagonist\nTeo Stan | best friend\nBianca Ene | throat sweets\nMrs. Dobre | choir leader\nCorina Lup | first soprano", "ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Mrs. Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Mrs. Dobre\nMrs. Dobre | custom | Ilie Pavel | knows about"},
   "ro": {"heading": "Ține evidența personajelor", "body": "În Atlasul poveștii ai personajele, locurile, firul poveștii și ideile chiar lângă capitole. Rămâne privat până când arăți o parte cititorilor.", "link_label": "Vezi Atlasul poveștii", "areas": "Personaje | 10\nRelații | 11\nLumea poveștii | 11\nFirul poveștii | 16\nIdei | 6", "people": "Ana Pavel | bunica\nIon Pavel | fost miner\nIlie Pavel | al 15-lea glas\nMihai Rus | șofer de autobuz\nElena Rus | asistentă\nMara Rus | protagonistă | protagonist\nTeo Stan | cel mai bun prieten\nBianca Ene | bomboane de gât\nDoamna Dobre | conduce corul\nCorina Lup | prima soprană", "ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Doamna Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Doamna Dobre\nDoamna Dobre | custom | Ilie Pavel | știe de"}},
  {"id": "write-cards", "kind": "picture_cards",
   "en": {"heading": "What you get from chapter one", "cards": "Every story on one profile | Under one pen name. Drafts stay private. | cover | The Salt Mine Choir | sky\nReaders who come back | Followers get each new chapter. | message | Chapter 2 is out ; The Salt Mine Choir | pink\nNothing gets lost | It saves as you type, on every device. | devices | Saved ; Saved ; Saved | green\nEvery right stays with the writer | No selling. No AI training. | byline | Written by ; you | yellow"},
   "ro": {"heading": "Ce ai încă de la primul capitol", "cards": "Toate poveștile pe un singur profil | Sub un singur pseudonim. Ciornele rămân private. | cover | Corul din salină | sky\nCititori care revin | Cine te urmărește află de fiecare capitol nou. | message | A apărut capitolul 2 ; Corul din salină | pink\nNu se pierde nimic | Se salvează pe măsură ce scrii, pe orice dispozitiv. | devices | Salvat ; Salvat ; Salvat | green\nToate drepturile rămân ale scriitorului | Nu vindem textele. Nu antrenăm AI cu ele. | byline | Scris de ; tine | yellow"}},
  {"id": "write-steps", "kind": "steps",
   "en": {"heading": "Start in 3 steps", "entries": [{"title": "Join free", "body": "With Google, Microsoft, Discord or an email address. The minimum age differs by country."}, {"title": "Name the story", "body": "A cover appears on its own."}, {"title": "Write chapter one", "body": "Publish today, or keep it private."}]},
   "ro": {"heading": "Începe în 3 pași", "entries": [{"title": "Înscrie-te gratuit", "body": "Cu Google, Microsoft, Discord sau o adresă de email. Vârsta minimă diferă de la o țară la alta."}, {"title": "Dă-i un nume poveștii", "body": "Coperta apare singură."}, {"title": "Scrie primul capitol", "body": "Publică-l azi sau păstrează-l privat."}]}},
  {"id": "write-questions", "kind": "questions",
   "en": {"heading": "Before you start", "items": [{"question": "Is writing free?", "answer": "Yes, writing on {{productName}} is free. Until plans start, every member also gets Premium free. [See plans](/c/plans)"}, {"question": "Who owns the story?", "answer": "The writer owns the story. {{productName}} may only show it, and only until the writer deletes it. [Terms of use](/legal/terms)"}, {"question": "Who can read it?", "answer": "Anyone old enough for the story’s rating. Without an account, they see the start of each chapter. Adult stories are closed to members under 18."}]},
   "ro": {"heading": "Înainte să începi", "items": [{"question": "Scrisul e gratuit?", "answer": "Da, scrisul pe {{productName}} e gratuit. Până pornesc planurile, fiecare membru primește și Premium gratuit. [Vezi planurile](/c/plans)"}, {"question": "Al cui e povestea?", "answer": "Povestea îi aparține scriitorului. {{productName}} are voie doar să o arate, și numai până când scriitorul o șterge. [Termenii de utilizare](/legal/terms)"}, {"question": "Cine o poate citi?", "answer": "Oricine are vârsta cerută de clasificarea poveștii. Fără cont, se vede doar începutul fiecărui capitol. Membrii sub 18 ani nu pot deschide poveștile pentru adulți."}]}},
  {"id": "write-end", "kind": "closing", "link": "/guides", "tint": "sky", "closing_picture": "paper", "offer_line": true,
   "en": {"heading": "Post chapter one", "body": "", "second_label": "Read the writing guides"},
   "ro": {"heading": "Publică primul capitol", "body": "", "second_label": "Citește ghidurile de scris"}}]}$json$::jsonb);

drop function pg_temp.publish_page(text, jsonb);
