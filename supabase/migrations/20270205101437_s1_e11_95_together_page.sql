-- S1-E11-95: the Together page (/c/together), rebuilt from the drawing of 23 Dec 2026.
--
-- What it does:
-- 1. Two new landing page blocks: try_comments (a story's lines; a press on one shows what readers
--    said about it) and two_lists (two lists side by side, each with a link). Two new pictures for
--    a card: lock and flag.
-- 2. The page's new content in English and Romanian, live from today. Its "More to try" box stays.
--    The comments are written by staff, and no line says how many people use the forums.
-- Who reads it: landing_page() for /c/together and the staff editor.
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
    ('trending_row', 'heading', 80, true), ('completed_row', 'heading', 80, true),
    -- S1-E11-95: a story's lines with their comments, and two lists side by side.
    ('try_comments', 'heading', 80, true), ('try_comments', 'talk_lines', 1600, true),
    ('try_comments', 'note', 80, true),
    ('two_lists', 'heading', 80, true), ('two_lists', 'body', 300, false),
    ('two_lists', 'left_title', 80, true), ('two_lists', 'left_intro', 120, false),
    ('two_lists', 'left_lines', 800, true), ('two_lists', 'left_link', 120, true),
    ('two_lists', 'right_title', 80, true), ('two_lists', 'right_intro', 120, false),
    ('two_lists', 'right_lines', 800, true), ('two_lists', 'right_link', 120, true);
$$;

comment on function public.landing_tool_field_rules() is
  'Internal: the text fields of the product pages'' own landing page blocks, with their limits (S1-E11-92).';
revoke all on function public.landing_tool_field_rules() from public;

/*
 * landing_together_problems: the lines of the Together page's own blocks (S1-E11-95), read by
 * lib/talkLines.ts. Inputs: the block and its path ("blocks.3"). Returns: the problems, empty when
 * the block is fine or of another kind.
 *   - try_comments: 2 to 24 lines, the same number in both languages: "# a line of the story" (with
 *     "| open" for the one shown first), then its comments "name | words", or "> name | words" for
 *     the writer. The first line is a line of the story;
 *   - two_lists: 2 to 6 rows a list, "title | the line under it", the same number in both
 *     languages, and a link "words | /address" to a page of ours.
 * Where it fits: landing_tool_problems(). Errors: none.
 */
create or replace function public.landing_together_problems(block jsonb, block_path text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := '{}';
  language_code text;
  list_side text;
begin
  -- Step 1: the story's lines and their comments.
  if block ->> 'kind' = 'try_comments' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'talk_lines', 2, 24,
      '^ *(#[^|]*[^| #][^|]*(\| *open *)?|[^|#]*[^| #>][^|#]*\|[^|]*[^| ][^|]*)$');
    foreach language_code in array array['ro', 'en'] loop
      if btrim(coalesce(block #>> array[language_code, 'talk_lines'], '')) not like '#%' then
        problems := problems || (block_path || '.' || language_code || '.talk_lines.0:bad_line');
      end if;
    end loop;
  end if;
  -- Step 2: the two lists and their links.
  if block ->> 'kind' = 'two_lists' then
    foreach list_side in array array['left', 'right'] loop
      problems := problems
        || public.landing_about_lines_problems(block, block_path, list_side || '_lines', 2, 6,
          '^[^|]*[^| ][^|]*(\|[^|]*)?$');
      foreach language_code in array array['ro', 'en'] loop
        if coalesce(block #>> array[language_code, list_side || '_link'], '')
           !~ '^[^|]*[^| ][^|]*\| */[a-z0-9_-][a-z0-9/_-]* *$' then
          problems := problems
            || (block_path || '.' || language_code || '.' || list_side || '_link:bad_line');
        end if;
      end loop;
    end loop;
  end if;
  return problems;
end;
$$;

comment on function public.landing_together_problems(jsonb, text) is
  'Internal: the line formats of the Together page''s blocks, try_comments and two_lists (S1-E11-95).';
revoke all on function public.landing_together_problems(jsonb, text) from public;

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

select pg_temp.publish_page('together', $json${"theme": "plum",
  "search": {"hidden": false, "en": {"title": "Online writing community with story feedback", "description": "Join an online writing community. Comment on a single line, swap feedback in forums and start a space for a genre. A person reads every report."}, "ro": {"title": "Comunitate de scriitori: păreri despre povești", "description": "Intră într-o comunitate de scriitori online. Comentează un rând, schimbă păreri pe forum și deschide un spațiu pentru un gen. Un om citește fiecare raportare."}},
  "blocks": [
  {"id": "together-hero", "kind": "hero", "link": "/forums", "showcase": "tool", "tint": "pink",
   "en": {"title": "An online writing community that talks about stories, line by line", "intro": "Press a line to see what readers said about it.", "button_label": "Join free", "member_button_label": "See forums"},
   "ro": {"title": "O comunitate online de scriitori care discută povești rând cu rând", "intro": "Apasă pe un rând ca să vezi ce au spus cititorii.", "button_label": "Înscrie-te gratuit", "member_button_label": "Vezi forumurile"}},
  {"id": "together-try", "kind": "try_comments",
   "en": {"heading": "The Salt Mine Choir, chapter 1", "note": "No comment here yet.", "talk_lines": "# Mara counted the voices again.\n@bookfox | She counts when she is scared. Nice touch.\n> @inkwolf · Writer | She learned it from her grandmother.\n# Fourteen.\n# Then, from the deepest gallery, one more. | open\n@teo_ink | I read this one twice.\n@bookfox | Is it Ilie? Please say it’s Ilie.\n> @inkwolf · Writer | Chapter 3 knows.\n# Nobody turned around.\n@teo_ink | Four words, and I put the kettle down."},
   "ro": {"heading": "Corul din salină, capitolul 1", "note": "Încă niciun comentariu aici.", "talk_lines": "# Mara a numărat din nou glasurile.\n@bookfox | Numără când îi e frică. Frumos detaliul ăsta.\n> @inkwolf · Autor | A învățat de la bunica.\n# Paisprezece.\n# Apoi, din galeria cea mai adâncă, încă unul. | open\n@teo_ink | Rândul ăsta l-am citit de două ori.\n@bookfox | E Ilie? Spune că e Ilie.\n> @inkwolf · Autor | Capitolul 3 știe.\n# Nimeni nu s-a întors.\n@teo_ink | Patru cuvinte și am lăsat ceaiul din mână."}},
  {"id": "together-places", "kind": "two_lists",
   "en": {"heading": "Writing forums and spaces", "body": "Forums are open to everyone. A space is a group’s own corner, with its own rules.", "left_title": "Talk in the forums", "left_intro": "Things to bring along:", "left_lines": "Swap: two chapters for two chapters | Feedback\nA villain who thinks he is right | Craft\nWhat are you reading on the commute? | Reading", "left_link": "See the forums | /forums", "right_title": "Start a space", "right_intro": "A space can be about:", "right_lines": "One story | Its readers, one chapter at a time\nOne genre | Fantasy, crime, love letters\nOne habit | A poem every Tuesday", "right_link": "See how spaces work | /spaces"},
   "ro": {"heading": "Forumuri și spații pentru scriitori", "body": "Forumurile sunt deschise tuturor. Un spațiu e colțul unui grup, cu regulile lui.", "left_title": "Discută pe forum", "left_intro": "Despre ce poți scrie:", "left_lines": "Schimb: două capitole pentru două capitole | Păreri\nUn personaj negativ care crede că are dreptate | Tehnica scrisului\nCe citești pe drum? | Lectură", "left_link": "Vezi forumurile | /forums", "right_title": "Deschide un spațiu", "right_intro": "Un spațiu poate fi despre:", "right_lines": "O singură poveste | Cititorii ei, capitol cu capitol\nUn singur gen | Fantasy, polițiste, scrisori de dragoste\nUn singur obicei | O poezie în fiecare marți", "right_link": "Vezi cum funcționează spațiile | /spaces"}},
  {"id": "together-cards", "kind": "picture_cards",
   "en": {"heading": "Feedback that helps the next chapter", "cards": "On a single line | Readers comment on the exact words, not only at the end. | message | “…one more.” ; 3 comments | yellow\nMessages, on your terms | Everyone, people you follow or nobody can write to you. | tags | Everyone ; People I follow ; Nobody | sky\nBlock a person | A blocked person can’t comment or write to you. | lock | Blocked | green\nA person reads every report | No account needed to send one. | flag | Report | pink"},
   "ro": {"heading": "Păreri care ajută capitolul următor", "cards": "Pe un singur rând | Cititorii comentează chiar rândul respectiv, nu doar la final. | message | „…încă unul.” ; 3 comentarii | yellow\nMesaje doar de la cine vrei | Îți poate scrie oricine, doar oamenii pe care îi urmărești sau nimeni. | tags | Oricine ; Oamenii pe care îi urmăresc ; Nimeni | sky\nBlochează pe cineva | O persoană blocată nu mai poate comenta la tine și nu-ți mai poate scrie. | lock | Blocat | green\nUn om citește fiecare raportare | Poți raporta și fără cont. | flag | Raportează | pink"}},
  {"id": "together-steps", "kind": "steps",
   "en": {"heading": "Start in 3 steps", "entries": [{"title": "Join free", "body": "With Google, Microsoft, Discord or an email address. The minimum age differs by country."}, {"title": "Pick a place", "body": "A story, a forum or a space."}, {"title": "Post a first comment", "body": "One line about one line is enough."}]},
   "ro": {"heading": "Începe în 3 pași", "entries": [{"title": "Înscrie-te gratuit", "body": "Cu Google, Microsoft, Discord sau o adresă de email. Vârsta minimă diferă de la o țară la alta."}, {"title": "Alege un loc", "body": "O poveste, un forum sau un spațiu."}, {"title": "Scrie primul comentariu", "body": "E de ajuns un rând despre un rând."}]}},
  {"id": "together-questions", "kind": "questions",
   "en": {"heading": "Before you join in", "items": [{"question": "Where can I get feedback on my writing?", "answer": "On the lines of a published chapter, and in the forums, where writers can swap chapters."}, {"question": "Who can comment on a story?", "answer": "Anyone with an account who can open the story. The writer can turn comments off."}, {"question": "Who can message me?", "answer": "You choose who can message you: everyone, people you follow or nobody. Adults can never message under-16s. At 16 and 17, messages from adults stay off until you turn them on."}, {"question": "Who moderates?", "answer": "Our team, and the moderators of each space. A person reads every report. No machine filters what people write."}]},
   "ro": {"heading": "Înainte să intri în discuție", "items": [{"question": "Unde pot primi păreri despre ce scriu?", "answer": "Pe rândurile unui capitol publicat și pe forum, unde scriitorii pot face schimb de capitole."}, {"question": "Cine poate comenta o poveste?", "answer": "Oricine are cont și poate deschide povestea. Autorul poate opri comentariile."}, {"question": "Cine îmi poate trimite mesaje?", "answer": "Tu alegi cine îți poate scrie: oricine, cei pe care îi urmărești sau nimeni. Adulții nu le pot scrie niciodată celor sub 16 ani. La 16 și 17 ani, mesajele de la adulți sunt oprite până le pornești tu."}, {"question": "Cine moderează?", "answer": "Echipa noastră și moderatorii fiecărui spațiu. Un om citește fiecare raportare. Niciun program nu filtrează ce scriu oamenii."}]}},
  {"id": "together-end", "kind": "closing", "link": "/forums", "tint": "sky", "closing_picture": "fluff", "offer_line": true,
   "en": {"heading": "Join the conversation", "body": "Start with the line you can’t stop thinking about.", "second_label": "See the forums"},
   "ro": {"heading": "Intră în discuție", "body": "Începe cu rândul care nu-ți iese din minte.", "second_label": "Vezi forumurile"}}]}$json$::jsonb);

drop function pg_temp.publish_page(text, jsonb);
