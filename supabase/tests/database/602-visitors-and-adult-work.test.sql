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

select plan(39);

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
    when answer ->> 'body' = '' then 'none'
    when (answer ->> 'is_teaser')::boolean then 'start' else 'whole' end
  from (select public.get_chapter(slug, code) as answer) as asked;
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
select ('60200000-0000-4000-a000-0000000000' || made.place)::uuid,
  ('60200000-0000-4000-9000-00000000000' || made.story)::uuid, '00000000-0000-4000-8000-000000000001',
  'c6020' || made.place, made.position, 'Unu', 'x', 8, 'published', 'Unu',
  'Unu doi trei patru cinci șase șapte opt.' || made.more, 8, now() - interval '1 day',
  made.own_rating::public.story_rating, made.original_id::uuid
from (values
  ('011', 1, 1, null, null, ''), ('021', 2, 1, null, null, ''),
  ('022', 2, 2, '18_plus', null, E'\n\n![O gară](picture:60200000-0000-4000-b000-000000000001)'),
  ('031', 3, 1, null, null, ''), ('041', 4, 1, null, null, ''), ('051', 5, 1, null, null, ''),
  ('061', 6, 1, null, '60200000-0000-4000-a000-0000000000021', ''),
  ('062', 6, 2, null, '60200000-0000-4000-a000-0000000000022', ''))
  as made (place, story, position, own_rating, original_id, more);
