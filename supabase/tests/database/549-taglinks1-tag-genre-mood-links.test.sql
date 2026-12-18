-- Database test: staff link a tag to a genre and a mood, and story pages use the links
-- (TAGLINKS-1; migration 20270205101214_taglinks1_tag_genre_mood_links; Robert, 17 Dec 2026,
-- proposal 5 of the genres and tags doc).
-- Covers: the suggestion (the genre most of the tag's stories carry, the mood the tag's word
-- names); only tag staff link, with checks on the genre and mood; the link is logged; a story's
-- keywords add the linked genre and mood, and a story with no genre names its tag's genre.
-- No policy or table is added, so the allowed and denied pair is on admin_link_tag() itself.
-- Personas: adult_writer (…01, writer of seed01 and seed02), moderator (…10), support (…11).
-- Every change is rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
create function pg_temp.hint_of(statement text) returns text language plpgsql as $$
declare
  raised_hint text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics raised_hint = pg_exception_hint;
  return raised_hint;
end;
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

-- Two approved tags: "sad" (its word names a mood) and "heartbreak epic549" (no mood word).
insert into public.tags (name, normalised_name, status)
select given.name, public.normalise_tag(given.name), 'approved'
from (values ('sad'), ('heartbreak epic549')) as given (name)
where not exists (select 1 from public.tags where tags.normalised_name = public.normalise_tag(given.name));
update public.tags set status = 'approved' where normalised_name = public.normalise_tag('sad');
create temporary table tag_ids on commit drop as
  select case when tags.normalised_name = public.normalise_tag('sad') then 'sad' else tags.name end as name,
         tags.id
  from public.tags
  where tags.normalised_name in (public.normalise_tag('sad'), public.normalise_tag('heartbreak epic549'));
grant select on tag_ids to authenticated, anon;

-- Both seed stories published; seed02 (English) has no genre or mood of its own, only the tag.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'tl549002', 1,
   'One', 'x', 1, 'published', 'One', 'Text.', 1, now());
update public.stories set first_published_at = now(), visibility = 'public',
  genre_slugs = '{}', mood_slugs = '{}'
where id = '00000000-0000-4000-9000-000000000002';
update public.stories set genre_slugs = array['romance']
where id = '00000000-0000-4000-9000-000000000001';
insert into public.story_tags (story_id, tag_id, user_id)
select story_id, (select id from tag_ids where name = 'heartbreak epic549'),
       '00000000-0000-4000-8000-000000000001'
from (values ('00000000-0000-4000-9000-000000000001'::uuid),
             ('00000000-0000-4000-9000-000000000002'::uuid)) as stories (story_id);

/* ---------- The suggestion ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is(
  (select suggested_genre_slug from public.admin_list_tags('approved') where name = 'heartbreak epic549'),
  'romance', 'the suggested genre is the one most of the tag''s stories carry');
select is(
  (select suggested_mood_slug from public.admin_list_tags('approved') where tag_id = (select id from tag_ids where name = 'sad')),
  'sad', 'a tag whose word names a mood suggests that mood');

/* ---------- Who links, and what may be linked ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select throws_ok(
  $$ select public.admin_link_tag((select id from tag_ids where name = 'heartbreak epic549'), 'romance', 'sad') $$,
  '42501', null, 'denied: support can''t link a tag');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is(pg_temp.hint_of(
  $$ select public.admin_link_tag((select id from tag_ids where name = 'heartbreak epic549'), 'erotica', null) $$),
  'genre:adult', 'a genre not open to every age can''t be linked');
select is(pg_temp.hint_of(
  $$ select public.admin_link_tag((select id from tag_ids where name = 'heartbreak epic549'), 'no_such_genre', null) $$),
  'genre:unknown', 'an unknown genre is refused');
select is(pg_temp.hint_of(
  $$ select public.admin_link_tag((select id from tag_ids where name = 'heartbreak epic549'), null, 'no_such_mood') $$),
  'mood:unknown', 'an unknown mood is refused');
select lives_ok(
  $$ select public.admin_link_tag((select id from tag_ids where name = 'heartbreak epic549'), 'romance', 'sad') $$,
  'allowed: a moderator links the tag to Romance and Sad');
select is(
  (select genre_slug || '/' || mood_slug from public.admin_list_tags('approved') where name = 'heartbreak epic549'),
  'romance/sad', 'the staff list shows the links');
reset role;
select is(
  (select count(*)::integer from public.audit_log
   where action = 'tag.linked' and target_id = (select id::text from tag_ids where name = 'heartbreak epic549')),
  1, 'the link is in the audit log');

/* ---------- Story pages read the links ---------- */

select pg_temp.sign_out();
select is(public.get_link_preview('the-girl-who-fixed-radios-seed02') ->> 'genre', 'Romance',
  'a story with no genre names the genre its tag is linked to');
select ok(
  (public.get_link_preview('the-girl-who-fixed-radios-seed02') -> 'tags') @> '["Romance", "Sad"]'::jsonb,
  'the keywords add the tag''s linked genre and mood');
select is(
  (select count(*)::integer from jsonb_array_elements_text(
     public.get_link_preview('the-girl-who-fixed-radios-seed02') -> 'tags') as k(name)
   where lower(name) = 'romance'),
  1, 'a linked genre is listed once');

select * from finish();
rollback;
