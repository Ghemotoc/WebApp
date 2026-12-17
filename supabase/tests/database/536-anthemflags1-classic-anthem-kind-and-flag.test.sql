-- Database tests: an anthem's kind and country, and the flag only an official national anthem
-- shows (story ANTHEM-FLAGS-1; Robert, 16 Dec 2026, 19:39 UTC; boards B24 and B24b).
-- Migration anthemflags1_classic_anthem_kind_and_flag.
-- What it proves:
-- - classic_works.anthem_kind takes only national_official, regional, town or historic, and
--   flag_country only a two-capital ISO 3166 code; both stay empty on every other work;
-- - story_classic_author() sends anthem_kind, and anthem_flag only for an official national
--   anthem: a regional anthem with a country still gets no flag, and a work that isn't an anthem
--   gets neither;
-- - a member can't set the anthem fields (classic_works is written only by admin_* functions and
--   the loader).
-- Personas: adult_writer (…01) holds the test classics; moderator (…08) added them. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(11);

-- The SQLSTATE a statement raises, or null when it runs.
create function pg_temp.refusal(statement text) returns text language plpgsql as $$
begin
  execute statement;
  return null;
exception when others then
  return sqlstate;
end;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- Three classics of our own: a national anthem, a regional anthem and an ordinary work. A fresh
-- database has no classics account, so a seed writer holds them here.
insert into public.classic_authors (name, died_year) values ('Anthem Lyricist 536', null);
insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
    completion_status, rating, classic_author_id)
select '00000000-0000-4000-8000-000000000001', slug, title, 'x', 'ro',
    (select id from public.categories where slug = 'fiction'), 'ongoing', 'all_ages',
    (select id from public.classic_authors where name = 'Anthem Lyricist 536')
from (values ('anthem-536-national', 'National anthem 536'),
             ('anthem-536-regional', 'Regional anthem 536'),
             ('anthem-536-ordinary', 'Ordinary poem 536')) as wanted (slug, title);
insert into public.classic_works (story_id, kind, original_language, source_title, source_url,
    added_by_user_id, anthem_kind, flag_country)
select stories.id, 'short_story', 'ro', 'A source edition', 'https://example.org/source',
    '00000000-0000-4000-8000-000000000008',
    case stories.slug when 'anthem-536-national' then 'national_official'
                      when 'anthem-536-regional' then 'regional' end,
    case when stories.slug <> 'anthem-536-ordinary' then 'RO' end
from public.stories where stories.slug like 'anthem-536-%';

/* ---------- 1. The columns and their checks ---------- */

select has_column('public', 'classic_works', 'anthem_kind', 'a classic records its anthem kind');
select has_column('public', 'classic_works', 'flag_country', 'a classic records its country');
select is(pg_temp.refusal($$ update public.classic_works set anthem_kind = 'football'
    where story_id = (select id from public.stories where slug = 'anthem-536-ordinary') $$),
  '23514', 'an anthem kind outside the four is refused');
select is(pg_temp.refusal($$ update public.classic_works set flag_country = 'Romania'
    where story_id = (select id from public.stories where slug = 'anthem-536-ordinary') $$),
  '23514', 'a country that isn''t a two-capital ISO code is refused');

/* ---------- 2. story_classic_author() ---------- */

select is(public.story_classic_author((select id from public.stories where slug = 'anthem-536-national')) ->> 'anthem_flag',
  'RO', 'an official national anthem carries its flag');
select is(public.story_classic_author((select id from public.stories where slug = 'anthem-536-national')) ->> 'anthem_kind',
  'national_official', 'and says it is an official national anthem');
select is(public.story_classic_author((select id from public.stories where slug = 'anthem-536-regional')) ->> 'anthem_flag',
  null, 'a regional anthem gets no flag, even with a country (B24b)');
select is(public.story_classic_author((select id from public.stories where slug = 'anthem-536-regional')) ->> 'anthem_kind',
  'regional', 'a regional anthem says its kind');
select is(public.story_classic_author((select id from public.stories where slug = 'anthem-536-ordinary')) -> 'anthem_kind',
  'null'::jsonb, 'a work that isn''t an anthem has no anthem kind');

/* ---------- 3. Who may set them ---------- */

select set_config('role', 'authenticated', true),
       set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
select pg_temp.refusal($$ update public.classic_works set anthem_kind = 'national_official', flag_country = 'FR'
    where story_id = (select id from public.stories where slug = 'anthem-536-regional') $$);
reset role;
select is((select anthem_kind from public.classic_works
           where story_id = (select id from public.stories where slug = 'anthem-536-regional')),
  'regional', 'denied: the story''s own member can''t make an anthem official');
select is((select flag_country from public.classic_works
           where story_id = (select id from public.stories where slug = 'anthem-536-regional')),
  'RO', 'denied: nor change its country');

select * from finish();
rollback;
