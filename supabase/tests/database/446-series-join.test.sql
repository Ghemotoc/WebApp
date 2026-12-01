-- Database tests for "What the book brings" when a book joins a series (PREMIUM-2c; Robert,
-- 30 Nov 2026; board E41; CLAUDE.md rule 1).
-- What it proves:
-- - series_join_choices pairs a book's character and Story world entry with the series ones of
--   the same name (case and spaces ignored) and lists the book's other items (allowed);
-- - another account, and a book outside the series, get not_found; signed out can't call it
--   (denied);
-- - Merge into one keeps the series lines and takes only the lines the writer picked from the
--   book; the book then uses the series character, and its relationships name it;
-- - Use the series one here keeps the book's notes as an idea; Keep both renames the book's one;
-- - Move into the series moves the other items picked; Keep in the book leaves them;
-- - a pair that isn't one, an item of another book and an unknown choice are refused, and a
--   refusal changes nothing;
-- - once premium closes, a free writer can still Keep both but can't move or merge.
-- Personas: adult_writer (…01, seed stories …9000-…01 and …02), teen_17 (…02). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(24);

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
-- The names of a book's characters, as the writer's Characters page lists them.
create function pg_temp.cast_names(story_slug text) returns text language sql as $$
  select coalesce(string_agg(item ->> 'name', ',' order by item ->> 'name'), '')
  from jsonb_array_elements(public.story_cast(story_slug) -> 'characters') as item;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

create temporary table named (label text primary key, id uuid);
grant all on named to authenticated;

-- Setup: book 1 brings Mara and the salt lake into a new series; book 2 joins with its own Mara,
-- its own salt lake, Ana, a relationship between its Mara and Ana, and an idea.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.story_plan('statia-meteo-seed01');
select public.story_plan('the-girl-who-fixed-radios-seed02');
select public.create_series('The Salt Mine books', array['00000000-0000-4000-9000-000000000001'::uuid,
  '00000000-0000-4000-9000-000000000002'::uuid]);
insert into named select 'series', id from public.story_series where name = 'The Salt Mine books';
insert into named select 'mara', (public.create_story_character('statia-meteo-seed01', 'Mara', 'protagonist') ->> 'id')::uuid;
insert into named select 'mara2', (public.create_story_character('the-girl-who-fixed-radios-seed02', ' mara ', 'supporting') ->> 'id')::uuid;
insert into named select 'ana', (public.create_story_character('the-girl-who-fixed-radios-seed02', 'Ana', 'minor') ->> 'id')::uuid;
insert into named select 'idea', (public.add_story_idea('the-girl-who-fixed-radios-seed02', 'idea', 'Ana learns to swim.') ->> 'id')::uuid;
select public.add_character_relationship((select id from named where label = 'mara2'),
  (select id from named where label = 'ana'), 'parent_of', null, null);
select public.move_plan_item_to_series('character', (select id from named where label = 'mara'));
select pg_temp.as_postgres();
insert into named select 'world1', id from public.story_bible_sections
where story_id = '00000000-0000-4000-9000-000000000001' order by position limit 1;
insert into named select 'world2', id from public.story_bible_sections
where story_id = '00000000-0000-4000-9000-000000000002' order by position limit 1;
update public.story_characters set sheet = '{"summary": "14, sings alto", "age": "14"}'
where id = (select id from named where label = 'mara');
update public.story_characters set sheet = '{"summary": "Lifeguard", "age": "15", "voice": "low"}'
where id = (select id from named where label = 'mara2');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
insert into named select 'lake', (public.create_bible_entry((select id from named where label = 'world1'), 'The salt lake') ->> 'id')::uuid;
insert into named select 'lake2', (public.create_bible_entry((select id from named where label = 'world2'), 'the salt lake') ->> 'id')::uuid;
select public.move_plan_item_to_series('entry', (select id from named where label = 'lake'));

-- 1. What the book brings.
select is(public.series_join_choices('the-salt-mine-books', 'the-girl-who-fixed-radios-seed02') ->> 'outcome', 'ok',
  'allowed: the writer reads what their book brings to their series');
select is(public.series_join_choices('the-salt-mine-books', 'the-girl-who-fixed-radios-seed02') #>> '{book,number}', '2',
  'the book''s number in the series comes with it');
select is((select string_agg((pair ->> 'kind') || ':' || (pair #>> '{book_item,name}') || '=' || (pair #>> '{series_item,name}'), ',')
           from jsonb_array_elements(public.series_join_choices('the-salt-mine-books', 'the-girl-who-fixed-radios-seed02') -> 'same_name') as pair),
  'character:mara=Mara,entry:the salt lake=The salt lake',
  'same-name characters and entries are paired, case and spaces ignored, characters first');
select is((select string_agg((item ->> 'kind') || ':' || (item ->> 'name'), ',')
           from jsonb_array_elements(public.series_join_choices('the-salt-mine-books', 'the-girl-who-fixed-radios-seed02') -> 'others') as item),
  'character:Ana,idea:Ana learns to swim.',
  'the other items leave out the paired ones: characters, then entries, then ideas');

-- 2. Who can read it.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.series_join_choices('the-salt-mine-books', 'the-girl-who-fixed-radios-seed02') ->> 'outcome', 'not_found',
  'denied: another account learns nothing about someone''s series');
select is(public.apply_series_join('the-salt-mine-books', 'the-girl-who-fixed-radios-seed02',
    jsonb_build_object('items', jsonb_build_array(jsonb_build_object('kind', 'character',
      'id', (select id from named where label = 'ana'), 'choice', 'move')))) ->> 'outcome', 'not_found',
  'denied: another account can''t move a writer''s items into their series');
select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);
select is(pg_temp.refusal($$ select public.series_join_choices('the-salt-mine-books', 'the-girl-who-fixed-radios-seed02') $$),
  '42501', 'denied: signed out can''t call it');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.series_join_choices('the-salt-mine-books', 'some-other-book') ->> 'outcome', 'not_found',
  'a book outside the series gets not_found');

-- 3. Refusals change nothing.
select is(pg_temp.refusal(format($$ select public.apply_series_join('the-salt-mine-books', 'the-girl-who-fixed-radios-seed02',
    '{"same_name": [{"kind": "character", "book_id": "%s", "series_id": "%s", "choice": "merge"}]}') $$,
    (select id from named where label = 'ana'), (select id from named where label = 'mara'))),
  '23514:not_a_pair', 'a character of the book only pairs with a series character of the same name');
select is(pg_temp.refusal(format($$ select public.apply_series_join('the-salt-mine-books', 'the-girl-who-fixed-radios-seed02',
    '{"same_name": [{"kind": "character", "book_id": "%s", "series_id": "%s", "choice": "swap"}]}') $$,
    (select id from named where label = 'mara2'), (select id from named where label = 'mara'))),
  '23514:unknown_choice', 'an unknown choice is refused');
select is(pg_temp.refusal(format($$ select public.apply_series_join('the-salt-mine-books', 'the-girl-who-fixed-radios-seed02',
    '{"items": [{"kind": "character", "id": "%s", "choice": "move"}, {"kind": "character", "id": "%s", "choice": "move"}]}') $$,
    (select id from named where label = 'ana'), (select id from named where label = 'mara'))),
  '23514:not_this_book', 'an item of another book can''t be moved from this one');
select is((select series_id from public.story_characters where id = (select id from named where label = 'ana')), null,
  'the refused join moved nothing');

-- 4. Once premium closes, Keep both still works; moving does not.
select pg_temp.as_postgres();
update public.settings set value = 'false'::jsonb where key = 'premium_open_to_all';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.refusal(format($$ select public.apply_series_join('the-salt-mine-books', 'the-girl-who-fixed-radios-seed02',
    '{"items": [{"kind": "character", "id": "%s", "choice": "move"}]}') $$, (select id from named where label = 'ana'))),
  '42501:premium', 'once premium closes a free writer can''t move items into the series');
select is(public.apply_series_join('the-salt-mine-books', 'the-girl-who-fixed-radios-seed02',
    jsonb_build_object('same_name', jsonb_build_array(jsonb_build_object('kind', 'entry',
      'book_id', (select id from named where label = 'lake2'), 'series_id', (select id from named where label = 'lake'),
      'choice', 'keep_both', 'new_name', 'the salt lake (book 2)')))) ->> 'outcome', 'ok',
  'a free writer can still Keep both');
select is((select title from public.story_bible_entries where id = (select id from named where label = 'lake2')),
  'the salt lake (book 2)', 'Keep both renames the book''s one and keeps it in the book');
select pg_temp.as_postgres();
update public.settings set value = 'true'::jsonb where key = 'premium_open_to_all';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');

-- 5. Merge, use the series one, move and keep, all at once.
insert into named select 'lake3', (public.create_bible_entry((select id from named where label = 'world2'), 'The Salt Lake') ->> 'id')::uuid;
select pg_temp.as_postgres();
update public.story_bible_entries set body = 'Warm in August.' where id = (select id from named where label = 'lake3');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.apply_series_join('the-salt-mine-books', 'the-girl-who-fixed-radios-seed02', jsonb_build_object(
    'same_name', jsonb_build_array(
      jsonb_build_object('kind', 'character', 'book_id', (select id from named where label = 'mara2'),
        'series_id', (select id from named where label = 'mara'), 'choice', 'merge',
        'picks', jsonb_build_object('sheet.age', 'book')),
      jsonb_build_object('kind', 'entry', 'book_id', (select id from named where label = 'lake3'),
        'series_id', (select id from named where label = 'lake'), 'choice', 'use_series',
        'idea_body', 'Notes from The Salt Lake: Warm in August.')),
    'items', jsonb_build_array(
      jsonb_build_object('kind', 'character', 'id', (select id from named where label = 'ana'), 'choice', 'move'),
      jsonb_build_object('kind', 'idea', 'id', (select id from named where label = 'idea'), 'choice', 'keep')))) ->> 'outcome', 'ok',
  'allowed: Add to the series applies every choice');
select is((select sheet from public.story_characters where id = (select id from named where label = 'mara')),
  '{"summary": "14, sings alto", "age": "15", "voice": "low"}'::jsonb,
  'Merge keeps the series lines, takes the picked line from the book and adds the book''s new lines');
select is((select count(*)::integer from public.story_characters where id = (select id from named where label = 'mara2')), 0,
  'the book''s own Mara is gone once merged');
select is(pg_temp.cast_names('the-girl-who-fixed-radios-seed02'), 'Ana,Mara',
  'book 2 lists the series Mara and Ana');
select is((select from_character_id from public.story_character_relationships
           where to_character_id = (select id from named where label = 'ana')),
  (select id from named where label = 'mara'), 'the book''s relationship now names the series Mara');
select ok((select series_id is not null from public.story_characters where id = (select id from named where label = 'ana')),
  'Move into the series moves Ana');
select is((select series_id from public.story_ideas where id = (select id from named where label = 'idea')), null,
  'Keep in the book leaves the idea in the book');
select is((select count(*)::integer from public.story_ideas
           where story_id = '00000000-0000-4000-9000-000000000002' and body = 'Notes from The Salt Lake: Warm in August.'), 1,
  'Use the series one here keeps the book''s notes as an idea');
select is((select count(*)::integer from public.story_series_item_uses
           where story_id = '00000000-0000-4000-9000-000000000002' and item_id = (select id from named where label = 'lake')), 1,
  'the book now uses the series salt lake in place of its own');

select * from finish();
rollback;
