-- Database tests for Download the Atlas (PREMIUM-3; Robert, 30 Nov 2026; CLAUDE.md rule 1).
-- What it proves:
-- - the writer reads their own story's Atlas rows for the PDF (allowed), without user IDs;
-- - "Whole series" gives every book of the series in the writer's order; "This book" gives one;
-- - another writer gets not_found for someone's story (denied), a visitor can't call it at all,
--   and nobody calls the internal row reader directly;
-- - once premium closes, a free writer is refused with the hint premium (board E44), and a premium
--   writer isn't.
-- Personas: adult_writer (…01, seed stories …9000-…01 and …02), teen_17 (…02).
-- Rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(11);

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

-- Setup: adult_writer gives the first story a character, then puts both stories in a series with
-- the second book first.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.story_plan('statia-meteo-seed01');
select public.create_story_character('statia-meteo-seed01', 'Mara Rus', 'protagonist');
select public.create_series('Salt Mine',
  array['00000000-0000-4000-9000-000000000002'::uuid, '00000000-0000-4000-9000-000000000001'::uuid]);

-- 1. The writer's own story (allowed).
select is(public.atlas_download('statia-meteo-seed01', false) ->> 'outcome', 'ok',
  'a writer downloads their own story''s Atlas');
select is(jsonb_array_length(public.atlas_download('statia-meteo-seed01', false) -> 'books'), 1,
  '"This book" gives one book');
select is(public.atlas_download('statia-meteo-seed01', false) -> 'books' -> 0 -> 'tables'
    -> 'story_characters' -> 0 ->> 'name', 'Mara Rus', 'with its characters');
select is(public.atlas_download('statia-meteo-seed01', false) -> 'books' -> 0 -> 'tables'
    -> 'story_characters' -> 0 ? 'user_id', false, 'and no user ID in any row');

-- 2. The whole series, in the writer's order.
select is(public.atlas_download('statia-meteo-seed01', true) -> 'series' ->> 'name', 'Salt Mine',
  '"Whole series" names the series');
select is((select string_agg(book ->> 'slug', ',')
    from jsonb_array_elements(public.atlas_download('statia-meteo-seed01', true) -> 'books') as book),
  'the-girl-who-fixed-radios-seed02,statia-meteo-seed01', 'and gives every book in the series'' order');

-- 3. Someone else's story, a visitor, and the internal reader (denied).
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.atlas_download('statia-meteo-seed01', true) ->> 'outcome', 'not_found',
  'another writer can''t download someone''s Atlas');
select is(pg_temp.refusal($$ select public.atlas_download_story_rows('00000000-0000-4000-9000-000000000001') $$),
  '42501', 'nobody reads the Atlas rows directly');
select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
select is(pg_temp.refusal($$ select public.atlas_download('statia-meteo-seed01', false) $$),
  '42501', 'a visitor can''t download an Atlas');

-- 4. Premium closed: a free writer is refused (hint premium), a premium writer isn't.
select pg_temp.as_postgres();
update public.settings set value = 'false'::jsonb where key = 'premium_open_to_all';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.refusal($$ select public.atlas_download('statia-meteo-seed01', false) $$),
  '42501:premium', 'once premium closes a free writer can''t download the Atlas');
-- Payments don't exist yet, so a premium writer is made by answering is_premium_writer() true.
select pg_temp.as_postgres();
create or replace function public.is_premium_writer() returns boolean language sql stable
  set search_path = '' as $$ select true $$;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.atlas_download('statia-meteo-seed01', false) ->> 'outcome', 'ok',
  'a premium writer still downloads it');

select * from finish();
rollback;
