-- Database tests for LANDING-FIX-1b: one look per landing page (Robert, 14 Dec 2026, 09:15 UTC:
-- "i approve the new landing pages"; doc tab "Layout: one look per page"; boards A10dp to A10gp).
-- What it proves:
-- - the staff editor knows the five new blocks and the hero's optional facts;
-- - the publish checks refuse a timeline, facts table, noticeboard or hero facts with too few or
--   too many entries or lines, or a different number in the two languages, and pass good ones;
-- - /c/write, /c/read, /c/together and /c/teachers are live with their own signature section, pass
--   the publish checks, and keep the try-it editor and first chapter the heroes draw.
-- No personas: the pages are read as a visitor. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(16);

/* ---------- 1. The new fields ---------- */

select is(
  (select array_agg(distinct block_kind order by block_kind)
   from public.landing_block_field_rules()
   where block_kind in ('three_ways', 'story_shelves', 'noticeboard', 'timeline', 'facts_table')),
  array['facts_table', 'noticeboard', 'story_shelves', 'three_ways', 'timeline'],
  'the editor knows the five signature blocks');
select is(
  (select is_required from public.landing_block_field_rules()
   where block_kind = 'hero' and field_name = 'facts'),
  false, 'a hero''s facts are optional, so every saved hero still passes');
select is(
  (select is_required from public.landing_block_field_rules()
   where block_kind = 'story_shelves' and field_name = 'heading'),
  false, 'the story shelves need no heading of their own');

/* ---------- 2. The publish checks of the new blocks ---------- */

-- A timeline or facts table with the given number of entries in each language.
create function pg_temp.entries_block(block_kind text, english_count integer, romanian_count integer)
returns jsonb language sql as $$
  select jsonb_build_object('kind', block_kind,
    'en', jsonb_build_object('heading', 'H', 'entries', coalesce((select jsonb_agg(jsonb_build_object('title', 'Week ' || n, 'body', 'Words'))
                                                 from generate_series(1, english_count) as n), '[]'::jsonb)),
    'ro', jsonb_build_object('heading', 'H', 'entries', coalesce((select jsonb_agg(jsonb_build_object('title', 'Săptămâna ' || n, 'body', 'Cuvinte'))
                                                 from generate_series(1, romanian_count) as n), '[]'::jsonb)));
$$;

select is(public.landing_signature_problems(pg_temp.entries_block('timeline', 4, 4), 'blocks.1'),
  '{}'::text[], 'a term of four weeks in both languages passes');
select is(public.landing_signature_problems(pg_temp.entries_block('timeline', 7, 7), 'blocks.1'),
  array['blocks.1.entries:wrong_number'], 'a timeline holds six steps at most');
select is(public.landing_signature_problems(pg_temp.entries_block('facts_table', 3, 2), 'blocks.2'),
  array['blocks.2.entries:wrong_number'], 'a facts table needs the same rows in both languages');
select is(
  public.landing_signature_problems(
    jsonb_set(pg_temp.entries_block('facts_table', 2, 2), '{ro,entries,1,body}', '" "'), 'blocks.2'),
  array['blocks.2.ro.entries.1:empty'], 'every row of a facts table needs an answer');
select is(
  public.landing_signature_problems(
    '{"kind": "noticeboard", "en": {"forums": "A | B\nC | D", "spaces": "E | F"}, "ro": {"forums": "A | B\nC | D", "spaces": "E | F"}}'::jsonb,
    'blocks.1'),
  '{}'::text[], 'a noticeboard with threads and spaces in both languages passes');
select is(
  public.landing_signature_problems(
    '{"kind": "noticeboard", "en": {"forums": "A | B\nC | D", "spaces": ""}, "ro": {"forums": "A | B", "spaces": ""}}'::jsonb,
    'blocks.1'),
  array['blocks.1.forums:lines_wrong_number', 'blocks.1.spaces:lines_wrong_number'],
  'a noticeboard needs at least one space, and the same threads in both languages');
select is(
  public.landing_signature_problems(
    jsonb_build_object('kind', 'hero',
      'en', jsonb_build_object('facts', E'1\n2\n3\n4\n5'), 'ro', jsonb_build_object('facts', E'1\n2\n3\n4\n5')),
    'blocks.0'),
  array['blocks.0.facts:lines_wrong_number'], 'a hero holds four facts at most');
select ok(
  'blocks.0.facts:lines_wrong_number' = any(public.landing_block_extra_problems(
    '{"kind": "hero", "en": {"facts": "One"}, "ro": {}}'::jsonb, 'blocks.0')),
  'Publish runs the new checks: a fact in one language only is refused');

/* ---------- 3. The four pages, as a visitor reads them ---------- */

set local role anon;
select is(
  (select array_agg(block ->> 'kind' order by place)
   from jsonb_array_elements(public.landing_page('write') #> '{content,blocks}') with ordinality as blocks (block, place)
   where place <= 3),
  array['hero', 'try_editor', 'three_ways'],
  'Write keeps its try-it editor for the hero and shows one paragraph three ways after it');
select ok(
  public.landing_page('read') #> '{content,blocks}' @> '[{"kind": "trending_row"}, {"kind": "completed_row"}]'
  and not (public.landing_page('read') #> '{content,blocks}' @> '[{"id": "read-quote"}]'),
  'Read has the real shelves, and the quote is gone');
select ok(
  public.landing_page('together') #> '{content,blocks}' @> '[{"kind": "try_comments"}, {"kind": "two_lists"}]'
  and not (public.landing_page('together') #> '{content,blocks}' @> '[{"kind": "noticeboard"}]'),
  'Together shows comments on a line and two lists instead of the noticeboard (S1-E11-95)');
select ok(
  public.landing_page('teachers') #> '{content,blocks}' @> '[{"kind": "timeline"}, {"kind": "facts_table"}]'
  and public.landing_page('teachers') #>> '{content,blocks,0,ro,facts}' like 'Preț pentru fiecare școală.%',
  'Classes shows facts beside the title, the term on one line and a facts table');
reset role;

select is(
  (select count(*)::int
   from public.landing_pages as pages
   where pages.slug in ('write', 'read', 'together', 'teachers')
     and cardinality(public.landing_page_problems(pages.page_type,
       (public.landing_page_live_version(pages.id)).content)) = 0),
  4, 'the four pages'' live versions pass the publish checks');

select * from finish();
rollback;
