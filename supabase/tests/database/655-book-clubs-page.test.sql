-- Database test: the Book clubs and writing groups page (S1-E11-98).
-- What it proves: the new block has its field rules; the page is live, passes Publish, keeps the
-- drawing's order and says neither "private" nor a price; Read and Together link to it and
-- Together's "See how spaces work" opens it; Publish refuses a thread without a name and lists of
-- different lengths.
-- Personas: none. Test data: the live pages, changed only inside this transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

-- 1. The field rules, so the editor draws the fields.
select is(
  (select count(*)::int from public.landing_block_field_rules() as rules
   where rules.block_kind = 'try_space'),
  5, 'the new block has its five fields');

-- The live pages' content, and a helper that changes one place and lists Publish's problems.
create temporary table clubs_live on commit drop as
  select pages.slug, (public.landing_page_live_version(pages.id)).content as content
  from public.landing_pages as pages where pages.slug in ('book-clubs', 'read', 'together');

create function pg_temp.problems_with(field_path text[], new_value text)
returns text[]
language sql
as $$
  select public.landing_page_problems('information',
    jsonb_set(clubs_live.content, array['blocks', '1'] || field_path, to_jsonb(new_value)))
  from clubs_live where clubs_live.slug = 'book-clubs';
$$;

create function pg_temp.box_links(page_slug text, language_code text)
returns text
language sql
as $$
  select blocks.block #>> array[language_code, 'links']
  from clubs_live, jsonb_array_elements(clubs_live.content -> 'blocks') as blocks (block)
  where clubs_live.slug = page_slug and blocks.block ->> 'kind' = 'more_links';
$$;

-- 2 to 4. The page itself.
select is(
  (select public.landing_page_problems('information', clubs_live.content)
   from clubs_live where clubs_live.slug = 'book-clubs'),
  '{}'::text[], 'the live Book clubs page passes Publish');
select is(
  (select array_agg(blocks.block ->> 'kind' order by blocks.place)
   from clubs_live,
     jsonb_array_elements(clubs_live.content -> 'blocks') with ordinality as blocks (block, place)
   where clubs_live.slug = 'book-clubs'),
  array['hero', 'try_space', 'picture_cards', 'steps', 'questions', 'more_links', 'closing'],
  'the sections are in the drawing''s order');
select is(
  (select count(*)::int from clubs_live
   where clubs_live.slug = 'book-clubs'
     and clubs_live.content::text ~* 'magic coffin|private|privat|€|\$|[0-9]+ members'), 0,
  'the page promises no private club, no price and no number of members');

-- 5 to 7. The links to it, and what already stood in the boxes.
select is(pg_temp.box_links('read', 'en'),
  E'Together | See what readers say about a line | /c/together\nBook clubs | Read a book with a group | /c/book-clubs',
  'Read links to it, after Together');
select is(pg_temp.box_links('together', 'ro'),
  E'Cluburi de carte | Deschide un grup | /c/book-clubs\nScrie | Publică primul capitol | /c/write',
  'Together links to it first');
select is(
  (select array[blocks.block #>> '{en,right_link}', blocks.block #>> '{ro,right_link}']
   from clubs_live, jsonb_array_elements(clubs_live.content -> 'blocks') as blocks (block)
   where clubs_live.slug = 'together' and blocks.block ->> 'kind' = 'two_lists'),
  array['See how spaces work | /c/book-clubs', 'Vezi cum funcționează spațiile | /c/book-clubs'],
  '"See how spaces work" opens the page in both languages');

-- 8 and 9. What Publish refuses.
select ok(exists (select 1 from unnest(pg_temp.problems_with(array['en', 'thread_lines'],
    E'Read first | inkwolf | pinned\nNo name\nChapter 2 | teo_ink | today')) as found
    where found like 'blocks.1.en.thread_lines.1:bad_line'),
  'Publish refuses a thread without the name of who started it');
select ok(cardinality(pg_temp.problems_with(array['ro', 'space_rules'], 'O singură regulă.')) > 0,
  'Publish refuses a different number of rules in the two languages');

select * from finish();
rollback;
