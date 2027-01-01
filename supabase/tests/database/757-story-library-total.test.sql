-- The story page's "In 21 libraries" (S1-E20-02): the total in get_story_page(), which readers it
-- counts, and that nobody learns who they are.
-- What it checks: a story in nobody's library says 0 (the page then shows nothing); each reader
-- counts once; the writer and a deleted account don't count; the answer has no reader in it; and
-- neither a visitor nor a member can call story_library_total().
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

-- adult_writer's second seed story with one published chapter, so readers can open its page.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'lib75601', 1,
  'One', 'x', 3, 'published', 'One', 'The first chapter here.', 3, now());
delete from public.library_entries where story_id = '00000000-0000-4000-9000-000000000002';

-- The total a visitor gets with the page.
create function pg_temp.libraries() returns text language sql as $$
  select public.get_story_page('the-girl-who-fixed-radios-seed02') #>> '{stats,libraries}';
$$;
-- Puts the story on a shelf of one seed persona's library.
create function pg_temp.keep(persona_number integer, on_shelf text) returns void language sql as $$
  insert into public.library_entries (user_id, story_id, shelf)
  values (('00000000-0000-4000-8000-' || lpad(persona_number::text, 12, '0'))::uuid,
    '00000000-0000-4000-9000-000000000002', on_shelf::public.library_shelf);
$$;

select is(pg_temp.libraries(), '0', 'a story in nobody''s library says 0');

select pg_temp.keep(2, 'saved');
select is(pg_temp.libraries(), '1', 'the first reader who keeps it counts');

select pg_temp.keep(7, 'finished');
select is(pg_temp.libraries(), '2', 'a reader who finished it counts too');

select pg_temp.keep(1, 'reading');
select is(pg_temp.libraries(), '2', 'the writer''s own library doesn''t count');

update public.profiles set deleted_at = now() where id = '00000000-0000-4000-8000-000000000007';
select is(pg_temp.libraries(), '1', 'a deleted account doesn''t count');

select is(
  (select count(*)::integer from jsonb_object_keys(
    public.get_story_page('the-girl-who-fixed-radios-seed02') -> 'stats')), 4,
  'the page gets four totals and no reader');

-- Who may call it.
select ok(not has_function_privilege('anon', 'public.story_library_total(uuid)', 'execute'),
  'denied: a visitor can''t call the count itself');
select ok(not has_function_privilege('authenticated', 'public.story_library_total(uuid)', 'execute'),
  'denied: a member can''t call the count itself');

select * from finish();
rollback;
