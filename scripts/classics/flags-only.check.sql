-- flags-only.check.sql: proves a "flags_only" row (MATURE-2, 23 Dec 2026) saves only the mature flag,
-- the historical-document note and its views line, and leaves the title, blurb, form, source and
-- text exactly as they are, even when the row carries other values. Safe to run twice. The site's own
-- rule adds "sexual_content" to rating_reasons when the mature flag is set; that follows the flag.
-- LOCAL Supabase only, from the repository root:
--   psql postgresql://postgres:postgres@127.0.0.1:54322/postgres -v ON_ERROR_STOP=1 -f scripts/classics/flags-only.check.sql
-- One transaction, rolled back at the end. Never on staging or production.
\set ON_ERROR_STOP on
begin;
\i scripts/classics/load-classic.sql
create function pg_temp.book(extra jsonb default '{}') returns jsonb language sql as $$
  select jsonb_build_object('id', 'check-flags', 'title', 'Flags Check', 'author', 'Flags Author', 'author_died', 1700,
    'language', 'en', 'kind', 'novel', 'category', 'fiction', 'rating', '16_plus', 'blurb', 'The live blurb.',
    'source_title', 'Check', 'source_url', 'https://example.org/flags', 'chapter_total', 1,
    'chapters', jsonb_build_array(jsonb_build_object('position', 1, 'title', 'One', 'body', 'The text.', 'kind', 'chapter')))
    || extra $$;
create function pg_temp.flags(extra jsonb) returns jsonb language sql as $$
  select jsonb_build_object('id', 'check-flags', 'title', 'Flags Check', 'author', 'Flags Author', 'author_died', 1700,
    'language', 'en', 'source_url', 'https://example.org/flags', 'details_only', true, 'flags_only', true,
    'chapters', '[]'::jsonb, 'blurb', 'A different blurb that must not be saved.', 'category', 'plays') || extra $$;
create function pg_temp.expect(ok boolean, what text) returns text language plpgsql as $$
begin if not ok then raise exception 'FAILED: %', what; end if; return 'ok: ' || what; end $$;

select pg_temp.load_classic(pg_temp.book());
create temp table before_s as
  select s.id, to_jsonb(s) - 'mature_content' - 'rating' - 'context_note' - 'context_note_views' - 'rating_reasons' - 'updated_at' as rest,
    (select string_agg(c.published_body, '|') from public.chapters c where c.story_id = s.id) as text,
    (select to_jsonb(cw) from public.classic_works cw where cw.story_id = s.id) as work_row
  from public.stories s where s.title = 'Flags Check' and s.deleted_at is null;
select pg_temp.expect((select count(*) from before_s) = 1, 'the book is loaded once');

select pg_temp.expect(pg_temp.load_classic(pg_temp.flags('{"mature_content": true}')) like '%flags saved',
  'the mature flag is saved');
select pg_temp.expect((select mature_content from public.stories where id = (select id from before_s)),
  'mature_content is true');
select pg_temp.expect(pg_temp.load_classic(pg_temp.flags('{"mature_content": true}')) like '%flags already right',
  'a second run changes nothing');
select pg_temp.expect(pg_temp.load_classic(pg_temp.flags(jsonb_build_object('context_note', 'extremist_historical',
    'context_note_views', jsonb_build_object('en', 'It argues for a thing.', 'ro', 'Pledează pentru un lucru.'))))
    like '%flags saved', 'the historical note is saved');
select pg_temp.expect((select rating = '18_plus' and context_note = 'extremist_historical'
    and context_note_views ->> 'ro' = 'Pledează pentru un lucru.' and mature_content
    from public.stories where id = (select id from before_s)), 'Adult, the note and both views lines; the flag stays');
select pg_temp.expect((select to_jsonb(s) - 'mature_content' - 'rating' - 'context_note' - 'context_note_views' - 'rating_reasons' - 'updated_at'
    from public.stories s where s.id = (select id from before_s)) = (select rest from before_s),
  'title, blurb, form and the rest of the story row are unchanged');
select pg_temp.expect((select string_agg(c.published_body, '|') from public.chapters c
    where c.story_id = (select id from before_s)) = (select text from before_s), 'the text is unchanged');
select pg_temp.expect((select to_jsonb(cw) from public.classic_works cw where cw.story_id = (select id from before_s))
    = (select work_row from before_s), 'the source and work details are unchanged');
select pg_temp.expect(pg_temp.load_classic(pg_temp.flags('{"hidden_in_countries": ["ID", "KR"], "translator_name": "A Translator", "translator_died_year": 1900}'))
    like '%flags saved', 'countries and an empty translator credit are saved');
select pg_temp.expect((select hidden_in_countries = array['ID', 'KR'] from public.stories where id = (select id from before_s))
    and (select translator_name = 'A Translator' from public.classic_works where story_id = (select id from before_s)),
  'hidden in ID and KR, the translator credited');
select pg_temp.expect(pg_temp.load_classic(pg_temp.flags('{"hidden_in_countries": ["ID", "KR"], "translator_name": "A Translator", "translator_died_year": 1900}'))
    like '%flags already right', 'a second run changes nothing');
select pg_temp.expect(pg_temp.load_classic(pg_temp.flags('{"mature_content": true}')
    || '{"title": "No Such Book", "source_url": "https://example.org/none"}') like '%not found, nothing to save',
  'a book that is not live is not created');
select pg_temp.expect(not exists (select 1 from public.stories where title = 'No Such Book'), 'no page was made');
\echo Every check passed.
rollback;
