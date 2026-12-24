-- find-classic.check.sql: proves that two editions with one title and author both survive a load.
-- What it is for: on 19 Dec 2026 the loader took the French Hamlet for the English one and replaced
-- its text. This runs the real loader against stand-in tables and stops at the first wrong answer.
-- Who runs it: a person, in an EMPTY throwaway PostgreSQL database, from the repository root:
--   createdb classic_check && psql -d classic_check -v ON_ERROR_STOP=1 -f scripts/classics/find-classic.check.sql
-- Never on staging or production: it creates its own small public.stories and the rest.
\set ON_ERROR_STOP on
create type public.story_rating as enum ('all_ages', '18_plus');
create type public.classic_kind as enum ('play');
create table public.staff_roles (user_id uuid, role text, created_at timestamptz default now());
insert into public.staff_roles values (gen_random_uuid(), 'owner');
create table public.categories (id uuid default gen_random_uuid(), slug text);
insert into public.categories (slug) values ('plays'), ('fiction');
create table public.classic_authors (id uuid primary key default gen_random_uuid(), name text unique, died_year int, updated_at timestamptz);
create table public.stories (id uuid primary key default gen_random_uuid(), slug text, title text, blurb text, language_code text,
  category_id uuid, rating public.story_rating, classic_author_id uuid, deleted_at timestamptz,
  edition_of_story_id uuid, hidden_in_countries text[], context_note text, context_note_views jsonb, mature_content boolean, created_at timestamptz default clock_timestamp());
create table public.classic_works (story_id uuid primary key, kind public.classic_kind, original_language text, source_title text,
  source_url text, first_published_year int, added_by_user_id uuid, details_checked boolean, translator_name text,
  translator_died_year int, translation_rights text, anthem_kind text, flag_country text);
create table public.chapters (id uuid primary key default gen_random_uuid(), story_id uuid, user_id uuid, code text, position int,
  draft_title text, draft_body text, draft_saved_at timestamptz, word_count int, tell_followers boolean, kind text,
  status text default 'draft', published_title text, published_body text, published_word_count int, is_last boolean default false,
  unpublished_at timestamptz, deleted_at timestamptz);
create table public.tags (id uuid, status text, name text);
create table public.tag_names (tag_id uuid, locale text, name text);
create table public.chapter_revisions (chapter_id uuid, user_id uuid, created_by_user_id uuid, reason text, title text, body text);
create table public.audit_log (user_id uuid, action text, target_type text, target_id text, target_user_id uuid, reason text,
  before_values jsonb, after_values jsonb);
create function public.classics_account_id() returns uuid language sql as $$ select '00000000-0000-0000-0000-000000000001'::uuid $$;
create function public.normalise_letters_for(t text, l text) returns text language sql as 'select t';
create function public.normalise_romanian_letters(t text) returns text language sql as 'select t';
create function public.count_words(t text) returns int language sql as 'select 1';
create function public.chapter_code() returns text language sql as 'select md5(random()::text)';
create function public.check_chapter_text_for_language(t text, l text) returns text language sql as 'select t';
create function public.classic_story_category(d jsonb) returns uuid language sql as
  $$ select id from public.categories where slug = d ->> 'category_slug' $$;
create function public.classic_work_json(i uuid) returns jsonb language sql as 'select null::jsonb';
create function public.classic_upsert_story(i uuid, d jsonb, c uuid) returns uuid language sql as $$
  insert into public.stories (title, blurb, language_code, category_id, rating, classic_author_id)
  values (d ->> 'title', d ->> 'blurb', d ->> 'language_code', c, 'all_ages', (d ->> 'author_id')::uuid) returning id $$;
create function public.chapter_publish_now(c public.chapters) returns void language sql as $$
  update public.chapters set status = 'published', published_title = draft_title, published_body = draft_body where id = c.id $$;

create function public.set_classic_cover_colour(i uuid, colour text) returns boolean language sql as 'select false';

set check_function_bodies = off;
\ir load-classic.sql

-- One edition of a play, with the parts of it that tell editions apart.
create function pg_temp.edition(title text, language text, translator text, body text) returns jsonb language sql as $$
  select jsonb_strip_nulls(jsonb_build_object('title', title, 'author', 'William Shakespeare', 'author_died', 1616,
    'language', language, 'kind', 'play', 'category', 'plays', 'rating', 'all_ages', 'blurb', 'x',
    'source_title', 's', 'source_url', 'https://' || body, 'original_language', 'en', 'translator_name', translator,
    'translation_rights', case when translator is not null then 'public_domain' end,
    'chapter_total', 1, 'chapters', jsonb_build_array(jsonb_build_object('position', 1, 'title', 'Act 1', 'body', body)))) $$;
-- Stops the run when the answer is not the expected one.
create function pg_temp.expect(what text, answer text, wanted text) returns text language plpgsql as $$
begin
  if answer is distinct from wanted then raise exception 'WRONG: % (% instead of %)', what, answer, wanted; end if;
  return 'ok: ' || what;
end $$;
-- The live text of every edition of a title: language, translator and first chapter.
create function pg_temp.live(wanted text) returns text language sql as $$
  select string_agg(concat_ws('/', s.language_code, w.translator_name, c.published_body), ' ' order by s.created_at)
  from public.stories s join public.classic_works w on w.story_id = s.id
  join public.chapters c on c.story_id = s.id and c.deleted_at is null where s.title = wanted and s.deleted_at is null $$;

select pg_temp.load_classic(pg_temp.edition('Hamlet', 'en', null, 'english'));
select pg_temp.load_classic(pg_temp.edition('Hamlet', 'fr', 'François-Victor Hugo', 'french'));
select pg_temp.expect('a French and an English edition both survive', pg_temp.live('Hamlet'), 'en/english fr/François-Victor Hugo/french');
select pg_temp.load_classic(pg_temp.edition('Hamlet', 'en', null, 'english')), pg_temp.load_classic(pg_temp.edition('Hamlet', 'fr', 'François-Victor Hugo', 'french'));
select pg_temp.expect('a second run adds and changes nothing', pg_temp.live('Hamlet') || (select count(*) from public.chapter_revisions), 'en/english fr/François-Victor Hugo/french0');
select pg_temp.load_classic(pg_temp.edition('Hamlet', 'fr', 'Another Translator', 'other'));
select pg_temp.expect('two French translators both survive', pg_temp.live('Hamlet'), 'en/english fr/François-Victor Hugo/french fr/Another Translator/other');
select pg_temp.load_classic(pg_temp.edition('Macbeth', 'en', null, 'german by mistake'));
select pg_temp.load_classic(pg_temp.edition('Macbeth', 'de', 'Dorothea Tieck', 'german')), pg_temp.load_classic(pg_temp.edition('Macbeth', 'en', null, 'english'));
-- Step 3l (23 Dec 2026): the English line comes from another source than the page it finds, so the
-- source guard refuses it and the page keeps its text until a line names the source it replaces.
select pg_temp.expect('the source guard refuses an English line over a page from another source', pg_temp.live('Macbeth'), 'en/german by mistake de/Dorothea Tieck/german');
update public.classic_works set source_url = 'https://german', translator_name = 'Dorothea Tieck' where source_url = 'https://german by mistake';
select pg_temp.load_classic(pg_temp.edition('Macbeth', 'en', null, 'english') || '{"replaces_source":["https://german"]}');
select pg_temp.expect('a line that names the source it replaces gets the English text back beside the German', pg_temp.live('Macbeth'), 'en/english de/Dorothea Tieck/german');
select pg_temp.expect('the English play gets its own source and loses the German credit, the German keeps both',
  (select string_agg(concat_ws(' ', s.language_code, w.source_url, w.translator_name), ', ' order by s.created_at) from public.stories s
   join public.classic_works w on w.story_id = s.id where s.title = 'Macbeth'), 'en https://english, de https://german Dorothea Tieck');
select pg_temp.load_classic(pg_temp.edition('史記', 'zh', null, 'old')), pg_temp.load_classic(pg_temp.edition('史記', 'lzh', null, 'new') || '{"same_source_as":["https://old"]}');
select pg_temp.expect('a book retagged from zh to lzh is still the same book', pg_temp.live('史記'), 'lzh/new');
select pg_temp.load_classic(pg_temp.edition('Biblia', 'ron', null, 'old')), pg_temp.load_classic(pg_temp.edition('Biblia', 'ro', null, 'new') || '{"same_source_as":["https://old"]}');
select pg_temp.expect('a book loaded as ron is still the same book', pg_temp.live('Biblia'), 'ro/new');
select pg_temp.load_classic(pg_temp.edition('Hamlet', 'fr', 'Another Translator', 'other') || '{"withdraw":"test","chapters":[]}');
select pg_temp.expect('a withdrawal takes down only the edition it names',
  (select string_agg(coalesce(w.translator_name, 'english') || ' ' || c.status, ', ' order by s.created_at) from public.stories s
   join public.classic_works w on w.story_id = s.id join public.chapters c on c.story_id = s.id where s.title = 'Hamlet'),
  'english published, François-Victor Hugo published, Another Translator draft');
select pg_temp.load_classic(pg_temp.edition('Hidden', 'en', null, 'half')), pg_temp.load_classic(pg_temp.edition('Live', 'en', null, 'whole'));
select pg_temp.load_classic(pg_temp.edition('Hidden', 'en', null, 'half') || '{"withdraw":"test","chapters":[]}');
update public.stories set slug = 'hidden-' || md5(id::text) where slug is null;
select pg_temp.expect('a hidden book is deleted', pg_temp.load_classic(pg_temp.edition('Hidden', 'en', null, 'half') || jsonb_build_object('delete', 'test', 'hidden', true, 'chapters', '[]'::jsonb, 'address', (select slug from public.stories where title = 'Hidden'))), 'Hidden: deleted (1 chapters)');
select pg_temp.load_classic(pg_temp.edition('禮書', 'zh', null, 'half')), pg_temp.load_classic(pg_temp.edition('禮書', 'zh', null, 'half') || '{"withdraw":"test","chapters":[]}');
update public.stories set slug = 'hidden-' || md5(id::text) where slug is null;
select pg_temp.expect('a hidden book saved as zh is deleted by its lzh line', pg_temp.load_classic(pg_temp.edition('禮書', 'lzh', null, 'half') || jsonb_build_object('delete', 'test', 'hidden', true, 'chapters', '[]'::jsonb, 'address', (select slug from public.stories where title = '禮書' and deleted_at is null))), '禮書: deleted (1 chapters)');
select pg_temp.expect('a delete row with no address is refused', pg_temp.load_classic(pg_temp.edition('Live', 'en', null, 'whole') || '{"delete":"test","hidden":true,"chapters":[]}'), 'Live: NOT deleted, the row names no address');
select pg_temp.expect('a live book is never deleted as a hidden one', pg_temp.load_classic(pg_temp.edition('Live', 'en', null, 'whole') || jsonb_build_object('delete', 'test', 'hidden', true, 'chapters', '[]'::jsonb, 'address', (select slug from public.stories where title = 'Live'))), 'Live: NOT deleted, it is live');
select pg_temp.load_classic(pg_temp.edition('Mutual Aid', 'en', null, 'text') || '{"author":"Pyotr Kropotkin"}');
select pg_temp.load_classic(pg_temp.edition('Mutual Aid', 'en', null, 'text') || '{"author":"Peter Kropotkin","was_author":"Pyotr Kropotkin"}');
select pg_temp.expect('a corrected author name moves the book and adds no copy',
  (select string_agg(a.name, ', ') from public.stories s join public.classic_authors a on a.id = s.classic_author_id where s.title = 'Mutual Aid'), 'Peter Kropotkin');
-- LABELS-1 (Robert, 23 Dec 2026): a label fix renames the book it names and nothing else.
create function pg_temp.relabel(old_title text, new_title text, translator text, body text) returns jsonb language sql as $$
  select jsonb_strip_nulls(jsonb_build_object('title', new_title, 'was_title', old_title, 'author', 'William Shakespeare',
    'language', (select language_code from public.stories where title = old_title limit 1), 'translator_name', translator,
    'translator_died_year', 1900, 'translation_rights', 'public_domain', 'source_url', 'https://' || body,
    'details_only', true, 'labels_only', true, 'chapters', '[]'::jsonb)) $$;
select pg_temp.load_classic(pg_temp.edition('The Iliad (translated by Alexander Pope)', 'en', 'Alexander Pope', 'pope')),
  pg_temp.load_classic(pg_temp.edition('The Iliad', 'en', 'Samuel Butler', 'butler'));
select pg_temp.expect('a label fix renames the book', pg_temp.load_classic(pg_temp.relabel('The Iliad (translated by Alexander Pope)', 'The Iliad', 'Alexander Pope', 'pope')), 'The Iliad: label corrected');
select pg_temp.expect('two translations now share the title, each with its own text', pg_temp.live('The Iliad'), 'en/Alexander Pope/pope en/Samuel Butler/butler');
select pg_temp.expect('a second label run changes nothing', pg_temp.load_classic(pg_temp.relabel('The Iliad (translated by Alexander Pope)', 'The Iliad', 'Alexander Pope', 'pope')), 'The Iliad: label already right');
select pg_temp.expect('a label fix keeps the blurb', (select string_agg(blurb, ',') from public.stories where title = 'The Iliad'), 'x,x');
select pg_temp.expect('a label fix never adds a book', pg_temp.load_classic(pg_temp.relabel('Not Loaded (Somebody)', 'Not Loaded', null, 'none')), 'Not Loaded: not found, nothing to save');
select pg_temp.load_classic(pg_temp.edition('Stilla natt (Evers)', 'sv', null, 'evers')), pg_temp.load_classic(pg_temp.edition('Stilla natt (Mannström)', 'sv', null, 'mann'));
select pg_temp.load_classic(pg_temp.relabel('Stilla natt (Evers)', 'Stilla natt', 'Edvard Evers', 'evers')),
  pg_temp.load_classic(pg_temp.relabel('Stilla natt (Mannström)', 'Stilla natt', 'Carl Oscar Mannström', 'mann'));
select pg_temp.expect('two translations with no translator saved are told apart by their source, and get their credit',
  pg_temp.live('Stilla natt'), 'sv/Edvard Evers/evers sv/Carl Oscar Mannström/mann');
select pg_temp.load_classic(pg_temp.edition('Stilla natt', 'sv', 'A Third Translator', 'third'));
select pg_temp.expect('a work naming another translator is a book of its own', pg_temp.live('Stilla natt'),
  'sv/Edvard Evers/evers sv/Carl Oscar Mannström/mann sv/A Third Translator/third');
select pg_temp.load_classic(pg_temp.edition('Ilias (translated by Lang, Leaf and Myers)', 'en', 'Andrew Lang', 'lang'));
update public.classic_works set translator_died_year = 1912 where source_url = 'https://lang';
select pg_temp.expect('a credit the load wrote is completed with all the translators',
  pg_temp.load_classic(pg_temp.relabel('Ilias (translated by Lang, Leaf and Myers)', 'Ilias', 'Andrew Lang, Walter Leaf and Ernest Myers', 'lang')
    || '{"was_translator_name": "Andrew Lang", "translator_died_year": 1927}'), 'Ilias: label corrected');
select pg_temp.expect('the completed credit and its year', (select translator_name || ' ' || translator_died_year from public.classic_works
  where source_url = 'https://lang'), 'Andrew Lang, Walter Leaf and Ernest Myers 1927');
update public.classic_works set translator_name = 'Staff Name' where source_url = 'https://evers';
select pg_temp.load_classic(pg_temp.relabel('Stilla natt (Evers)', 'Stilla natt', 'Edvard Evers', 'evers') || '{"was_translator_name": "Somebody Else"}');
select pg_temp.expect('a credit staff changed is never replaced', (select translator_name from public.classic_works where source_url = 'https://evers'), 'Staff Name');
select pg_temp.load_classic(pg_temp.edition('Biblia (Wulfila)', 'got', 'Wulfila', 'goth'));
select pg_temp.expect('a credit the source does not give is removed',
  pg_temp.load_classic((pg_temp.relabel('Biblia (Wulfila)', 'Biblia', null, 'goth') - 'translator_died_year' - 'translation_rights') || '{"clear_translator_name": "Wulfila"}'), 'Biblia: label corrected');
select pg_temp.expect('the credit, year and rights are empty', (select coalesce(translator_name, '') || coalesce(translator_died_year::text, '') || coalesce(translation_rights, '')
  from public.classic_works where source_url = 'https://goth'), '');
select pg_temp.expect('a second clear changes nothing',
  pg_temp.load_classic((pg_temp.relabel('Biblia (Wulfila)', 'Biblia', null, 'goth') - 'translator_died_year' - 'translation_rights') || '{"clear_translator_name": "Wulfila"}'), 'Biblia: label already right');
-- The tags and atlas loaders hold the same search; their own copy finds the edition named too.
\ir tag-classic.sql
select pg_temp.expect('the tags loader finds the German Macbeth', (select language_code from public.stories where id = pg_temp.find_classic('{"author":"William Shakespeare","language":"de"}', array['Macbeth'])), 'de');
\ir load-classic-atlas.sql
select pg_temp.expect('the atlas loader finds the English Macbeth', (select language_code from public.stories where id = pg_temp.find_classic('{"author":"William Shakespeare","language":"en"}', array['Macbeth'])), 'en');
select 'all checks passed';
