-- Database tests for one Atlas shared by a series (PREMIUM-2b; Robert, 30 Nov 2026; board E42;
-- CLAUDE.md rule 1).
-- What it proves:
-- - a writer moves a character, a Story world entry and an idea into the series; another book
--   lists the series character only once it uses it ("Add from the series"), and every series
--   idea at once;
-- - a change to a series character made from book 2 shows in book 1 (spec, acceptance);
-- - first appearance and "show from" chapter stay with each book;
-- - a relationship between two series characters belongs to the series and shows in every book
--   that uses both; one with a book's own character stays that book's;
-- - the writer reads their own use rows (allowed); another account reads none and can't move or
--   use someone's items (denied);
-- - once premium closes, a free writer can't add new series items but still edits the old ones;
-- - readers of a book see the series characters it uses;
-- - leaving the series: a book that used a series character keeps a copy, its relationships and
--   chapter plans point to the copy, and its reader page still shows the character; when the
--   character's own book leaves, the next book becomes its home with that book's details;
--   deleting the series leaves the last book with the originals.
-- Personas: adult_writer (…01, seed stories …9000-…01 and …02), teen_17 (…02), adult reader
-- (…07). Rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(44);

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
-- One character of a book's cast, by name.
create function pg_temp.cast_member(story_slug text, wanted_name text) returns jsonb language sql as $$
  select item from jsonb_array_elements(public.story_cast(story_slug) -> 'characters') as item
  where item ->> 'name' = wanted_name;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

create temporary table named (label text primary key, id uuid);
grant all on named to authenticated;

-- Setup: three published books of adult_writer, each with a chapter; the third is new.
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating)
select '00000000-0000-4000-9445-000000000003', '00000000-0000-4000-8000-000000000001', 'third-book-445',
       'Third book', 'en', category_id, 'all_ages'
from public.stories where id = '00000000-0000-4000-9000-000000000001';
update public.stories set first_published_at = now()
where id in ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-9000-000000000002',
             '00000000-0000-4000-9445-000000000003');
insert into public.chapters (story_id, user_id, code, position, status, draft_title, published_title,
                             published_body, first_published_at, last_published_at)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 's445aaaa', 90,
        'published', 'One', 'One', 'Synthetic text.', now(), now()),
       ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 's445bbbb', 90,
        'published', 'Two', 'Two', 'Synthetic text.', now(), now()),
       ('00000000-0000-4000-9445-000000000003', '00000000-0000-4000-8000-000000000001', 's445cccc', 90,
        'published', 'Three', 'Three', 'Synthetic text.', now(), now());

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.story_plan('statia-meteo-seed01');
select public.story_plan('the-girl-who-fixed-radios-seed02');
select public.story_plan('third-book-445');
select public.create_series('The Salt Mine books', array['00000000-0000-4000-9000-000000000001'::uuid,
  '00000000-0000-4000-9000-000000000002'::uuid, '00000000-0000-4000-9445-000000000003'::uuid]);
insert into named select 'mara', (public.create_story_character('statia-meteo-seed01', 'Mara', 'protagonist') ->> 'id')::uuid;
insert into named select 'dobre', (public.create_story_character('statia-meteo-seed01', 'Dobre', 'supporting') ->> 'id')::uuid;
insert into named select 'vlad', (public.create_story_character('the-girl-who-fixed-radios-seed02', 'Vlad', 'antagonist') ->> 'id')::uuid;
insert into named select 'idea', (public.add_story_idea('statia-meteo-seed01', 'idea', 'The mine floods in book 3.') ->> 'id')::uuid;

-- 1. Into the series, and "Add from the series".
select is(public.move_plan_item_to_series('character', (select id from named where label = 'mara')) ->> 'outcome', 'ok',
  'a writer moves a character into the series');
select is(pg_temp.cast_names('the-girl-who-fixed-radios-seed02'), 'Vlad',
  'another book lists a series character only once it uses it');
select is(public.series_items_to_add('the-girl-who-fixed-radios-seed02') #>> '{items,0,name}', 'Mara',
  'Add from the series offers it, with the book it was made in');
select is(public.use_series_item('the-girl-who-fixed-radios-seed02', 'character', (select id from named where label = 'mara')) ->> 'outcome', 'ok',
  'book 2 uses the series character');
select is(pg_temp.cast_names('the-girl-who-fixed-radios-seed02'), 'Mara,Vlad',
  'book 2 now lists it beside its own character');
select is(pg_temp.cast_member('the-girl-who-fixed-radios-seed02', 'Mara') -> 'from_series', 'true'::jsonb,
  'it is marked From the series');
select is(pg_temp.cast_member('the-girl-who-fixed-radios-seed02', 'Vlad') -> 'from_series', 'false'::jsonb,
  'the book''s own character is not');
select is((pg_temp.cast_member('statia-meteo-seed01', 'Mara') ->> 'shared_with')::integer, 2,
  'the character page can say Shared with 2 books');
select is(jsonb_array_length(public.series_items_to_add('the-girl-who-fixed-radios-seed02') -> 'items'), 0,
  'a character the book uses is not offered again');

-- 2. One character, every book; details stay with each book.
select is(public.update_story_character((select id from named where label = 'mara'),
    '{"name": "Mara Rus"}', 'the-girl-who-fixed-radios-seed02') ->> 'outcome', 'ok',
  'the writer renames the series character from book 2');
select is(pg_temp.cast_names('statia-meteo-seed01'), 'Dobre,Mara Rus',
  'the new name shows in book 1 too');
select is(public.update_story_character((select id from named where label = 'mara'),
    '{"first_appearance": "s445bbbb"}', 'the-girl-who-fixed-radios-seed02') ->> 'outcome', 'ok',
  'book 2 sets its own first appearance');
select is(pg_temp.cast_member('the-girl-who-fixed-radios-seed02', 'Mara Rus') ->> 'first_appearance', 's445bbbb',
  'book 2 shows its own chapter');
select is(pg_temp.cast_member('statia-meteo-seed01', 'Mara Rus') ->> 'first_appearance', null,
  'book 1 keeps its own, unset');
select is(pg_temp.refusal($$ select public.update_story_character((select id from named where label = 'mara'),
    '{"first_appearance": "s445aaaa"}', 'the-girl-who-fixed-radios-seed02') $$),
  '23514:unknown_chapter', 'a book''s first appearance is one of its own chapters');
select is(public.set_character_map_position((select id from named where label = 'mara'), 40, 50,
    'the-girl-who-fixed-radios-seed02') ->> 'outcome', 'ok', 'book 2 places the card on its own map');
select is(pg_temp.cast_member('statia-meteo-seed01', 'Mara Rus') ->> 'map_x', null,
  'book 1''s map is untouched');

-- 3. Relationships.
select is(public.add_character_relationship((select id from named where label = 'mara'),
    (select id from named where label = 'vlad'), 'enemy_of', null, '') ->> 'outcome', 'ok',
  'a series character and a book''s own one can be related in that book');
select is(jsonb_array_length(public.story_cast('statia-meteo-seed01') -> 'relationships'), 0,
  'that relationship stays with book 2');
select is(public.move_plan_item_to_series('character', (select id from named where label = 'dobre')) ->> 'outcome', 'ok',
  'a second character joins the series');
select is(public.add_character_relationship((select id from named where label = 'dobre'),
    (select id from named where label = 'mara'), 'mentors', null, '') ->> 'outcome', 'ok',
  'two series characters are related');
select is((select series_id is not null from public.story_character_relationships where kind = 'mentors'), true,
  'their relationship belongs to the series');
select is(jsonb_array_length(public.story_cast('the-girl-who-fixed-radios-seed02') -> 'relationships'), 1,
  'book 2 doesn''t show it while it doesn''t use both characters');
select public.use_series_item('the-girl-who-fixed-radios-seed02', 'character', (select id from named where label = 'dobre'));
select is(jsonb_array_length(public.story_cast('the-girl-who-fixed-radios-seed02') -> 'relationships'), 2,
  'and shows it once it does');

-- 4. Ideas and Story world entries.
select is(public.move_plan_item_to_series('idea', (select id from named where label = 'idea')) ->> 'outcome', 'ok',
  'an idea joins the series');
select is(public.story_ideas('third-book-445') #>> '{items,0,body}', 'The mine floods in book 3.',
  'a series idea shows in every book');
select pg_temp.as_postgres();
insert into named select 'world', id from public.story_bible_sections
where story_id = '00000000-0000-4000-9000-000000000001' order by position limit 1;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
insert into named select 'lake', (public.create_bible_entry((select id from named where label = 'world'), 'The salt lake') ->> 'id')::uuid;
select public.move_plan_item_to_series('entry', (select id from named where label = 'lake'));
select public.use_series_item('the-girl-who-fixed-radios-seed02', 'entry', (select id from named where label = 'lake'));
select ok((public.story_bible('the-girl-who-fixed-radios-seed02') -> 'sections') @>
    jsonb_build_array(jsonb_build_object('id', public.story_bible('the-girl-who-fixed-radios-seed02') #>> '{entries,0,section_id}')),
  'a series entry files under one of book 2''s sections');

-- 5. Who reads and changes what (RLS and the functions' own checks).
select is((select count(*)::integer from public.story_series_item_uses), 3,
  'allowed: story_series_item_uses_select_own: the writer reads which series items their books use');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is((select count(*)::integer from public.story_series_item_uses), 0,
  'denied: story_series_item_uses_select_own: nobody else reads them');
select is(public.move_plan_item_to_series('character', (select id from named where label = 'vlad')) ->> 'outcome', 'not_found',
  'another account can''t move someone''s character into a series');
select is(public.use_series_item('the-girl-who-fixed-radios-seed02', 'character', (select id from named where label = 'mara')) ->> 'outcome', 'not_found',
  'nor use someone''s series character');

-- 6. Premium closed: no new series items, old ones still editable.
select pg_temp.as_postgres();
update public.settings set value = 'false'::jsonb where key = 'premium_open_to_all';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.refusal($$ select public.move_plan_item_to_series('character', (select id from named where label = 'vlad')) $$),
  '42501:premium', 'once premium closes a free writer can''t move new items into the series');
select is(public.update_story_character((select id from named where label = 'mara'), '{"role": "deuteragonist"}') ->> 'outcome', 'ok',
  'but still edits a series character');
select pg_temp.as_postgres();
update public.settings set value = 'true'::jsonb where key = 'premium_open_to_all';

-- 7. Readers of book 2 see the series character it uses.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.set_story_public_areas('the-girl-who-fixed-radios-seed02', '{characters}');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select ok(public.get_public_story_plan('the-girl-who-fixed-radios-seed02')::text ~ 'Mara Rus',
  'a reader of book 2 sees the series character on its reader page');

-- 8. A book that used a series character leaves: it keeps a copy.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.use_series_item('third-book-445', 'character', (select id from named where label = 'mara'));
select public.remove_series_story('the-salt-mine-books', '00000000-0000-4000-9445-000000000003');
select is(pg_temp.cast_names('third-book-445'), 'Mara Rus', 'a book leaving the series keeps the character');
select isnt((pg_temp.cast_member('third-book-445', 'Mara Rus') ->> 'id')::uuid, (select id from named where label = 'mara'),
  'as a copy of its own');
select is(public.story_ideas('third-book-445') #>> '{items,0,from_series}', 'false',
  'and keeps the series idea as its own');
select is((select story_id from public.story_characters where id = (select id from named where label = 'mara')),
  '00000000-0000-4000-9000-000000000001'::uuid, 'the series character stays in its own book');

-- 9. The character's own book leaves: book 2 becomes its home, with book 2's details.
select public.remove_series_story('the-salt-mine-books', '00000000-0000-4000-9000-000000000001');
select is((select story_id from public.story_characters where id = (select id from named where label = 'mara')),
  '00000000-0000-4000-9000-000000000002'::uuid, 'the series keeps the character in the next book that uses it');
select is(pg_temp.cast_member('the-girl-who-fixed-radios-seed02', 'Mara Rus') ->> 'first_appearance', 's445bbbb',
  'with that book''s own first appearance');
select is(pg_temp.cast_names('statia-meteo-seed01'), 'Dobre,Mara Rus', 'the book that left keeps both characters');
select is(jsonb_array_length(public.story_cast('statia-meteo-seed01') -> 'relationships'), 1,
  'and the relationship between them, as its own');

-- 10. Deleting the series: the last book keeps the originals, and readers still see them.
select public.delete_series('the-salt-mine-books');
select is((select series_id from public.story_characters where id = (select id from named where label = 'mara')), null,
  'deleting the series leaves the last book with its characters, as its own');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select ok(public.get_public_story_plan('the-girl-who-fixed-radios-seed02')::text ~ 'Mara Rus',
  'readers still see every character on the book''s reader page');

select * from finish();
rollback;
