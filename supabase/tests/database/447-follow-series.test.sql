-- Database tests for following a series and what readers see of it (PREMIUM-2d; Robert,
-- 30 Nov 2026; CLAUDE.md rule 1).
-- What it proves:
-- - a reader follows and unfollows a series (allowed); signed out they can't (denied); a series
--   kept off the reader page can't be followed and has no follow state;
-- - follows_series: a reader reads only their own rows (allowed and denied);
-- - a book joining the series tells its followers ('series_new_book'), but only those its rating
--   suits: a 16+ book tells teen_17 and not kid_14_ok (rule 18);
-- - series followers hear about new chapters (new_chapter_audience());
-- - the reader's Atlas names the series ("From the series"), the series page gives each book's
--   first chapter and the series characters in every book;
-- - follows_series is in the data copy and is deleted with the account.
-- Personas: adult_writer (…01, seed stories …9000-…01 and …02), teen_17 (…02), kid_14_ok (…03).
-- Rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(22);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);
$$;
create function pg_temp.as_postgres() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
-- The SQLSTATE a statement raises, or null.
create function pg_temp.refusal(statement text) returns text language plpgsql as $$
begin
  execute statement;
  return null;
exception when others then
  return sqlstate;
end;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- Setup: both seed stories get a published chapter; book 2 is 16+. Book 1 alone is the series
-- at first, its characters are public, and Mara Rus is a series character made in book 1.
-- Minors are members once the invited-adults test ends; the rules for them are what this proves.
update public.feature_flags set is_enabled = false where key in ('adults_only', 'parental_consent');
update public.stories set first_published_at = now()
where id in ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-9000-000000000002');
update public.stories set rating = '16_plus' where id = '00000000-0000-4000-9000-000000000002';
insert into public.chapters (story_id, user_id, code, position, status, published_title, published_body)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'fsr447aa', 90,
        'published', 'One', 'Synthetic text.'),
       ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'fsr447bb', 90,
        'published', 'Two', 'Synthetic text.');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.story_plan('statia-meteo-seed01');
select public.story_plan('the-girl-who-fixed-radios-seed02');
select public.create_series('Salt books 447', array['00000000-0000-4000-9000-000000000001'::uuid]);
select pg_temp.as_postgres();
update public.story_plans set public_areas = array['characters']
where story_id = '00000000-0000-4000-9000-000000000001';
insert into public.story_characters (id, story_id, user_id, name, role, series_id)
select '00000000-0000-4000-9447-000000000001', '00000000-0000-4000-9000-000000000001',
       '00000000-0000-4000-8000-000000000001', 'Mara Rus', 'protagonist', series.id
from public.story_series as series where series.slug = 'salt-books-447';

-- 1. Following.
select pg_temp.sign_out();
select is(pg_temp.refusal($$ select public.follow_series('salt-books-447', true) $$), '42501',
  'denied: signed out, nobody can follow a series');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.follow_series('salt-books-447', true) ->> 'following', 'true',
  'a reader follows a series');
select is(public.follow_series('salt-books-447', true) ->> 'following', 'true',
  'following twice changes nothing');
select is(public.series_follow_state('salt-books-447'), true, 'the button shows Following');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select is(public.follow_series('salt-books-447', true) ->> 'following', 'true',
  'a reader of 14 follows an all-ages series');

-- 2. follows_series: own rows only.
select is((select count(*)::integer from public.follows_series), 1,
  'allowed: follows_series_select_own: a reader reads their own follow');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*)::integer from public.follows_series), 0,
  'denied: follows_series_select_own: the writer can''t read who follows');

-- 3. A 16+ book joins: teen_17 hears about it, kid_14_ok doesn't (rule 18).
select public.add_series_story('salt-books-447', '00000000-0000-4000-9000-000000000002');
select pg_temp.as_postgres();
select is((select count(*)::integer from public.notifications
           where kind = 'series_new_book' and user_id = '00000000-0000-4000-8000-000000000002'
             and story_id = '00000000-0000-4000-9000-000000000002'), 1,
  'a follower hears when a book joins the series');
select is((select count(*)::integer from public.notifications
           where kind = 'series_new_book' and user_id = '00000000-0000-4000-8000-000000000003'), 0,
  'a follower too young for the book hears nothing about it');
select is(public.notification_category('series_new_book'), 'stories',
  'the notice is filed under Stories');

-- 4. New chapters reach the series' followers, by age.
select ok('00000000-0000-4000-8000-000000000003'::uuid in
            (select public.new_chapter_audience('00000000-0000-4000-9000-000000000001')),
  'a series follower hears about a new chapter of a book');
select ok('00000000-0000-4000-8000-000000000003'::uuid not in
            (select public.new_chapter_audience('00000000-0000-4000-9000-000000000002')),
  'but not of a book above their age');

-- 5. What readers see: "From the series", first chapters, in every book.
insert into public.story_series_item_uses (series_id, story_id, user_id, item_kind, item_id)
select series.id, '00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001',
       'character', '00000000-0000-4000-9447-000000000001'
from public.story_series as series where series.slug = 'salt-books-447';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.get_public_story_plan('statia-meteo-seed01') -> 'series' ->> 'name',
  'Salt books 447', 'the reader''s Atlas names the book''s series');
select is(public.public_series('salt-books-447') -> 'books' -> 0 ->> 'firstChapterCode', 'fsr447aa',
  'the series page gives each book''s first chapter');
select is(public.public_series('salt-books-447') -> 'inEveryBook' -> 'characters' -> 0 ->> 'name',
  'Mara Rus', 'In every book lists a series character both books use');
select is(public.public_series('salt-books-447') -> 'inEveryBook' ->> 'atlasStorySlug',
  'statia-meteo-seed01', 'See the cast and places opens a book whose characters are public');

-- 6. Unfollowing.
select is(public.follow_series('salt-books-447', false) ->> 'following', 'false',
  'a reader stops following');
select is((select count(*)::integer from public.follows_series), 0, 'and the row is gone');

-- 7. A series kept off the reader page.
select pg_temp.as_postgres();
update public.story_series set shows_on_reader_page = false where slug = 'salt-books-447';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.refusal($$ select public.follow_series('salt-books-447', true) $$), 'P0002',
  'a series kept off the reader page can''t be followed');
select is(public.series_follow_state('salt-books-447'), null, 'and has no follow state');

-- 8. The data copy and account deletion know the table.
select pg_temp.as_postgres();
select ok(exists (select 1 from public.data_export_tables() as tables where tables.table_name = 'follows_series'),
  'follows_series is in the data copy');
select ok(exists (select 1 from public.account_deletion_rules() as rules where rules.table_name = 'follows_series'),
  'follows_series is deleted with the account');

select * from finish();
rollback;
