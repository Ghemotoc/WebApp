-- S1-E11-99: the Cookbooks and how-to guides page (/c/cookbooks), new.
--
-- What it does:
-- 1. Three new landing page blocks: try_recipe (a recipe whose amounts follow the servings),
--    cook_view (one step at a time, with its timers) and guide_card (what a how-to guide needs).
--    A picture card's list can have ticks (checks).
-- 2. The page itself, live from today in English and Romanian (Anna's drawing of 23 Dec 2026). The
--    recipe is invented; the page says that nobody tests recipes and shows no picture in one, as
--    readers don't see recipe pictures yet (S1-E3-14).
-- 3. The Write page's "More to try" box gets a link to it.
-- Who reads it: landing_page() for /c/cookbooks and the staff editor.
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
    ('guide_card', 'title', 80, true), ('guide_card', 'parts', 600, true);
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
 *   - try_recipe, cook_view and guide_card (S1-E11-99; read by lib/recipeSample.ts): 1 to 20
 *     ingredients "amount | unit | ingredient", 2 to 12 steps "words | minutes | start", 1 to 6
 *     guide parts "Name | words", and a recipe that serves 1 to 99;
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
      '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\| *(list|checks|pick|direction|cover|message|devices|byline) *\|[^|]*[^| ][^|]*(\| *(lilac|sky|yellow|pink|green) *)?$');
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

select pg_temp.publish_page('cookbooks', $json${"theme": "plum",
  "search": {"hidden": false, "en": {"title": "Write a cookbook or how-to guide online", "description": "Write recipes and how-to guides online, step by step. Readers change the servings and follow one step at a time. Free."}, "ro": {"title": "Carte de bucate și ghiduri pas cu pas online", "description": "Scrie online rețete și ghiduri pas cu pas. Cititorii schimbă porțiile și urmează câte un pas. Gratuit."}},
  "blocks": [
  {"id": "cookbooks-hero", "kind": "hero", "link": "/write/new", "showcase": "tool", "tint": "yellow",
   "en": {"title": "Write a cookbook online, one recipe at a time", "intro": "Change the servings below. The amounts follow.", "button_label": "Join free", "member_button_label": "Start a cookbook"},
   "ro": {"title": "Scrie o carte de bucate online, rețetă cu rețetă", "intro": "Schimbă mai jos numărul de porții. Cantitățile se schimbă și ele.", "button_label": "Înscrie-te gratuit", "member_button_label": "Începe o carte de bucate"}},
  {"id": "cookbooks-recipe", "kind": "try_recipe",
   "en": {"heading": "Grandma’s bean soup", "serves": "4", "ingredients": "300 | g | dried white beans\n2 |  | onions\n2 |  | carrots\n2 | tbsp | tomato paste\n2 | l | water", "recipe_steps": "Leave the beans in cold water overnight, then drain them.\nCover with fresh water and boil hard for 10 minutes. Drain again. | 10\nAdd the vegetables and the measured water. Simmer until the beans are soft. | 60\nStir in the tomato paste and add salt at the end."},
   "ro": {"heading": "Ciorba de fasole a bunicii", "serves": "4", "ingredients": "300 | g | fasole albă uscată\n2 |  | cepe\n2 |  | morcovi\n2 | linguri | pastă de roșii\n2 | l | apă", "recipe_steps": "Lasă fasolea în apă rece peste noapte, apoi scurge-o.\nAcoperă cu apă proaspătă și fierbe în clocot 10 minute. Scurge din nou. | 10\nAdaugă legumele și apa măsurată. Fierbe la foc mic până se înmoaie fasolea. | 60\nAmestecă pasta de roșii și pune sare la final."}},
  {"id": "cookbooks-cook", "kind": "cook_view", "tint": "sky",
   "en": {"heading": "Cook view, one step at a time", "body": "Large type and the writer’s timers, for reading from across the counter.", "recipe_steps": "Leave the beans in cold water overnight, then drain them.\nCover with fresh water and boil hard for 10 minutes. Drain again. | 10\nAdd the vegetables and the measured water. Simmer until the beans are soft. | 60 | start\nStir in the tomato paste and add salt at the end."},
   "ro": {"heading": "Modul de gătit, pas cu pas", "body": "Litere mari și cronometrele autorului, ca să le vezi și din celălalt capăt al bucătăriei.", "recipe_steps": "Lasă fasolea în apă rece peste noapte, apoi scurge-o.\nAcoperă cu apă proaspătă și fierbe în clocot 10 minute. Scurge din nou. | 10\nAdaugă legumele și apa măsurată. Fierbe la foc mic până se înmoaie fasolea. | 60 | start\nAmestecă pasta de roșii și pune sare la final."}},
  {"id": "cookbooks-guide", "kind": "guide_card", "tint": "green",
   "en": {"heading": "How-to guides, with safety before step one", "body": "Materials, tools and safety notes come first. Sharp tools, heat or chemicals always need a safety note.", "title": "Fix a wobbly chair", "parts": "Materials | Wood glue, a cloth\nTools | Screwdriver, two clamps\nSafety | Open a window while the glue dries."},
   "ro": {"heading": "Ghiduri pas cu pas, cu notele de siguranță înainte de primul pas", "body": "Materialele, uneltele și notele de siguranță apar primele. Pentru unelte ascuțite, căldură sau substanțe chimice, nota de siguranță e obligatorie.", "title": "Repară un scaun care se clatină", "parts": "Materiale | Adeziv pentru lemn, o cârpă\nUnelte | Șurubelniță, două cleme\nSiguranță | Ține o fereastră deschisă cât se usucă adezivul."}},
  {"id": "cookbooks-cards", "kind": "picture_cards",
   "en": {"heading": "A family recipe book that gets used", "cards": "Boxes to fill in | Servings, times, ingredients, steps and tips. Nothing to lay out. | checks | Servings ; Ingredients ; Steps | sky\nOne page on paper | A recipe prints on one page. Members can print the whole book, with contents. | list | Soups ; Sunday lunch ; Things with apples | pink"},
   "ro": {"heading": "O carte de rețete de familie pe care chiar o folosești", "cards": "Câmpuri de completat | Porții, timpi, ingrediente, pași și sfaturi. Nu trebuie să aranjezi nimic în pagină. | checks | Porții ; Ingrediente ; Pași | sky\nO pagină pe hârtie | O rețetă se tipărește pe o pagină. Membrii pot tipări toată cartea, cu cuprins. | list | Supe ; Prânz de duminică ; Bunătăți cu mere | pink"}},
  {"id": "cookbooks-steps", "kind": "steps",
   "en": {"heading": "Start in 3 steps", "entries": [{"title": "Join free", "body": "With Google, Microsoft, Discord or an email address. The minimum age differs by country."}, {"title": "Pick Cookbooks or How-to", "body": "The boxes are ready."}, {"title": "Write down one recipe", "body": "Start with the one people ask for."}]},
   "ro": {"heading": "Începe în 3 pași", "entries": [{"title": "Înscrie-te gratuit", "body": "Cu Google, Microsoft, Discord sau o adresă de email. Vârsta minimă diferă de la o țară la alta."}, {"title": "Alege Carte de bucate sau Ghid", "body": "Câmpurile sunt gata."}, {"title": "Scrie o rețetă", "body": "Începe cu cea pe care ți-o cere toată lumea."}]}},
  {"id": "cookbooks-questions", "kind": "questions",
   "en": {"heading": "Before you start cooking", "items": [{"question": "How do I make a family recipe book?", "answer": "Start a cookbook, add a recipe as a chapter and publish it when it is ready. Until then it stays private."}, {"question": "Can I print it?", "answer": "Yes. Print one recipe, or the whole book with contents."}, {"question": "Can readers change the servings?", "answer": "Yes, from 1 to 99, and the amounts change with them."}, {"question": "Do you test the recipes?", "answer": "No. The writer is responsible for a recipe, and every reader can report a mistake."}]},
   "ro": {"heading": "Înainte să începi", "items": [{"question": "Cum fac o carte de rețete de familie?", "answer": "Începi o carte de bucate, adaugi fiecare rețetă ca pe un capitol și o publici când e gata. Până atunci rămâne privată."}, {"question": "O pot tipări?", "answer": "Da. Tipărești o rețetă sau toată cartea, cu cuprins."}, {"question": "Pot cititorii să schimbe porțiile?", "answer": "Da, de la 1 la 99, iar cantitățile se schimbă odată cu ele."}, {"question": "Testați rețetele?", "answer": "Nu. Autorul răspunde de rețetă, iar orice cititor poate raporta o greșeală."}]}},
  {"id": "cookbooks-more", "kind": "more_links",
   "en": {"heading": "More to try", "links": "Write | Every layout in one editor | /c/write\nFor teachers | A how-to guide as an assignment | /c/teachers"},
   "ro": {"heading": "Mai încearcă", "links": "Scrie | Toate formatele într-un singur editor | /c/write\nPentru profesori | Un ghid ca temă pentru clasă | /c/teachers"}},
  {"id": "cookbooks-end", "kind": "closing", "link": "/c/write", "tint": "pink", "closing_picture": "yarn", "offer_line": true,
   "en": {"heading": "Write down the one everybody asks for", "body": "", "second_label": "See how writing works"},
   "ro": {"heading": "Scrie-o pe cea pe care o cere toată lumea", "body": "", "second_label": "Vezi cum scrii aici"}}]}$json$::jsonb);

/* ---------- 3. The link on the Write page ---------- */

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

select pg_temp.add_more_link('write',
  'Cookbooks | Recipes and how-to guides, step by step | /c/cookbooks',
  'Cărți de bucate | Rețete și ghiduri, pas cu pas | /c/cookbooks');

drop function pg_temp.add_more_link(text, text, text);
drop function pg_temp.publish_page(text, jsonb);
