-- Database tests for a writer's series (PREMIUM-2a; Robert, 30 Nov 2026; CLAUDE.md rule 1).
-- What it proves:
-- - a writer makes a series of two of their own stories in order (allowed), sees it in
--   my_series() and series_atlas(), and can rename it, move a book and remove one;
-- - another account can't put someone's story in its series, nor add to, rename or delete
--   someone's series (denied); nobody reads another writer's rows directly (RLS);
-- - a story is in one series at most; a name is 1 to 120 characters;
-- - old plans sharing a series name are suggested once, and nothing is made by suggesting;
-- - readers: the series page lists the books in order; a 16+ book is left out entirely for a reader
--   of 15 (kid_14_ok, born 2011), and shown to an adult; a series kept off the reader page is
--   not found; "Book 2 of …" shows on the second book's story page;
-- - once premium closes, a free writer can't make a series or add a book (hint premium), but can
--   still rename theirs and read it;
-- - a series is reportable by a reader who can see it.
-- Personas: adult_writer (…01, seed stories …9000-…01 and …02), teen_17 (…02), kid_14_ok (…03),
-- moderator (…10).
-- Rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(31);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.as_postgres() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
-- The SQLSTATE a statement raises, or null; with the hint when there is one.
create function pg_temp.refusal(statement text) returns text language plpgsql as $$
declare
  error_hint text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics error_hint = pg_exception_hint;
  return sqlstate || coalesce(':' || nullif(error_hint, ''), '');
end;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- Setup: both seed stories get a published chapter (so readers can see them), book 2 is 16+, and
-- teen_17 owns a story of their own. Both of adult_writer's old plans call the series "Salt Mine".
update public.stories set first_published_at = now()
where id in ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-9000-000000000002');
update public.stories set rating = '16_plus' where id = '00000000-0000-4000-9000-000000000002';
insert into public.chapters (story_id, user_id, code, position, status, published_title, published_body)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'ser442aa', 90,
        'published', 'One', 'Synthetic text.'),
       ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'ser442bb', 90,
        'published', 'Two', 'Synthetic text.');
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating)
select '00000000-0000-4000-9442-000000000003', '00000000-0000-4000-8000-000000000002', 'teen-story-442',
       'Teen story', 'en', category_id, 'all_ages'
from public.stories where id = '00000000-0000-4000-9000-000000000001';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.story_plan('statia-meteo-seed01');
select public.story_plan('the-girl-who-fixed-radios-seed02');
select pg_temp.as_postgres();
update public.story_plans set series_name = 'Salt Mine'
where story_id in ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-9000-000000000002');

-- 1. The suggestion: both old plans share "Salt Mine"; nothing is made by asking.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.series_suggestions() -> 0 ->> 'name', 'Salt Mine',
  'old plans sharing a series name are suggested');
select is(jsonb_array_length(public.series_suggestions() -> 0 -> 'storyIds'), 2,
  'the suggestion ticks both books');
select is(jsonb_array_length(public.my_series()), 0, 'nothing is made by suggesting');

-- 2. Making a series (allowed) and its rules.
select is(pg_temp.refusal($$ select public.create_series('  ', array['00000000-0000-4000-9000-000000000001'::uuid]) $$),
  '23514:name_required', 'a series needs a name');
select is(pg_temp.refusal($$ select public.create_series(repeat('a', 121), array['00000000-0000-4000-9000-000000000001'::uuid]) $$),
  '23514:name_too_long', 'a series name has up to 120 characters');
select is(pg_temp.refusal($$ select public.create_series('Mine', array['00000000-0000-4000-9442-000000000003'::uuid]) $$),
  '42501', 'a writer can''t put someone else''s story in their series');
select is(public.create_series('The Salt Mine books',
    array['00000000-0000-4000-9000-000000000001'::uuid, '00000000-0000-4000-9000-000000000002'::uuid]),
  'the-salt-mine-books', 'a writer makes a series of two of their stories');
select is((public.series_atlas('the-salt-mine-books') -> 'books' -> 1 ->> 'slug'), 'the-girl-who-fixed-radios-seed02',
  'the series Atlas lists the books in order');
select is((select count(*)::integer from public.story_series), 1,
  'allowed: story_series_select_own: the writer reads their own series row');
select is((select count(*)::integer from public.story_series_stories), 2,
  'allowed: story_series_stories_select_own: and which of their books are in it');
select is(pg_temp.refusal($$ select public.create_series('Other', array['00000000-0000-4000-9000-000000000001'::uuid]) $$),
  '23514:in_another_series', 'a story is in one series at most');
select is(jsonb_array_length(public.series_suggestions()), 0,
  'a suggestion is not made again once its books are in a series');

-- 3. Another account: no direct reads, no changes to someone's series (denied).
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is((select count(*)::integer from public.story_series), 0,
  'denied: story_series_select_own: denied: story_series_select_moderators: nobody else reads a writer''s series rows');
select is((select count(*)::integer from public.story_series_stories), 0,
  'denied: story_series_stories_select_own: nor which books are in it');
select is(pg_temp.refusal($$ select public.add_series_story('the-salt-mine-books', '00000000-0000-4000-9442-000000000003') $$),
  '23514:not_found', 'another account can''t add to someone''s series');
select is(pg_temp.refusal($$ select public.rename_series('the-salt-mine-books', 'Mine now') $$),
  '23514:not_found', 'nor rename it');
select is(pg_temp.refusal($$ select public.delete_series('the-salt-mine-books') $$),
  '23514:not_found', 'nor delete it');

-- Our moderators read series rows, so a reported series can be judged (rule 6).
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is((select count(*)::integer from public.story_series), 1,
  'allowed: story_series_select_moderators: our moderators read every series');

-- 4. Readers: the adult sees both books in order, the reader of 15 never sees the 16+ book.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(jsonb_array_length(public.public_series('the-salt-mine-books') -> 'books'), 2,
  'an adult reader sees both books on the series page');
select is(public.public_series('the-salt-mine-books') -> 'writer' ->> 'handle', 'adult_writer',
  'the page names the writer by handle');
select is(public.story_series_line('the-girl-who-fixed-radios-seed02') ->> 'bookNumber', '2',
  'the second book''s story page says Book 2');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select is(jsonb_array_length(public.public_series('the-salt-mine-books') -> 'books'), 1,
  'a reader of 15 sees only the 13+ or younger book');
select is(public.story_series_line('the-girl-who-fixed-radios-seed02'), null,
  'and no series line for the 16+ book');

-- 5. Reporting: a reader who can see the series can report it.
-- reportable_item_owner() is internal (report_item() calls it), so it runs as postgres with the
-- reader's claims.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select set_config('role', 'postgres', true);
select is((select owner_user_id::text from public.reportable_item_owner('story_series',
    (select id::text from public.story_series where slug = 'the-salt-mine-books'))),
  '00000000-0000-4000-8000-000000000001', 'a series is reportable, owned by its writer');

-- 6. The writer moves and removes books and hides the page.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.move_series_book('the-salt-mine-books', '00000000-0000-4000-9000-000000000002', 'earlier');
select is((public.series_atlas('the-salt-mine-books') -> 'books' -> 0 ->> 'slug'), 'the-girl-who-fixed-radios-seed02',
  'Earlier moves a book up the order');
select public.set_series_on_reader_page('the-salt-mine-books', false);
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.public_series('the-salt-mine-books') ->> 'outcome', 'not_found',
  'a series kept off the reader page is not found');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.set_series_on_reader_page('the-salt-mine-books', true);
select public.remove_series_story('the-salt-mine-books', '00000000-0000-4000-9000-000000000002');
select is(jsonb_array_length(public.series_atlas('the-salt-mine-books') -> 'books'), 1,
  'a book leaves the series and the story stays');
select is((select count(*)::integer from public.stories where id = '00000000-0000-4000-9000-000000000002' and deleted_at is null), 1,
  'the story that left is untouched');

-- 7. Premium closed: a free writer can't make a series or add a book, but keeps and renames theirs.
select pg_temp.as_postgres();
update public.settings set value = 'false'::jsonb where key = 'premium_open_to_all';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.refusal($$ select public.add_series_story('the-salt-mine-books', '00000000-0000-4000-9000-000000000002') $$),
  '42501:premium', 'once premium closes a free writer can''t add a book');
select is(pg_temp.refusal($$ select public.create_series('New', array['00000000-0000-4000-9000-000000000002'::uuid]) $$),
  '42501:premium', 'nor make a series');
select public.rename_series('the-salt-mine-books', 'The Salt Mine');
select is(public.series_atlas('the-salt-mine-books') -> 'series' ->> 'name', 'The Salt Mine',
  'the series stays and can still be renamed');

select * from finish();
rollback;
