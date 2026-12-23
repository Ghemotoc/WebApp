-- S1-E11-100: the "More to try" box, links from one public page to the next.
--
-- What it does:
-- 1. A new landing page block, more_links: a heading and one to three links to pages of ours, each
--    with what waits there. Its field rules and publish checks join the product pages' own.
-- 2. The block on five live pages, above the last band: Plays, Write, Read, Together and Classes
--    (Robert, 23 Dec 2026, 14:02 UTC, approved the drawing "Top menu, footer and links"). A link
--    appears only once its page is live, so Story Atlas opens its Help page for now, and Cookbooks
--    and Book clubs join with their own stories (S1-E11-97, 99 and 98).
-- Who reads it: landing_page() for these pages; the menu and footer are in src/app/navigation.ts.
-- Personal data: none. RLS and grants: unchanged (no new table).

/* ---------- 1. The new block ---------- */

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
    ('more_links', 'heading', 80, true), ('more_links', 'links', 800, true);
$$;

comment on function public.landing_tool_field_rules() is
  'Internal: the text fields of the product pages'' own landing page blocks, with their limits (S1-E11-92).';
revoke all on function public.landing_tool_field_rules() from public;

/*
 * landing_tool_problems: what the product pages' blocks need beyond their text fields.
 * Inputs: the block and its path ("blocks.3"). Returns: the problems, empty when the block is fine.
 *   - picture_cards: 2 to 6 lines, the same number in both languages, each
 *     "Title | words | picture | item ; item" with a picture the page can draw
 *     (pictureCardKinds in src/features/landing-pages/lib/pictureCardLines.ts);
 *   - any block with a tint: one of the five tints (landingTints in src/schemas/landingPages.ts);
 *   - closing: a second link's words need an address, and the address is one of our own pages, a
 *     query allowed ("/discover/all/classics?category=plays"), or an https address.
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
begin
  -- Step 1: the cards' lines.
  if block ->> 'kind' = 'picture_cards' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'cards', 2, 6,
      '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\| *(list|pick|direction) *\|[^|]*[^| ][^|]*$');
  end if;
  -- Step 1b (S1-E11-100): the links to other pages, one to three of our own, "/" once at the start.
  if block ->> 'kind' = 'more_links' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'links', 1, 3,
      '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\| */[a-z0-9_-][a-z0-9/_-]*(\?[a-z0-9_=&-]+)? *$');
  end if;
  -- Step 2: the band's tint, when one is set.
  if block ? 'tint' and coalesce(block ->> 'tint', '') not in ('lilac', 'sky', 'yellow', 'pink', 'green') then
    problems := problems || (block_path || '.tint:unknown');
  end if;
  -- Step 3: the closing band's second link.
  if block ->> 'kind' = 'closing' then
    has_second_label := btrim(coalesce(block #>> '{ro,second_label}', '')) <> ''
      or btrim(coalesce(block #>> '{en,second_label}', '')) <> '';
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
  'Internal: a product page block''s problems beyond its text fields: card lines, tint and second link (S1-E11-92).';
revoke all on function public.landing_tool_problems(jsonb, text) from public;

/* ---------- 2. The box on the five live pages ---------- */

/*
 * pg_temp.lay_out_page: publishes, from today, a new version of one landing page made from its
 * live version with a few changes, so staff edits stay. The same temporary function as in
 * 20270205101257 (COPY-SKILLS-2), gone at the end of this file.
 * Inputs: the page's address after /c/ and the changes; this file uses only
 *   {"after": "<block id>", "block": {…}}   adds a block after the one named, or before the
 *                                           page's last block when staff removed that one
 * It does nothing when the page has no live version, and running it twice adds nothing.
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

select pg_temp.lay_out_page('plays', $json$[
 {
  "after": "plays-questions",
  "block": {
   "id": "plays-more",
   "kind": "more_links",
   "en": {
    "heading": "More to try",
    "links": "Write | Every layout in one editor | /c/write\nStory Atlas | Plan the cast and the plot | /help/how-to-story-atlas"
   },
   "ro": {
    "heading": "Mai încearcă",
    "links": "Scrie | Toate formatele într-un singur editor | /c/write\nAtlasul poveștii | Planifică personajele și intriga | /help/how-to-story-atlas"
   }
  }
 }
]$json$::jsonb);

select pg_temp.lay_out_page('write', $json$[
 {
  "after": "write-questions",
  "block": {
   "id": "write-more",
   "kind": "more_links",
   "en": {
    "heading": "More to try",
    "links": "Story Atlas | Keep track of characters and places | /help/how-to-story-atlas\nPlays | Type a scene and the layout follows | /c/plays"
   },
   "ro": {
    "heading": "Mai încearcă",
    "links": "Atlasul poveștii | Ține evidența personajelor și a locurilor | /help/how-to-story-atlas\nPiese de teatru | Scrii o scenă și se așază singură în pagină | /c/plays"
   }
  }
 }
]$json$::jsonb);

select pg_temp.lay_out_page('read', $json$[
 {
  "after": "read-questions",
  "block": {
   "id": "read-more",
   "kind": "more_links",
   "en": {
    "heading": "More to try",
    "links": "Together | See what readers say about a line | /c/together"
   },
   "ro": {
    "heading": "Mai încearcă",
    "links": "Împreună | Vezi ce spun cititorii despre un rând | /c/together"
   }
  }
 }
]$json$::jsonb);

select pg_temp.lay_out_page('together', $json$[
 {
  "after": "together-steps",
  "block": {
   "id": "together-more",
   "kind": "more_links",
   "en": {
    "heading": "More to try",
    "links": "Write | Post a first chapter | /c/write"
   },
   "ro": {
    "heading": "Mai încearcă",
    "links": "Scrie | Publică primul capitol | /c/write"
   }
  }
 }
]$json$::jsonb);

select pg_temp.lay_out_page('teachers', $json$[
 {
  "after": "teachers-questions",
  "block": {
   "id": "teachers-more",
   "kind": "more_links",
   "en": {
    "heading": "More to try",
    "links": "Write | The editor students use | /c/write\nPlays | A play for the drama group | /c/plays"
   },
   "ro": {
    "heading": "Mai încearcă",
    "links": "Scrie | Editorul folosit de elevi | /c/write\nPiese de teatru | O piesă pentru trupa școlii | /c/plays"
   }
  }
 }
]$json$::jsonb);

drop function pg_temp.lay_out_page(text, jsonb);
