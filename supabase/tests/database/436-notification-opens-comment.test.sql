-- Database tests for a notification that opens the comment itself (E11, board E11-Notifications,
-- user story 4.1).
-- What it proves:
-- - notification_json() sends the comment's ID for a comment on the whole chapter, so the link
--   opens the chapter at that comment;
-- - a reply's notification sends the reply's own ID, so the link opens the reply;
-- - once the comment is deleted, the row sends no ID (the link opens the chapter as before).
-- Personas: adult_writer (…01) writes; teacher (…07) comments. Rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(4);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
-- The comment ID a notification sends, found by the notification's kind.
create function pg_temp.comment_id_of(wanted_kind text) returns text language sql as $$
  select listed ->> 'comment_id'
  from jsonb_array_elements(public.my_notifications() -> 'notifications') as listed
  where listed ->> 'kind' = wanted_kind;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- A published chapter on adult_writer's seed01, a comment on the whole chapter by teacher and
-- the writer's reply to it.
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('43600000-0000-4000-8000-000000000001', '00000000-0000-4000-9000-000000000001',
  '00000000-0000-4000-8000-000000000001', 'opcm0001', 1, 'Unu', 'x', 1, 'published', 'Unu',
  'Unu.', 1, now());
insert into public.comments (id, user_id, chapter_id, body)
values ('43600000-0000-4000-8000-0000000000c1', '00000000-0000-4000-8000-000000000007',
  '43600000-0000-4000-8000-000000000001', 'Pe tot capitolul.');
insert into public.comments (id, user_id, chapter_id, body, parent_comment_id)
values ('43600000-0000-4000-8000-0000000000c2', '00000000-0000-4000-8000-000000000001',
  '43600000-0000-4000-8000-000000000001', 'Mulțumesc!', '43600000-0000-4000-8000-0000000000c1');
-- The notifications, put in by hand: the writer is told about the comment, teacher about the reply.
insert into public.notifications (user_id, kind, actor_user_ids, actor_count, story_id, chapter_id, comment_id)
values
  ('00000000-0000-4000-8000-000000000001', 'comment_on_chapter', array['00000000-0000-4000-8000-000000000007'::uuid],
   1, '00000000-0000-4000-9000-000000000001', '43600000-0000-4000-8000-000000000001',
   '43600000-0000-4000-8000-0000000000c1'),
  ('00000000-0000-4000-8000-000000000007', 'comment_reply', array['00000000-0000-4000-8000-000000000001'::uuid],
   1, '00000000-0000-4000-9000-000000000001', '43600000-0000-4000-8000-000000000001',
   '43600000-0000-4000-8000-0000000000c2');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.comment_id_of('comment_on_chapter'), '43600000-0000-4000-8000-0000000000c1',
  'a notification about a comment on the whole chapter sends the comment''s ID');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(pg_temp.comment_id_of('comment_reply'), '43600000-0000-4000-8000-0000000000c2',
  'a reply''s notification sends the reply''s own ID');
select ok(not exists (select 1
    from jsonb_array_elements(public.my_notifications() -> 'notifications') as listed,
      jsonb_object_keys(listed) as key
    where key ~ 'user_id'), 'a notification still sends no user ID');

reset role;
update public.comments set deleted_at = now(), deleted_by = 'author' where id = '43600000-0000-4000-8000-0000000000c1';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.comment_id_of('comment_on_chapter'), null,
  'once the comment is deleted, the notification sends no ID');

select * from finish();
rollback;
