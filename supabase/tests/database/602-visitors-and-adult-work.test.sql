-- Database tests for what a visitor without an account gets of Adult (18+) work (S1-E10-15; Robert,
-- 22 Dec 2026, 23:46 UTC: "they can only read an Adult classic ... have them press yes or no if they
-- are over 18", and 23:47 UTC: "In some countries, they need to do didit.").
-- What it proves:
-- - a member's Adult story, an Adult chapter in a story for everyone and the translation of one send a
--   visitor no text, before and after "I'm 18 or over": the answer says log in;
-- - nor their comments, likes, shared passages, pictures or quote cards;
-- - an Adult classic asks the question, opens whole after a yes and stays closed without one;
-- - in GB, AU and BR it asks the visitor to log in instead, marked as mature or not; in Sweden and in
--   an unknown country the question stays;
-- - a 16+ story keeps the question and the start of the chapter; the front pages stay open;
-- - signed-in adults read as before, and nobody outside the database calls the rules.
begin;

create extension if not exists pgtap with schema extensions;

select plan(41);

-- The secret that signs a country, as in 393-hide-in-countries.test.sql.
delete from vault.secrets where name = 'signup_context_secret';
select vault.create_secret('test-signup-secret', 'signup_context_secret');

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true), set_config('request.headers', '{}', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
-- A visitor from a country (null: unknown), who said "I'm 18 or over" or didn't.
create function pg_temp.visitor(said_adult boolean, country text default null) returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true),
    set_config('request.headers', jsonb_strip_nulls(jsonb_build_object(
      'x-visitor-adult', case when said_adult then 'yes' end,
      'x-visitor-mature', case when said_adult then 'yes' end,
      'x-viewer-country', case when country is not null then 'v1.' || country || '.'
        || extract(epoch from now())::bigint::text || '.'
        || encode(extensions.hmac('v1.' || country || '.' || extract(epoch from now())::bigint::text,
             'test-signup-secret', 'sha256'), 'hex') end))::text, true);
$$;
-- One chapter in a line: what is asked, and how much text came ("none", "start" or "whole").
create function pg_temp.opened(slug text, code text) returns text language sql as $$
  select coalesce(answer ->> 'adult_gate', 'open') || ', ' || case
    when answer is null then 'no chapter'
    when answer ->> 'body' = '' then 'none'
    when (answer ->> 'is_teaser')::boolean then 'start' else 'whole' end
  from (select public.get_chapter(slug, code) as answer) as asked;
$$;
-- The Adult classic for a visitor in this country who said yes.
create function pg_temp.opened_from(country text) returns text language plpgsql as $$
begin
  perform pg_temp.visitor(true, country);
  return pg_temp.opened('classic-602', 'c6020041');
end;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- Setup: five works by adult_writer, each with one or two chapters ---------- */

insert into public.classic_authors (id, name, died_year)
values ('60200000-0000-4000-8000-000000000001', 'Autor Clasic', 1890);
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating, content_note,
  classic_author_id, mature_content, edition_of_story_id, first_published_at, last_chapter_published_at)
select ('60200000-0000-4000-9000-00000000000' || made.place)::uuid, '00000000-0000-4000-8000-000000000001',
  made.slug, made.slug, made.language_code, (select id from public.categories where slug = 'fiction'),
  made.rating::public.story_rating, 'Notă.', made.author_id::uuid, made.is_mature, made.first_id::uuid,
  now() - interval '1 day', now() - interval '1 day'
from (values
  (1, 'adult-602', 'ro', '18_plus', null, false, null),
  (2, 'book-602', 'ro', '13_plus', null, false, null),
  (3, 'teen-602', 'ro', '16_plus', null, false, null),
  (4, 'classic-602', 'ro', '18_plus', '60200000-0000-4000-8000-000000000001', false, null),
  (5, 'mature-classic-602', 'ro', '18_plus', '60200000-0000-4000-8000-000000000001', true, null),
  (6, 'book-en-602', 'en', '13_plus', null, false, '60200000-0000-4000-9000-000000000002'))
  as made (place, slug, language_code, rating, author_id, is_mature, first_id);
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, word_count, status,
  published_title, published_body, published_word_count, first_published_at, own_rating, translation_of_chapter_id)
select ('60200000-0000-4000-a000-000000000' || made.place)::uuid,
  ('60200000-0000-4000-9000-00000000000' || made.story)::uuid, '00000000-0000-4000-8000-000000000001',
  'c6020' || made.place, made.position, 'Unu', 'x', 8, 'published', 'Unu',
  'Unu doi trei patru cinci șase șapte opt.' || made.more, 8, now() - interval '1 day',
  made.own_rating::public.story_rating, made.original_id::uuid
from (values
  ('011', 1, 1, null, null, ''), ('021', 2, 1, null, null, ''),
  ('022', 2, 2, '18_plus', null, E'\n\n![O gară](picture:60200000-0000-4000-b000-000000000001)'),
  ('031', 3, 1, null, null, ''), ('041', 4, 1, null, null, ''), ('051', 5, 1, null, null, ''),
  ('061', 6, 1, null, '60200000-0000-4000-a000-000000000021', ''),
  ('062', 6, 2, null, '60200000-0000-4000-a000-000000000022', ''))
  as made (place, story, position, own_rating, original_id, more);
insert into public.picture_checks (id, user_id, bucket, path, kind, story_id, chapter_id, status)
values ('60200000-0000-4000-b000-000000000001', '00000000-0000-4000-8000-000000000001', 'chapter-images',
  't602/gara.webp', 'chapter_picture', '60200000-0000-4000-9000-000000000002', '60200000-0000-4000-a000-000000000022', 'passed');
insert into public.comments (user_id, chapter_id, body)
select '00000000-0000-4000-8000-000000000007', chapters.id, 'Frumos.' from public.chapters
where chapters.code in ('c6020011', 'c6020021', 'c6020041');

/* ---------- 1. A member's Adult work: never for a visitor ---------- */

select pg_temp.visitor(false);
select is(pg_temp.opened('adult-602', 'c6020011'), 'log_in, none', 'a visitor is asked to log in for a member''s Adult story');
select is(public.get_chapter('adult-602', 'c6020011') ->> 'needs_adult_answer', 'false',
  'and the older field doesn''t ask the question');
select ok(public.get_chapter('adult-602', 'c6020011')::text not like '%Unu doi trei%', 'and no word of the text is in the answer');
select is(pg_temp.opened('book-602', 'c6020021'), 'open, start', 'a chapter for 13 and over opens as before');
select is(pg_temp.opened('book-602', 'c6020022'), 'log_in, none', 'an Adult chapter in a story for 13 and over needs an account');
select is(pg_temp.opened('book-en-602', 'c6020062'), 'log_in, none', 'so does its translation, which has no rating of its own');
select is(pg_temp.opened('book-en-602', 'c6020061'), 'open, start', 'the translation of the other chapter opens as before');
select pg_temp.visitor(true);
select is(pg_temp.opened('adult-602', 'c6020011'), 'log_in, none', 'a yes to the question changes nothing for a member''s Adult story');
select is(pg_temp.opened('book-602', 'c6020022'), 'log_in, none', 'nor for an Adult chapter');
select is(pg_temp.opened('book-en-602', 'c6020062'), 'log_in, none', 'nor for its translation');

/* ---------- 2. What stands around the text ---------- */

select is(jsonb_array_length(coalesce(public.chapter_comments('book-602', 'c6020021') -> 'comments', '[]')), 1,
  'comments on a chapter that opens are there');
select is(jsonb_array_length(coalesce(public.chapter_comments('adult-602', 'c6020011') -> 'comments', '[]')), 0,
  'comments on a member''s Adult chapter are not');
select is(jsonb_array_length(coalesce(public.paragraph_comments('adult-602', 'c6020011', 1) -> 'comments', '[]')), 0,
  'nor the ones beside a paragraph');
select is(public.get_shared_passage('book-602', 'c6020022', 1, 2), null, 'no passage of an Adult chapter is shared');
select is(public.get_shared_picture('book-602', 'c6020022', 2), null, 'nor its picture');
select isnt(public.get_shared_passage('book-602', 'c6020021', 1, 1), null, 'a passage of the other chapter still is');
select is(public.get_link_preview('book-602', 'c6020022') ->> 'rating', '18_plus', 'the preview of an Adult chapter says Adult');
select is(public.get_link_preview('book-602', 'c6020022') ->> 'hides_text', 'true', 'and that its text stays closed');
select is(public.get_link_preview('book-602') ->> 'rating', '13_plus', 'the story''s own preview keeps the story''s rating');
select is(public.get_link_preview('book-602', 'c6020021') ->> 'hides_text', 'false', 'and the other chapter''s text may show');
select isnt(public.get_story_page('adult-602'), null, 'the front page of an Adult story stays open to visitors');

/* ---------- 3. An Adult classic: one question ---------- */

select pg_temp.visitor(false);
select is(pg_temp.opened('classic-602', 'c6020041'), 'answer, none', 'an Adult classic asks "18 or over?" first');
select is(public.get_chapter('classic-602', 'c6020041') ->> 'needs_adult_answer', 'true', 'and the older field says so too');
select is(jsonb_array_length(coalesce(public.chapter_comments('classic-602', 'c6020041') -> 'comments', '[]')), 0,
  'its comments wait for the answer');
select pg_temp.visitor(true);
select is(pg_temp.opened('classic-602', 'c6020041'), 'open, whole', 'after a yes it opens whole');
select is(pg_temp.opened('mature-classic-602', 'c6020051'), 'open, whole', 'so does one marked as mature');

/* ---------- 4. Where the law asks for an age check ---------- */

select is(pg_temp.opened_from('GB'), 'check_log_in, none',
  'in the UK a yes is not enough: log in and pass the age check');
select is(pg_temp.opened_from('AU'), 'check_log_in, none', 'the same in Australia');
select is(pg_temp.opened_from('BR'), 'check_log_in, none', 'and in Brazil');
select pg_temp.visitor(true, 'GB');
select is(pg_temp.opened('mature-classic-602', 'c6020051'), 'check_log_in, none', 'the same for a classic marked as mature');
select is(pg_temp.opened('adult-602', 'c6020011'), 'log_in, none', 'and a member''s Adult story asks for an account as everywhere');
select is(pg_temp.opened('book-602', 'c6020021'), 'open, start', 'a story for 13 and over opens there as before');
select pg_temp.visitor(false, 'SE');
select is(pg_temp.opened('classic-602', 'c6020041'), 'answer, none', 'in Sweden the question stays');
select pg_temp.visitor(true, 'SE');
select is(pg_temp.opened('classic-602', 'c6020041'), 'open, whole', 'and a yes opens the classic');

/* ---------- 5. A 16+ story: unchanged ---------- */

select pg_temp.visitor(false);
select is(pg_temp.opened('teen-602', 'c6020031'), 'answer, none', 'a 16+ story asks the question');
select pg_temp.visitor(true, 'GB');
select is(pg_temp.opened('teen-602', 'c6020031'), 'open, start', 'and after a yes shows the start of the chapter, in the UK too');

/* ---------- 6. Members, and who may call the rules ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(pg_temp.opened('adult-602', 'c6020011'), 'open, whole', 'a signed-in adult reads a member''s Adult story');
select is(pg_temp.opened('book-602', 'c6020022'), 'open, whole', 'and the Adult chapter');
select is(pg_temp.opened('classic-602', 'c6020041'), 'open, whole', 'and the Adult classic, without the question');
select is(jsonb_array_length(public.chapter_comments('adult-602', 'c6020011') -> 'comments'), 1, 'with the comments');
select pg_temp.visitor(false);
select is((select count(*)::integer
  from unnest(array['public.chapter_rating_shown(public.stories,public.chapters)', 'public.adult_check_needed_here()',
      'public.visitor_adult_gate(public.stories,public.chapters)']) as named
    cross join unnest(array['anon', 'authenticated']) as caller
    where has_function_privilege(caller, named, 'execute')), 0, 'the three rules are internal');

select * from finish();
rollback;
