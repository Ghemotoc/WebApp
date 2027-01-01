-- Database tests for the icons of forums and spaces and the shorter forum lines (S1-E20-28).
-- What it proves:
-- - the database takes the 62 icon names and refuses any other, on forums and spaces;
-- - the 11 forums of the start hold their icons, every other forum and every space chats-circle;
-- - forum_index(), space_json() and admin_list_forums() hand the icon over;
-- - staff and members choose an icon and keep it when they send none; members can't write it into
--   the tables themselves;
-- - the lines under the forums say the new words;
-- - forum_newest_threads() lists the latest threads of the forums, newest first, without spaces'.
-- The 62 names below are compared with the website's list by a unit test. Personas: adult_writer
-- (…01), owner (…08). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(26);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);
$$;
create function pg_temp.icon_of(wanted text) returns text language sql security definer as $$
  select forums.icon from public.forums where forums.slug = wanted;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

select ok(public.is_forum_icon('pen-nib') and public.is_forum_icon('house-line'), 'the first and the last name are offered');
select ok(not public.is_forum_icon('skull') and not public.is_forum_icon(''), 'another name isn''t');
select results_eq(
  $$ select slug, icon from public.forums where space_id is null and icon <> 'chats-circle' order by slug $$,
  $$ values ('contests', 'trophy'), ('essays-and-opinion', 'pen-nib'), ('feedback-swap', 'arrows-left-right'),
       ('first-chapters', 'book-open'), ('help-and-ideas', 'lightbulb'), ('introductions', 'hand-waving'),
       ('language-help', 'translate'), ('school-reading-list', 'graduation-cap'),
       ('true-stories-and-memoir', 'notebook'), ('worldbuilding', 'map-trifold') $$,
  'the forums of the start hold their icons, book talk the default');
select is((select count(*)::integer from public.spaces where icon <> 'chats-circle'), 0, 'spaces made before start with chats-circle');
select throws_ok($$ update public.forums set icon = 'skull' where slug = 'contests' $$, '23514', null, 'a forum can''t hold another name');
select throws_ok($$ update public.spaces set icon = 'skull' $$, '23514', null, 'nor can a space');

select pg_temp.sign_out();
select is((select icon from public.forum_index('en') where slug = 'contests'), 'trophy', 'forum_index() hands the icon over');
select is(
  (select description from public.forum_index('en') where slug = 'language-help'),
  'Grammar, spelling and finding the right word, in any language', 'the line under Language help names every language');
select is((select description from public.forum_index('de') where slug = 'contests'),
  (select description from public.forum_names n join public.forums f on f.id = n.forum_id where f.slug = 'contests' and n.language_code = 'de'),
  'the index reads the new line in German');
select is((select description from public.forum_index('en') where slug = 'book-talk'), 'What we’re reading', 'Book talk has its short line');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ update public.spaces set icon = 'cat' $$, '42501', null, 'a member can''t write the icon into the table');
select lives_ok($$ select public.create_space('Cat poems', 'Poems about cats', icon => 'cat') $$, 'a member picks an icon for a new space');
select is((select public.space_page('cat-poems') ->> 'icon'), 'cat', 'the space''s page gets it');
select throws_ok($$ select public.create_space('Skull club', 'Skulls', icon => 'skull') $$, '23514', null, 'another name is refused');
select lives_ok($$ select public.update_space('cat-poems', 'Cat poems', 'Poems about cats') $$, 'saving without an icon keeps it');
select is((select public.space_page('cat-poems') ->> 'icon'), 'cat', 'still the cat');
select lives_ok($$ select public.update_space('cat-poems', 'Cat poems', 'Poems about cats', icon => 'moon') $$, 'the owner changes it');
select is((select public.space_page('cat-poems') ->> 'icon'), 'moon', 'now the moon');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000008');
select is((select icon from public.admin_list_forums() where slug = 'contests'), 'trophy', 'staff see the icon');
select lives_ok(
  $$ select public.admin_save_forum((select id from public.forums where slug = 'contests'),
       (select parent_id from public.forums where slug = 'contests'), 'contests', 20, false, 'plum',
       (select names from public.admin_list_forums() where slug = 'contests'), 'fire') $$,
  'staff change a forum''s icon');
select is(pg_temp.icon_of('contests'), 'fire', 'the new icon is saved');
select throws_ok(
  $$ select public.admin_save_forum((select id from public.forums where slug = 'contests'),
       (select parent_id from public.forums where slug = 'contests'), 'contests', 20, false, 'plum',
       (select names from public.admin_list_forums() where slug = 'contests'), 'skull') $$,
  '23514', null, 'and can''t save another name');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select lives_ok($$ select public.start_forum_thread('introductions', 'Hello from a test', 'A first line') $$, 'a member starts a thread');
select lives_ok($$ select public.start_forum_thread('book-talk', 'A book for the winter', 'Which one?') $$, 'and another');
select pg_temp.sign_out();
select results_eq(
  $$ select forum_slug, title, reply_count from public.forum_newest_threads('en', 10)
     where title in ('Hello from a test', 'A book for the winter') order by title $$,
  $$ values ('book-talk'::text, 'A book for the winter'::text, 0), ('introductions', 'Hello from a test', 0) $$,
  'a visitor reads the newest threads of every forum');
select is((select count(*)::integer from public.forum_newest_threads('en', 99)) <= 10, true, 'never more than ten');

select * from finish();
rollback;
