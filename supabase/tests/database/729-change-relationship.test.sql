-- Database tests for changing a relationship in the Story Atlas (story S1-E17-41).
-- What it proves:
-- - the writer changes the type, the direction, the own labels, the cousin's degree and the note;
-- - "Keep private", the chapter readers see it from, the characters and the id stay as they were;
-- - the same call with the old values puts the old relationship back (Undo);
-- - a double is refused, and the relationship itself doesn't count as its own double;
-- - another member and a visitor are refused, and so is a character outside the relationship.
-- Personas: adult_writer (…01) writes "Stația meteo"; teacher (…07) is another member.
-- Rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(19);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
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

create temporary table named (label text primary key, id uuid) on commit drop;
grant all on named to anon, authenticated;
-- The id behind a name, so the calls below read as sentences.
create function pg_temp.id_of(wanted text) returns uuid language sql stable as $$
  select id from pg_temp.named where label = wanted;
$$;
-- One relationship as "Ana friend_of Vali (note)".
create function pg_temp.reads(wanted text) returns text language sql stable as $$
  select (select label from pg_temp.named where id = links.from_character_id) || ' ' || links.kind
    || ' ' || (select label from pg_temp.named where id = links.to_character_id) || ' (' || links.note || ')'
  from public.story_character_relationships as links where links.id = pg_temp.id_of(wanted);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- adult_writer's cast: Ana, Vali and Mara; Ana is a friend of Vali, kept private, with a note.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
insert into named (label, id) values
  ('ana', (public.create_story_character('statia-meteo-seed01', 'Ana', 'protagonist') ->> 'id')::uuid),
  ('vali', (public.create_story_character('statia-meteo-seed01', 'Vali', 'supporting') ->> 'id')::uuid),
  ('mara', (public.create_story_character('statia-meteo-seed01', 'Mara', 'supporting') ->> 'id')::uuid);
insert into named (label, id) values
  ('link', (public.add_character_relationship(pg_temp.id_of('ana'), pg_temp.id_of('vali'),
     'friend_of', null, 'De la școală.') ->> 'id')::uuid);
select public.set_plan_item_privacy(pg_temp.id_of('link'), true);
-- Readers see it from the story's first chapter on, set as the owner of the table would keep it.
reset role;
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, status)
select id, user_id, 'c729aaaa', 1, 'Unu', 'Unu.', 'draft' from public.stories where slug = 'statia-meteo-seed01';
update public.story_character_relationships set show_from_chapter_id =
  (select id from public.chapters where code = 'c729aaaa')
where id = pg_temp.id_of('link');
create temporary table kept on commit drop as
  select id, story_id, series_id, user_id, is_private, show_from_chapter_id, created_at
  from public.story_character_relationships where id = pg_temp.id_of('link');
select ok((select is_private and show_from_chapter_id is not null from kept),
  'the relationship starts private and waits for a chapter');

/* ---------- 1. The writer changes it ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.change_character_relationship(pg_temp.id_of('link'), pg_temp.id_of('vali'),
  'loves', 'dropped', '  Din vara trecută.  ', 'dropped', 2, 1) ->> 'outcome', 'ok',
  'allowed: the writer changes the type, the direction and the note');
select is(pg_temp.reads('link'), 'vali loves ana (Din vara trecută.)', 'it reads the new way');
select is((select row(custom_label, reverse_label, cousin_degree, cousin_removed)::text
           from public.story_character_relationships where id = pg_temp.id_of('link')),
  row('', '', null::smallint, null::smallint)::text, 'values that belong to another type are dropped');
reset role;
select is((select row(links.id, links.story_id, links.series_id, links.user_id, links.is_private,
             links.show_from_chapter_id, links.created_at)::text
           from public.story_character_relationships as links where links.id = pg_temp.id_of('link')),
  (select kept::text from kept), 'private, its chapter, its story and its place in the list stay');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.change_character_relationship(pg_temp.id_of('link'), pg_temp.id_of('ana'), 'custom',
  ' nașă pentru ', '', ' fină pentru ');
select is((select row(kind, custom_label, reverse_label)::text
           from public.story_character_relationships where id = pg_temp.id_of('link')),
  row('custom', 'nașă pentru', 'fină pentru')::text, 'the writer''s own labels are saved');
select public.change_character_relationship(pg_temp.id_of('link'), pg_temp.id_of('ana'), 'cousin_of',
  '', '', '', 2, 1);
select is((select row(kind, custom_label, cousin_degree, cousin_removed)::text
           from public.story_character_relationships where id = pg_temp.id_of('link')),
  row('cousin_of', '', 2, 1)::text, 'and so is the cousin''s degree');

/* ---------- 2. Undo ---------- */

select is(public.change_character_relationship(pg_temp.id_of('link'), pg_temp.id_of('ana'),
  'friend_of', '', 'De la școală.') ->> 'outcome', 'ok', 'the old values go back');
select is(pg_temp.reads('link'), 'ana friend_of vali (De la școală.)', 'and it reads as before');

/* ---------- 3. A double ---------- */

select is(public.change_character_relationship(pg_temp.id_of('link'), pg_temp.id_of('vali'),
  'friend_of', '', 'Doar nota.') ->> 'outcome', 'ok', 'the relationship is not its own double');
select public.add_character_relationship(pg_temp.id_of('ana'), pg_temp.id_of('vali'), 'enemy_of', null, '');
select is(pg_temp.refusal(format('select public.change_character_relationship(%L, %L, ''enemy_of'', '''', '''')',
    pg_temp.id_of('link'), pg_temp.id_of('vali'))), '23514:already_there',
  'a relationship already there is refused, whichever way it reads');
select is(pg_temp.reads('link'), 'vali friend_of ana (Doar nota.)', 'and nothing changes');

/* ---------- 4. What the table refuses ---------- */

select is(pg_temp.refusal(format('select public.change_character_relationship(%L, %L, ''custom'', '' '', '''')',
    pg_temp.id_of('link'), pg_temp.id_of('ana'))), '23514', 'an own type with no label is refused');
select is(pg_temp.refusal(format('select public.change_character_relationship(%L, %L, ''cousin_of'', '''', '''')',
    pg_temp.id_of('link'), pg_temp.id_of('ana'))), '23514', 'a cousin with no degree is refused');
select is(public.change_character_relationship(pg_temp.id_of('link'), pg_temp.id_of('mara'),
  'loves', '', '') ->> 'outcome', 'not_found', 'a character outside the relationship can''t join it');

/* ---------- 5. Others can't change it ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.change_character_relationship(pg_temp.id_of('link'), pg_temp.id_of('ana'),
  'killed', '', '') ->> 'outcome', 'not_found', 'denied: another member can''t change it');
set local role anon;
select is(pg_temp.refusal(format('select public.change_character_relationship(%L, %L, ''killed'', '''', '''')',
    pg_temp.id_of('link'), pg_temp.id_of('ana'))), '42501', 'denied: a visitor can''t call it');
reset role;
select is(pg_temp.reads('link'), 'vali friend_of ana (Doar nota.)', 'the relationship is as its writer left it');

-- Deleted in the meantime: nothing comes back to life.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.delete_character_relationship(pg_temp.id_of('link'));
select is(public.change_character_relationship(pg_temp.id_of('link'), pg_temp.id_of('ana'),
  'loves', '', '') ->> 'outcome', 'not_found', 'a deleted relationship can''t be changed');

select * from finish();
rollback;
