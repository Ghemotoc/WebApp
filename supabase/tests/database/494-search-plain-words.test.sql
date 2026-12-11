-- Database tests for plain words read as filters (SEARCH-2c; doc "Search: smart search with typo
-- fixes and meaning", approved by Robert on 10 Dec 2026, 10:16 UTC; board A08b).
-- What it proves:
-- - "finished fantasy in french about dragons" is read as Completed, Fantasy and French, with
--   "dragons" left to search for and the joining words marked;
-- - the longest phrase wins: "young adult fantasy" is one genre, not a genre and a rating;
-- - one filter of each kind: a second genre word stays a word to search for;
-- - Romanian words are read too ("povești fantasy terminate");
-- - a search with no filter word, or with nothing but joining words, is not read (null);
-- - a title match wins: when a story the reader may see has the whole search as its title, the
--   search is not read as filters;
-- - visitors and members may call understand_search(); its word list is not callable directly.
-- Personas: adult_writer (…01). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(17);

-- The parts of a reading as "kind:value" (or "kind:text" for words), in the order typed.
create function pg_temp.parts_of(term text) returns text language sql as $$
  select string_agg(
           (part ->> 'kind') || ':' || coalesce(part ->> 'value', part ->> 'text'), ' '
           order by place)
  from jsonb_array_elements(public.understand_search(term) -> 'parts')
    with ordinality as parts (part, place);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);

/* ---------- 1. A search in plain words ---------- */

select is(pg_temp.parts_of('finished fantasy in french about dragons'),
  'completion:completed genre:fantasy filler:in language:fr filler:about words:dragons',
  'a search in plain words is read as status, genre and language, with the rest to search for');
select is(
  public.understand_search('finished fantasy in french about dragons') #>> '{parts,1,text}',
  'fantasy',
  'each part keeps the words as typed');
select is(pg_temp.parts_of('Young Adult Fantasy dragons'),
  'genre:ya_fantasy words:dragons',
  'the longest phrase wins: "young adult fantasy" is one genre');
select is(pg_temp.parts_of('fantasy romance horror'),
  'genre:fantasy_romance words:horror',
  'one genre only: a second genre word stays a word to search for');
select is(pg_temp.parts_of('povești fantasy terminate'),
  'filler:povești genre:fantasy completion:completed',
  'Romanian words are read too');
select is(pg_temp.parts_of('ongoing mysteries for adults'),
  'completion:ongoing genre:mystery rating:18_plus',
  'an English plural names its genre, and "for adults" names a rating');
select is(pg_temp.parts_of('poezii scurte despre mare'),
  'category:poetry length:short filler:despre words:mare',
  'a category and a length are read, and "mare" is searched for (doc, SEARCH-2c)');
select is(pg_temp.parts_of('completed fantasy stories in French'),
  'completion:completed genre:fantasy filler:stories filler:in language:fr',
  'every word is a filter or a joining word, so no words are left to search for (doc, SEARCH-2c)');
select is(pg_temp.parts_of('science fiction plays'),
  'genre:science_fiction category:plays',
  'a two-word genre wins over the category word inside it');

/* ---------- 2. Nothing to read ---------- */

select is(public.understand_search('dragons'), null,
  'a search with no filter word is not read');
select is(public.understand_search('the dragons of the north'), null,
  'nor is one with only joining words and plain words');
select is(public.understand_search('f'), null,
  'nor a single letter');

/* ---------- 3. A title match wins ---------- */

reset role;
insert into public.stories (id, user_id, title, slug, rating, language_code, category_id, first_published_at, blurb)
values ('00000000-0000-4000-9494-00000000000a', '00000000-0000-4000-8000-000000000001',
        'Fantasy in French', 'title-qa494', 'all_ages', 'en',
        (select id from public.categories where slug = 'fiction'), now() - interval '5 days',
        'A title that reads like filters.');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9494-00000000000a', '00000000-0000-4000-8000-000000000001', 'q494chap', 1,
        'One', 'x', 1, 'published', 'One', 'Text.', 1, now() - interval '1 day');
update public.stories set last_chapter_published_at = now() - interval '1 day'
where slug = 'title-qa494';
select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);

select is(public.understand_search('fantasy in french'), null,
  'a search that is the title of a story the reader may see stays a title search');
select isnt(public.understand_search('fantasy in french dragons'), null,
  'more words than the title are read as filters again');

/* ---------- 4. Who may call it ---------- */

reset role;
select ok(has_function_privilege('anon', 'public.understand_search(text)', 'execute'),
  'visitors may read a search');
select ok(has_function_privilege('authenticated', 'public.understand_search(text)', 'execute'),
  'members may read a search');
select ok(not has_function_privilege('anon', 'public.search_filter_words()', 'execute'),
  'the word list itself is not callable from the site');

select * from finish();
rollback;
