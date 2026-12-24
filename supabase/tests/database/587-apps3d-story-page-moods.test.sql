-- Database tests for the moods on the story page's answer (APPS-3d; MOODS-1).
-- What it proves: a visitor gets a story's moods with their names in the list's order (names by language since S1-E18-16); a story
-- without moods answers an empty list; a page a visitor may not open still answers nothing.
begin;

create extension if not exists pgtap with schema extensions;

select plan(3);

-- The seed's all-ages story gets one published chapter, so a visitor may open its page.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'smood001', 1,
  'Unu', 'x', 3, 'published', 'Unu', 'Primul capitol aici.', 3, now());
create temporary table seen_story on commit drop as
  select id, slug from public.stories where id = '00000000-0000-4000-9000-000000000001';
grant select on seen_story to anon;
update public.stories set mood_slugs = array['hopeful', 'sad'] where id = (select id from seen_story);

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select is(
  public.get_story_page((select slug from seen_story)) -> 'moods',
  (select jsonb_agg(jsonb_build_object('slug', slug, 'name_en', name_en, 'name_ro', name_ro,
     'names', names || jsonb_build_object('en', name_en, 'ro', name_ro)) order by position)
   from public.moods where slug in ('sad', 'hopeful')),
  'a visitor sees both moods with their names, in the list''s order');

reset role;
update public.stories set mood_slugs = '{}' where id = (select id from seen_story);
set local role anon;
select is(public.get_story_page((select slug from seen_story)) -> 'moods', '[]'::jsonb,
  'a story without moods answers an empty list');

reset role;
update public.stories set deleted_at = now() where id = (select id from seen_story);
set local role anon;
select is(public.get_story_page((select slug from seen_story)), null,
  'a deleted story still answers nothing, moods included');

select * from finish();
rollback;
