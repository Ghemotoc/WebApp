-- Database tests for INDEX-16: which story front pages search engines may list (Robert, 16 Dec
-- 2026, 18:10 to 18:13 UTC, replacing the 3 Dec 2026 rule's "from 16, by default" wording).
-- What it proves:
-- - story_writer_old_enough_for_search() says yes for a writer aged 16 or over and for a
--   classic, and no for a writer under 16 or of unknown age (Robert, 3 Dec 2026, kept);
-- - a Young Adult (16+) and an Adult (18+) story by an adult writer are listed: in the sitemap,
--   searchable and marked is_listed in the link preview, and their pages open for a visitor;
-- - a story by a writer under 16 is never listed: not in the sitemap, not searchable and not
--   is_listed, though its link still previews;
-- - a writer's chapters stay out of the sitemap whatever the rating (unchanged, GROWTH-4).
begin;

create extension if not exists pgtap with schema extensions;

select plan(14);

create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true),
         set_config('request.headers', '{}', true);
$$;
create function pg_temp.listed(address text) returns boolean language sql security definer as $$
  select exists (select 1 from public.sitemap_entries() where path = address);
$$;
-- story_is_searchable() and story_writer_old_enough_for_search() are internal, so the test asks
-- them as the database owner.
create function pg_temp.searchable(story_id uuid) returns boolean language sql security definer as $$
  select public.story_is_searchable(story_id);
$$;
create function pg_temp.old_enough(classic_author_id uuid, writer_id uuid) returns boolean
language sql security definer as $$
  select public.story_writer_old_enough_for_search(classic_author_id, writer_id);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. Who is old enough ---------- */

select is(pg_temp.old_enough(null, '00000000-0000-4000-8000-000000000001'), true,
  'adult_writer (18 or over) is old enough');
select is(pg_temp.old_enough(null, '00000000-0000-4000-8000-000000000002'), true,
  'teen_17 (16 to 17) is old enough');
select is(pg_temp.old_enough(null, '00000000-0000-4000-8000-000000000003'), false,
  'kid_14_ok (13 to 15) is not');
select is(pg_temp.old_enough(null, '00000000-0000-4000-8000-0000000fffff'), false,
  'nor someone whose age is unknown');
insert into public.classic_authors (id, name, died_year)
values ('00000000-0000-4000-9400-000000000533', 'Autor clasic zq', 1889);
select is(pg_temp.old_enough('00000000-0000-4000-9400-000000000533', '00000000-0000-4000-8000-000000000003'),
  true, 'a classic is always listed, whoever loaded it');

/* ---------- 2. Young Adult and Adult front pages by an adult writer ---------- */

-- adult_writer's "Stația meteo" gets a published chapter and a Young Adult (16+) rating.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'idx16aa1', 1,
  'Unu', 'x', 20, 'published', 'Unu', repeat('cuvânt ', 20), 20, now() - interval '1 day');
update public.stories set rating = '16_plus', first_published_at = now() - interval '1 day',
  last_chapter_published_at = now() - interval '1 day'
where id = '00000000-0000-4000-9000-000000000001';

select ok(pg_temp.listed('/s/statia-meteo-seed01'), 'the sitemap lists a 16+ story''s front page');
select ok(pg_temp.searchable('00000000-0000-4000-9000-000000000001'), 'and it counts as searchable');
select ok(not pg_temp.listed('/s/statia-meteo-seed01/idx16aa1'),
  'but never a writer''s chapter (GROWTH-4, kept by INDEX-16)');
select pg_temp.sign_out();
select isnt(public.get_story_page('statia-meteo-seed01'), null, 'a visitor (or a crawler) opens the 16+ page');
select is(public.get_link_preview('statia-meteo-seed01') ->> 'is_listed', 'true',
  'and its head is marked listed, so the page is indexable');

reset role;
update public.stories set rating = '18_plus' where id = '00000000-0000-4000-9000-000000000001';
select ok(pg_temp.listed('/s/statia-meteo-seed01'), 'the sitemap lists an 18+ story''s front page too');

/* ---------- 3. A story by a writer under 16 ---------- */

insert into public.stories (id, user_id, slug, title, blurb, language_code, category_id,
  cover_kind, cover_design, cover_background, cover_accent, rating, ai_disclosure, visibility)
values ('00000000-0000-4000-9000-000000000533', '00000000-0000-4000-8000-000000000003',
  'caietul-meu-zq533', 'Caietul meu', 'Poveste scrisă de un membru de 14 ani.', 'ro',
  (select id from public.categories where slug = 'fiction'),
  'drawn', 'waves', 'sky', 'violet', 'all_ages', 'no_ai', 'public');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9000-000000000533', '00000000-0000-4000-8000-000000000003', 'idx16kk1', 1,
  'Unu', 'x', 20, 'published', 'Unu', repeat('cuvânt ', 20), 20, now() - interval '1 day');
update public.stories set first_published_at = now() - interval '1 day',
  last_chapter_published_at = now() - interval '1 day'
where id = '00000000-0000-4000-9000-000000000533';

select ok(not pg_temp.listed('/s/caietul-meu-zq533'), 'the sitemap never lists a story by a writer under 16');
select ok(not pg_temp.searchable('00000000-0000-4000-9000-000000000533'), 'nor does it count as searchable');
select pg_temp.sign_out();
select is(public.get_link_preview('caietul-meu-zq533') ->> 'is_listed', 'false',
  'its link still previews, but its head says noindex');

select * from finish();
rollback;
