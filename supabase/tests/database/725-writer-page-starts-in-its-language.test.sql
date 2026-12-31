-- Database tests: a writer's page starts with a work in the page's language (S1-E5-43).
-- Migration 20270205101628_s1_e5_43_writer_page_starts_in_its_language.
-- What it proves:
-- - "Start with" names a work in the page's language, also when a work in another language is read more;
-- - staff's pick wins among the works in that language, and wins on a page that has none;
-- - a Norwegian page takes a book that only says "Norwegian";
-- - a book the reader may not open is never offered, not even in the page's language (denied);
-- - the number of works stays the same in every language.
-- Test data: made up, rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

/* ---------- The readers, the writer and the books ---------- */

-- Reads as a visitor on a page in this language, from a country with a genuine token (null: not known).
select vault.create_secret('test-signup-secret', 'signup_context_secret')
  where not exists (select 1 from vault.secrets where name = 'signup_context_secret');
select vault.update_secret(id, 'test-signup-secret') from vault.secrets where name = 'signup_context_secret';
create function pg_temp.visit_in(language text, country text default null) returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "anon"}', true),
    set_config('request.headers', jsonb_strip_nulls(jsonb_build_object('accept-language', language,
      'x-viewer-country', token || '.'
        || encode(extensions.hmac(token, 'test-signup-secret', 'sha256'), 'hex')))::text, true)
  from (select 'v1.' || country || '.' || extract(epoch from now())::bigint as token) as parts;
$$;
create function pg_temp.book(number integer) returns uuid language sql as $$
  select ('00000000-0000-4000-9725-' || lpad(number::text, 12, '0'))::uuid;
$$;
insert into public.classic_authors (name, slug, is_collection) values ('Ana Limbi', 'ana-limbi-725', false);

-- Adds one published book with one chapter.
create function pg_temp.add_book(number integer, book_title text, language text,
  book_rating public.story_rating default 'all_ages', hidden text[] default '{}')
returns void language plpgsql as $$
begin
  insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
    first_published_at, last_chapter_published_at, classic_author_id, hidden_in_countries)
  values (pg_temp.book(number), '00000000-0000-4000-8000-000000000001', 'book725-' || number, book_title,
    language, (select id from public.categories where slug = 'fiction'), book_rating, now(), now(),
    (select id from public.classic_authors where slug = 'ana-limbi-725'), hidden);
  insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
    status, published_title, published_body, published_word_count, first_published_at)
  values (pg_temp.book(number), '00000000-0000-4000-8000-000000000001', 'b725' || lpad(number::text, 4, '0'),
    1, 'One', 'x', 1, 'published', 'One', 'A chapter.', 2, now());
  insert into public.classic_works (story_id, kind, original_language, source_title, source_url,
    added_by_user_id)
  values (pg_temp.book(number), 'novel', language, 'Made up', 'https://example.com/725',
    '00000000-0000-4000-8000-000000000001');
end;
$$;

-- With no reads, the title decides: "A ..." comes first in any language.
select pg_temp.add_book(1, 'A Ave', 'pt');
select pg_temp.add_book(2, 'The Bird', 'en');
select pg_temp.add_book(3, 'The Cat', 'en');
select pg_temp.add_book(4, 'The Dog', 'en');
select pg_temp.add_book(5, 'Fuglen', 'no');
select pg_temp.add_book(6, 'Das Buch', 'de', '18_plus');
select pg_temp.add_book(7, 'Le Livre', 'fr', hidden => array['US']);

-- The address of the work this page starts with.
create function pg_temp.starts_with() returns text language sql as $$
  select public.classic_author_page('ana-limbi-725') #>> '{best,slug}';
$$;

/* ---------- 1. The page's language comes first ---------- */

select pg_temp.visit_in('en');
select is(pg_temp.starts_with(), 'book725-2', 'an English page starts with an English work');
select is((public.classic_author_page('ana-limbi-725') ->> 'works_count')::integer, 3, 'and counts three works');
select pg_temp.visit_in('pt');
select is(pg_temp.starts_with(), 'book725-1', 'a Portuguese page starts with the Portuguese work');
select is((public.classic_author_page('ana-limbi-725') ->> 'works_count')::integer, 3, 'and counts the same three');
select pg_temp.visit_in('nb');
select is(pg_temp.starts_with(), 'book725-5', 'a Norwegian page takes a book that only says Norwegian');

select pg_temp.visit_in('da');
select is(pg_temp.starts_with(), 'book725-1',
  'a Danish page doesn''t take the Norwegian book instead: it works as before');

/* ---------- 2. What the reader may not open, and a page without a work in its language ---------- */

select pg_temp.visit_in('de');
select is(pg_temp.starts_with(), 'book725-1',
  'denied: a visitor is not offered the German book for adults, so the page works as before');

select pg_temp.visit_in('fr', 'FR');
select is(pg_temp.starts_with(), 'book725-7', 'allowed: in France a French page starts with the French book');
select pg_temp.visit_in('fr', 'US');
select is(pg_temp.starts_with(), 'book725-1', 'denied: where that book is hidden, it is never offered');

/* ---------- 3. Staff's pick ---------- */

update public.classic_authors set best_story_id = pg_temp.book(3) where slug = 'ana-limbi-725';
select pg_temp.visit_in('en');
select is(pg_temp.starts_with(), 'book725-3', 'staff''s pick wins among the works in the page''s language');
select pg_temp.visit_in('de');
select is(pg_temp.starts_with(), 'book725-3', 'and wins on a page without a work in its language');
select pg_temp.visit_in('pt');
select is(pg_temp.starts_with(), 'book725-1', 'a page with a work in its language still starts with that one');

select * from finish();
rollback;
