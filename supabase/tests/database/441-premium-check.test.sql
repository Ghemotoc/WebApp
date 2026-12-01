-- Database tests for the one premium check and the free limits (PREMIUM-1; Robert, 30 Nov 2026;
-- CLAUDE.md rule 1).
-- What it proves:
-- - can_use_premium() answers every feature on the list, refuses a feature that isn't, and is
--   false for a visitor; my_premium() says premium is open to all and names the free limits;
-- - while premium_open_to_all is on, no free limit applies: a sixth character, a 31st Story world
--   entry, an 11th idea, a fourth group and a fourth act all save;
-- - once premium closes, a free writer at a limit is refused with hint free_limit and a message
--   naming the limit (denied), and a premium writer isn't (allowed);
-- - nothing made before a limit is lost: a free writer with 8 characters still reads and edits
--   all 8 once premium closes;
-- - ads don't change: is_premium_reader() stays false while premium is open to all.
-- Personas: adult_writer (…01, owns the seed story …9000-…01). Rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(23);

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
-- The message a statement raises, or null.
create function pg_temp.message_of(statement text) returns text language plpgsql as $$
begin
  execute statement;
  return null;
exception when others then
  return sqlerrm;
end;
$$;
create function pg_temp.slug() returns text language sql as $$
  select slug from public.stories where id = '00000000-0000-4000-9000-000000000001';
$$;
create function pg_temp.world_section() returns uuid language sql as $$
  select id from public.story_bible_sections
  where preset = 'world' and story_id = '00000000-0000-4000-9000-000000000001';
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- The seed story's plan, made the way the Atlas makes it, so its sections and acts exist.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.story_plan(pg_temp.slug());

/* ---------- 1. The check ---------- */

select is(public.can_use_premium('atlas_series'), true, 'premium is open to all: a writer may use a series');
select is(public.can_use_premium('story_stats_deep'), true, 'and the deeper story stats');
select is(pg_temp.refusal($$ select public.can_use_premium('no_ads') $$), '22023',
  'a feature not on the list is refused');
select is((public.my_premium() ->> 'openToAll')::boolean, true, 'my_premium says premium is open to all');
select is((public.my_premium() -> 'freeLimits' ->> 'characters')::integer, 5, 'and names the free limits');
select is((public.my_premium() -> 'features' ->> 'atlas_pdf')::boolean, true, 'and what the writer may use');
-- is_premium_reader() is internal, so it is asked as the database owner on the writer's behalf.
select pg_temp.as_postgres();
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-8000-000000000001"}', true);
select is(public.is_premium_reader(), false, 'ads don''t change: nobody is a premium reader');
select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
select is(pg_temp.refusal($$ select public.can_use_premium('atlas_pdf') $$), '42501',
  'a visitor can''t ask');

/* ---------- 2. Open to all: no free limit applies ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.create_story_character(pg_temp.slug(), 'Character ' || number, 'supporting')
from generate_series(1, 8) as number;
select is((select count(*)::integer from public.story_characters
           where story_id = '00000000-0000-4000-9000-000000000001'), 8,
  'while premium is open to all, a writer adds more than 5 characters');
select public.create_bible_entry(pg_temp.world_section(), 'Place ' || number) from generate_series(1, 31) as number;
select is((select count(*)::integer from public.story_bible_entries
           where story_id = '00000000-0000-4000-9000-000000000001') >= 31, true,
  'and more than 30 Story world entries');
select public.add_story_idea(pg_temp.slug(), 'idea', 'Idea ' || number) from generate_series(1, 11) as number;
select is((select count(*)::integer from public.story_ideas
           where story_id = '00000000-0000-4000-9000-000000000001') >= 11, true, 'and more than 10 ideas');
select public.add_character_detail(pg_temp.slug(), 'Detail ' || number, null, 'Group ' || number)
from generate_series(1, 4) as number;
select is((select count(distinct own_group)::integer from public.story_character_fields
           where story_id = '00000000-0000-4000-9000-000000000001') >= 4, true, 'and more than 3 groups');
select public.add_plan_act(pg_temp.slug(), 'Extra ' || number) from generate_series(1, 4) as number;
select is((select count(*)::integer from public.story_plan_acts
           where story_id = '00000000-0000-4000-9000-000000000001') > 3, true, 'and more than 3 acts');

/* ---------- 3. Premium closed: free writers stop at the limit (denied) ---------- */

select pg_temp.as_postgres();
update public.settings set value = 'false'::jsonb where key = 'premium_open_to_all';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');

select is(public.can_use_premium('atlas_unlimited'), false, 'once premium closes, a free writer has no premium');
select is(pg_temp.refusal($$ select public.create_story_character(pg_temp.slug(), 'Ninth', 'supporting') $$),
  '23514:free_limit', 'a free writer with 8 characters can''t add a ninth');
select is(pg_temp.message_of($$ select public.create_story_character(pg_temp.slug(), 'Ninth', 'supporting') $$),
  'The free plan keeps 5 characters per story. Premium has no limit.', 'and the message names the limit');
select is(pg_temp.refusal($$ select public.create_bible_entry(pg_temp.world_section(), 'One more place') $$),
  '23514:free_limit', 'nor a Story world entry past 30');
select is(pg_temp.refusal($$ select public.add_story_idea(pg_temp.slug(), 'idea', 'One more') $$),
  '23514:free_limit', 'nor an idea past 10');
select is(pg_temp.refusal($$ select public.add_character_detail(pg_temp.slug(), 'Another', null, 'New group') $$),
  '23514:free_limit', 'nor a group past 3');
select is(pg_temp.refusal($$ select public.add_plan_act(pg_temp.slug(), 'One more act') $$),
  '23514:free_limit', 'nor an act past 3');

/* ---------- 4. Nothing made before is lost ---------- */

select is((select count(*)::integer from jsonb_array_elements(public.story_cast(pg_temp.slug()) -> 'characters')), 8,
  'all 8 characters made before are still there');
select is(public.update_story_character(
    (select id from public.story_characters where story_id = '00000000-0000-4000-9000-000000000001'
     and name = 'Character 8'), '{"name": "Character eight"}'::jsonb) ->> 'outcome', 'ok',
  'and the eighth can still be edited');

/* ---------- 5. Premium writers have no limit (allowed) ---------- */

select pg_temp.as_postgres();
create or replace function public.is_premium_writer() returns boolean language sql stable
  security definer set search_path = '' as $$ select auth.uid() is not null $$;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.create_story_character(pg_temp.slug(), 'Ninth', 'supporting') ->> 'outcome', 'ok',
  'a premium writer adds a ninth character with premium closed');

select * from finish();
rollback;
