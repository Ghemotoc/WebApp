-- Database tests: a classic's author may have no year of death (story LIVING-1; Robert's
-- decision card, 16 Dec 2026, 19:44 UTC: every fully official national anthem goes on the
-- platform, and a modern anthem credits its real lyricist, who may be alive or unknown).
-- Migration living1_classic_authors_without_death_year.
-- What it proves:
-- - classic_authors.died_year takes null, and the year check still refuses an impossible year;
-- - the loader's insert (scripts/classics/load-classic.sql, Step 2) saves "author_died": null;
-- - admin_add_classic_author() (allowed for an admin, denied for a member) adds an author with
--   no year, finds them again by name, and keeps one name to one year with "no year" as a value
--   of its own: neither a year for a no-year name nor no year for a dated name gets through;
-- - classic_free_markets() can't say (null) for Romania, the EU and the UK without the author's
--   year, and still answers the US from the first publication.
-- Personas: admin (…09) and adult_writer (…01). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(10);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
-- The SQLSTATE and hint a statement raises, or null when it runs.
create function pg_temp.refusal(statement text) returns text language plpgsql as $$
declare
  raised_state text;
  raised_hint text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics raised_state = returned_sqlstate, raised_hint = pg_exception_hint;
  return raised_state || ' ' || coalesce(raised_hint, '');
end;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;
create temporary table added (label text, author_id uuid);
grant all on added to authenticated;

/* ---------- 1. The column ---------- */

select col_is_null('public', 'classic_authors', 'died_year', 'an author''s year of death may be empty');
-- The loader's own insert, with the pack's "author_died": null.
insert into public.classic_authors (name, died_year)
select '{"author": "Lyricist Living 535", "author_died": null}'::jsonb ->> 'author',
       ('{"author": "Lyricist Living 535", "author_died": null}'::jsonb ->> 'author_died')::integer
on conflict (name) do nothing;
select is((select died_year from public.classic_authors where name = 'Lyricist Living 535'), null,
  'the loader saves an author whose "author_died" is null with no year');
select throws_ok($$ insert into public.classic_authors (name, died_year) values ('Not Born 535', 2200) $$,
  '23514', null, 'a year that is given still has to be possible');

/* ---------- 2. Staff add an author with no year ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
insert into added select 'unknown', public.admin_add_classic_author('Unknown lyricist 535', null);
select is((select died_year from public.classic_authors where id = (select author_id from added where label = 'unknown')),
  null, 'allowed: an admin adds an author with no year of death');
select is(public.admin_add_classic_author('unknown LYRICIST 535', null),
  (select author_id from added where label = 'unknown'),
  'the same name with no year is the same author');
select is(pg_temp.refusal($$ select public.admin_add_classic_author('Unknown lyricist 535', 1901) $$),
  '23514 author_died_year_differs', 'a year for a name listed with no year is refused');
insert into added select 'dated', public.admin_add_classic_author('Dated Author 535', 1901);
select is(pg_temp.refusal($$ select public.admin_add_classic_author('Dated Author 535', null) $$),
  '23514 author_died_year_differs', 'no year for a name listed with a year is refused');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(left(pg_temp.refusal($$ select public.admin_add_classic_author('Member Author 535', null) $$), 5),
  '42501', 'denied: a member can''t add an author');

/* ---------- 3. The public-domain answer ---------- */

select is(public.classic_free_markets(null, null, 1920, date '2026-12-16') - 'US',
  '{"RO": null, "EU": null, "UK": null}'::jsonb,
  'without the author''s year, Romania, the EU and the UK can''t be answered');
select is(public.classic_free_markets(null, null, 1920, date '2026-12-16') -> 'US', 'true'::jsonb,
  'the US still answers from the first publication');

select * from finish();
rollback;
