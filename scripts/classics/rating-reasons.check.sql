-- rating-reasons.check.sql: proves the pack's optional "rating_reasons" (S1-E5-22, 23 Dec 2026). A new
-- Adult book with a note and ["dark_themes"] gets dark_themes, never the site's sexual_content default;
-- a flags_only and a details_only row replace only an empty list or sexual_content alone; a reason
-- staff chose stays; a name the database doesn't know stops the part; a row without the field changes
-- nothing. Every step is run twice.
-- LOCAL Supabase only, from the repository root:
--   psql postgresql://postgres:postgres@127.0.0.1:54322/postgres -v ON_ERROR_STOP=1 -f scripts/classics/rating-reasons.check.sql
-- One transaction, rolled back at the end. Never on staging or production.
\set ON_ERROR_STOP on
begin;
\i scripts/classics/load-classic.sql
create function pg_temp.book(id text, title text, extra jsonb default '{}') returns jsonb language sql as $$
  select jsonb_build_object('id', id, 'title', title, 'author', 'Reasons Author', 'author_died', 1700,
    'language', 'en', 'kind', 'essay', 'category', 'non-fiction', 'rating', '16_plus', 'blurb', 'The blurb.',
    'source_title', 'Check', 'source_url', 'https://example.org/' || id, 'chapter_total', 1,
    'chapters', jsonb_build_array(jsonb_build_object('position', 1, 'title', 'One', 'body', 'The text.', 'kind', 'chapter')))
    || extra $$;
create function pg_temp.flags(id text, title text, extra jsonb) returns jsonb language sql as $$
  select jsonb_build_object('id', id, 'title', title, 'author', 'Reasons Author', 'author_died', 1700,
    'language', 'en', 'source_url', 'https://example.org/' || id, 'details_only', true, 'flags_only', true,
    'chapters', '[]'::jsonb) || extra $$;
create function pg_temp.reasons(title text) returns text language sql as $$
  select rating_reasons::text from public.stories where stories.title = $1 and deleted_at is null $$;
create function pg_temp.expect(ok boolean, what text) returns text language plpgsql as $$
begin if not ok then raise exception 'FAILED: %', what; end if; return 'ok: ' || what; end $$;
create temp table note as select jsonb_build_object('context_note', 'extremist_historical', 'rating', '18_plus',
  'context_note_views', jsonb_build_object('en', 'It argues for a thing.', 'ro', 'Pledează pentru un lucru.'),
  'rating_reasons', jsonb_build_array('dark_themes')) as v;

-- 1. A new Adult book with a note and the field.
select pg_temp.load_classic(pg_temp.book('rr-new', 'Reasons New', (select v from note)));
select pg_temp.expect(pg_temp.reasons('Reasons New') = '{dark_themes}', 'a new book gets dark_themes, not the default');
select pg_temp.load_classic(pg_temp.book('rr-new', 'Reasons New', (select v from note)));
select pg_temp.expect(pg_temp.reasons('Reasons New') = '{dark_themes}', 'a second run keeps it');

-- 2. A live 16+ book: a flags_only note row with the field replaces the default.
select pg_temp.load_classic(pg_temp.book('rr-live', 'Reasons Live'));
select pg_temp.expect(pg_temp.reasons('Reasons Live') = '{}', 'the live 16+ book starts with no reason');
select pg_temp.expect(pg_temp.load_classic(pg_temp.flags('rr-live', 'Reasons Live', (select v from note) - 'rating'))
  like '%flags saved', 'the flags_only row saves');
select pg_temp.expect(pg_temp.reasons('Reasons Live') = '{dark_themes}', 'flags_only: dark_themes, not sexual_content');
select pg_temp.expect(pg_temp.load_classic(pg_temp.flags('rr-live', 'Reasons Live', (select v from note) - 'rating'))
  like '%flags already right', 'a second flags_only run changes nothing');

-- 3. A live Adult book with only the default: a details_only row replaces it.
select pg_temp.load_classic(pg_temp.book('rr-default', 'Reasons Default', '{"rating": "18_plus"}'));
select pg_temp.expect(pg_temp.reasons('Reasons Default') = '{sexual_content}', 'the site default is there first');
select pg_temp.load_classic(pg_temp.book('rr-default', 'Reasons Default', '{"rating": "18_plus", "details_only": true, "rating_reasons": ["dark_themes"]}'));
select pg_temp.expect(pg_temp.reasons('Reasons Default') = '{dark_themes}', 'details_only replaces sexual_content alone');
select pg_temp.load_classic(pg_temp.book('rr-default', 'Reasons Default', '{"rating": "18_plus", "details_only": true, "rating_reasons": ["dark_themes"]}'));
select pg_temp.expect(pg_temp.reasons('Reasons Default') = '{dark_themes}', 'a second details_only run keeps it');

-- 4. A reason staff chose stays.
update public.stories set rating_reasons = '{graphic_violence,sexual_content}' where title = 'Reasons Default';
select pg_temp.load_classic(pg_temp.flags('rr-default', 'Reasons Default', '{"rating_reasons": ["dark_themes"]}'));
select pg_temp.expect(pg_temp.reasons('Reasons Default') = '{graphic_violence,sexual_content}', 'staff reasons are never replaced');
update public.stories set rating_reasons = '{nudity}' where title = 'Reasons Default';
select pg_temp.load_classic(pg_temp.flags('rr-default', 'Reasons Default', '{"rating_reasons": ["dark_themes"]}'));
select pg_temp.expect(pg_temp.reasons('Reasons Default') = '{nudity}', 'one staff reason is never replaced either');

-- 5. Without the field nothing changes.
select pg_temp.load_classic(pg_temp.book('rr-none', 'Reasons None', '{"rating": "18_plus"}'));
select pg_temp.load_classic(pg_temp.flags('rr-none', 'Reasons None', '{"mature_content": true}'));
select pg_temp.expect(pg_temp.reasons('Reasons None') = '{sexual_content}', 'without the field the site default stays');

-- 6. A name not on the list stops the part.
do $$ begin
  perform pg_temp.load_classic(pg_temp.flags('rr-live', 'Reasons Live', '{"rating_reasons": ["politics"]}'));
  raise exception 'FAILED: an unknown reason was taken';
exception when others then
  if sqlerrm like 'FAILED%' then raise; end if;
  if sqlerrm not like '%not on the database''s list%' then raise exception 'FAILED: wrong error: %', sqlerrm; end if;
end $$;
select pg_temp.expect(pg_temp.reasons('Reasons Live') = '{dark_themes}', 'the refused row changed nothing');

\echo Every check passed.
rollback;
