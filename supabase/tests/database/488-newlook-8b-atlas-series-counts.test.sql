-- Database tests for the 8b database part of the website new look (NEWLOOK-8b; boards E34 and
-- E40; CLAUDE.md rule 1).
-- What it proves:
-- - series_atlas() says what the series shares: 2 characters (first names in order), 1
--   relationship, 1 world entry and 1 idea; and on each book how many series characters it shows
--   and how many characters are its own;
-- - a new series shares nothing yet: every count is 0 and no names;
-- - the writer's Atlas search finds a relationship by a name, its custom label or its note,
--   right after characters, titled "Mara & Dobre"; a relationship the book doesn't show is not
--   found there;
-- - another account can't read the series Atlas (not_found) nor call series_shared_json()
--   directly (denied).
-- No table or policy is new: both functions read existing rows as their definer.
-- Personas: adult_writer (…01, seed stories …9000-…01 and …02), teen_17 (…02). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(16);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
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

create temporary table named (label text primary key, id uuid);
grant all on named to authenticated;

-- Setup: adult_writer's two seed books make a series; book 1 has Mara and Dobre (both moved into
-- the series, related by "mentors" with a note), a world entry and an idea in the series; book 2
-- has its own Vlad and uses Mara only.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.story_plan('statia-meteo-seed01');
select public.story_plan('the-girl-who-fixed-radios-seed02');
select public.create_series('Salt Mine 488', array['00000000-0000-4000-9000-000000000001'::uuid,
  '00000000-0000-4000-9000-000000000002'::uuid]);
insert into named select 'mara', (public.create_story_character('statia-meteo-seed01', 'Mara', 'protagonist') ->> 'id')::uuid;
insert into named select 'dobre', (public.create_story_character('statia-meteo-seed01', 'Dobre', 'supporting') ->> 'id')::uuid;
insert into named select 'vlad', (public.create_story_character('the-girl-who-fixed-radios-seed02', 'Vlad', 'antagonist') ->> 'id')::uuid;
insert into named select 'idea', (public.add_story_idea('statia-meteo-seed01', 'idea', 'The mine floods.') ->> 'id')::uuid;
select public.move_plan_item_to_series('character', (select id from named where label = 'mara'));
select public.move_plan_item_to_series('character', (select id from named where label = 'dobre'));
select public.move_plan_item_to_series('idea', (select id from named where label = 'idea'));
select public.add_character_relationship((select id from named where label = 'dobre'),
  (select id from named where label = 'mara'), 'mentors', null, 'Teaches her to read the salt.');
select public.use_series_item('the-girl-who-fixed-radios-seed02', 'character', (select id from named where label = 'mara'));
select pg_temp.as_postgres();
insert into named select 'world', id from public.story_bible_sections
where story_id = '00000000-0000-4000-9000-000000000001' order by position limit 1;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
insert into named select 'lake', (public.create_bible_entry((select id from named where label = 'world'), 'The salt lake') ->> 'id')::uuid;
select public.move_plan_item_to_series('entry', (select id from named where label = 'lake'));
create temporary table atlas as select public.series_atlas('salt-mine-488') as answer;
grant all on atlas to authenticated;

-- 1. "Shared by the series" (board E40).
select is((select answer #> '{shared,characters}' from atlas),
  '{"count": 2, "names": ["Dobre", "Mara"]}'::jsonb, 'the series shares two characters, named in order');
select is((select answer #> '{shared,relationships,count}' from atlas), '1'::jsonb,
  'and their one relationship, counted');
select is((select answer #> '{shared,world}' from atlas),
  '{"count": 1, "names": ["The salt lake"]}'::jsonb, 'and one world entry, named');
select is((select answer #> '{shared,ideas,count}' from atlas), '1'::jsonb, 'and one idea, counted');

-- 2. Each book's characters: "2 series characters, 0 only in this book".
select is((select answer #> '{books,0,seriesCharacterCount}' from atlas), '2'::jsonb,
  'book 1 shows both series characters');
select is((select answer #> '{books,0,ownCharacterCount}' from atlas), '0'::jsonb,
  'and has none of its own');
select is((select answer #> '{books,1,seriesCharacterCount}' from atlas), '1'::jsonb,
  'book 2 shows the one series character it uses');
select is((select answer #> '{books,1,ownCharacterCount}' from atlas), '1'::jsonb,
  'and one of its own');

-- 3. A new series shares nothing yet.
select pg_temp.as_postgres();
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating)
select '00000000-0000-4000-9488-000000000003', '00000000-0000-4000-8000-000000000001', 'lone-book-488',
       'Lone book', 'en', category_id, 'all_ages'
from public.stories where id = '00000000-0000-4000-9000-000000000001';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.create_series('Empty 488', array['00000000-0000-4000-9488-000000000003'::uuid]);
select is(public.series_atlas('empty-488') -> 'shared',
  '{"characters": {"count": 0, "names": []}, "relationships": {"count": 0, "names": []},
    "world": {"count": 0, "names": []}, "ideas": {"count": 0, "names": []}}'::jsonb,
  'a new series shares nothing yet');

-- 4. Relationships in the Atlas search (board E34).
select is(public.search_story('statia-meteo-seed01', 'read the salt') #>> '{results,0,kind}', 'relationship',
  'the search finds a relationship by its note');
select is(public.search_story('statia-meteo-seed01', 'read the salt') #>> '{results,0,title}', 'Dobre & Mara',
  'titled by both names');
select is(public.search_story('statia-meteo-seed01', 'Mara') #>> '{results,1,kind}', 'relationship',
  'right after the character of that name');
select is(jsonb_array_length(public.search_story('the-girl-who-fixed-radios-seed02', 'read the salt') -> 'results'), 0,
  'a book that doesn''t show both characters doesn''t find their relationship');

-- 5. Who may read it.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.series_atlas('salt-mine-488') ->> 'outcome', 'not_found',
  'another account can''t read the series Atlas');
select is(pg_temp.refusal($$ select public.series_shared_json((select id from public.story_series where slug = 'salt-mine-488')) $$),
  '42501', 'nor call series_shared_json() directly');
select is(public.search_story('statia-meteo-seed01', 'read the salt') ->> 'outcome', 'not_found',
  'nor search someone else''s story');

select * from finish();
rollback;
