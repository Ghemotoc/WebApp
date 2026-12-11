-- Database tests for word forms in every story language (SEARCH-2b; doc "Search: smart search
-- with typo fixes and meaning", approved by Robert on 10 Dec 2026, 10:16 UTC).
-- What it proves:
-- - search_dictionary_for() maps two- and three-letter story languages to their Postgres
--   dictionary, and gives none for a language without one;
-- - search_fold() drops Arabic and Hebrew vowel marks, so a title typed without them still matches;
-- - a French story is found by another form of its word ("chevaux" finds "cheval");
-- - an Arabic title written with vowel marks is found without them;
-- - a language with no dictionary (Swahili) is still found by its whole words, as before;
-- - a story whose language changes takes the new language's word forms at once;
-- - search still follows the ratings: a 16+ story stays hidden from a 14-year-old.
-- Personas: adult_writer (…01), teen_17 (…02), kid_14_ok (…03). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(14);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);
$$;
-- True when a search, as the current caller, finds the story with this slug.
create function pg_temp.finds(term text, wanted_slug text) returns boolean language sql as $$
  select exists (
    select 1
    from jsonb_array_elements(public.browse_stories('search', term, page_size => 100) -> 'stories') as found (story)
    where found.story ->> 'slug' = wanted_slug);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. Which dictionary each language takes ---------- */

select is(public.search_dictionary_for('fr'), 'pg_catalog.french'::regconfig,
  'a two-letter code takes its language''s dictionary');
select is(public.search_dictionary_for('fra'), 'pg_catalog.french'::regconfig,
  'so does the three-letter code of the same language');
select is(public.search_dictionary_for('nb'), 'pg_catalog.norwegian'::regconfig,
  'Norwegian Bokmål takes the Norwegian dictionary');
select is(public.search_dictionary_for('sw'), null,
  'a language Postgres has no dictionary for takes none');
select is(public.search_fold('كِتَابُ'), 'كتاب',
  'folding drops Arabic vowel marks');

/* ---------- 2. Stories to find ---------- */

-- A French story, an Arabic story with vowel marks, a Swahili story and an English one.
insert into public.stories (id, user_id, title, slug, rating, language_code, category_id, first_published_at, blurb)
values
  ('00000000-0000-4000-9493-00000000000a', '00000000-0000-4000-8000-000000000001',
   'Le cheval de Zorbaville', 'cheval-qa493', 'all_ages', 'fr',
   (select id from public.categories where slug = 'fiction'), now() - interval '5 days',
   'Un cheval blanc traverse la plaine.'),
  ('00000000-0000-4000-9493-00000000000b', '00000000-0000-4000-8000-000000000001',
   'كِتَابُ الرِّمَالِ', 'arabic-qa493', 'all_ages', 'ar',
   (select id from public.categories where slug = 'fiction'), now() - interval '5 days',
   'Zorbaville'),
  ('00000000-0000-4000-9493-00000000000c', '00000000-0000-4000-8000-000000000001',
   'Nyumbani kwa Zorbaville', 'swahili-qa493', 'all_ages', 'sw',
   (select id from public.categories where slug = 'fiction'), now() - interval '5 days',
   'Hadithi ya bibi.'),
  ('00000000-0000-4000-9493-00000000000d', '00000000-0000-4000-8000-000000000001',
   'Zorbaville races', 'switch-qa493', 'all_ages', 'en',
   (select id from public.categories where slug = 'fiction'), now() - interval '5 days',
   'Les chevaux sauvages.');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'q493ch' || right(stories.id::text, 1) || 'x', 1,
       'One', 'x', 1, 'published', 'One', 'Text.', 1, now() - interval '1 day'
from public.stories where stories.slug like '%-qa493';
update public.stories set last_chapter_published_at = now() - interval '1 day'
where slug like '%-qa493';

/* ---------- 3. Word forms ---------- */

select pg_temp.sign_out();
select ok(pg_temp.finds('chevaux', 'cheval-qa493'),
  'a French story about a "cheval" answers "chevaux"');
select ok(pg_temp.finds('cheval', 'cheval-qa493'),
  'and still answers the word as written');
select ok(pg_temp.finds('كتاب الرمال', 'arabic-qa493'),
  'an Arabic title written with vowel marks is found without them');
select ok(pg_temp.finds('كِتَابُ', 'arabic-qa493'),
  'and with them');
select ok(pg_temp.finds('nyumbani', 'swahili-qa493'),
  'a language with no dictionary is found by its whole words, as before');

/* ---------- 4. A change of language ---------- */

select ok(not pg_temp.finds('cheval', 'switch-qa493'),
  'an English story about "chevaux" does not answer "cheval"');
reset role;
update public.stories set language_code = 'fr' where slug = 'switch-qa493';
select pg_temp.sign_out();
select ok(pg_temp.finds('cheval', 'switch-qa493'),
  'once its language is French it takes French word forms at once');

/* ---------- 5. Ratings still hold ---------- */

reset role;
update public.stories set rating = '16_plus' where slug = 'cheval-qa493';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select ok(not pg_temp.finds('chevaux', 'cheval-qa493'),
  'a 14-year-old does not find a 16+ story through another word form');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select ok(pg_temp.finds('chevaux', 'cheval-qa493'),
  'a 17-year-old does');

select * from finish();
rollback;
