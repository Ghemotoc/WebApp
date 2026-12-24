-- Database test: American spelling (S1-E18-19).
-- What it proves: the two genres, the mood and the tags have their American names and their old keys;
-- a tag typed or opened in the old spelling is the same tag; search finds both spellings of a word;
-- no English text visitors read has a British word left; the helpers are for the server only.
-- Personas: adult_writer (…01), who tags a story. Test data: the seed, changed only inside this
-- transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(21);

/* ---------- 1. Names ---------- */

select is((select array_agg(name_en order by slug) from public.genres where slug in ('cosy_fantasy', 'cosy_mystery')),
  array['Cozy fantasy', 'Cozy mystery'], 'the two genres say Cozy and keep their keys');
select is((select name_en from public.moods where slug = 'cosy'), 'Cozy', 'so does the mood');
select is((select count(*)::integer from public.tags where normalised_name in ('humour', 'honour', 'neighbours')), 0,
  'no tag keeps the old spelling');
select is((select array_agg(name) from public.tag_names where language_code = 'en' and normalised_name in ('humor', 'humour')), array['Humor'],
  'the tag''s English name is Humor');

/* ---------- 2. One word, two spellings ---------- */

select is(public.english_spellings('cosy grey book'), array['cosy grey book', 'cozy gray book'],
  'a British text comes back with its American spelling');
select is(public.english_spellings('color'), array['color', 'colour'], 'and an American word with its British one');
select is(public.english_spellings('programmer'), array['programmer'], 'another word that only starts the same stays alone');
select is(public.english_spellings('catalogue programme'), array['catalogue programme', 'catalog program'],
  'a British word is not made British twice');
select ok(to_tsvector('english', 'a story about colour') @@ public.search_query('color'), 'a search for color finds colour');
select ok(to_tsvector('english', 'a cozy story') @@ public.search_query('cosy'), 'a search for cosy finds cozy');
select ok(not to_tsvector('english', 'a story about ships') @@ public.search_query('color'), 'and nothing else');
select is((select count(distinct filter_value)::integer from public.search_filter_words()
           where phrase in ('cosy mystery', 'cozy mystery')), 1, 'both spellings of a genre filter by the same genre');

/* ---------- 3. Tags ---------- */

select is(public.tag_for_name('humour'), public.tag_for_name('Humor'), 'a writer who types humour gets the tag Humor');
create temporary table tags_before on commit drop as select count(*)::integer as how_many from public.tags;
select lives_ok($$select public.set_story_tags(
    (select id from public.stories where user_id = '00000000-0000-4000-8000-000000000001' and deleted_at is null limit 1),
    '00000000-0000-4000-8000-000000000001', array['humour'])$$, 'a writer saves the tag in the old spelling');
select is((select count(*)::integer from public.tags), (select how_many from tags_before), 'and no second tag is made');
select is(public.story_list_search_head('tag', 'Humour') ->> 'key', 'Humor',
  'the old address finds the tag under its new name, so the server can forward it');
select is((select count(*)::integer from public.sitemap_entries() as entry where entry::text ~* 'discover/t/(humour|honour)'), 0,
  'the sitemap lists no old address');

/* ---------- 4. Page texts ---------- */

select is((select count(*)::integer from public.website_content('help_page', null, 'en') as shown
           where shown.content::text ~* '\m(colour|centre|grey|pupil|neighbour|straight away|licence|tick\M|personalis)'), 0,
  'no Help page has a British word');
select is((select count(*)::integer from public.website_content('guide', null, 'en') as shown
           where shown.content::text ~* '\m(colour|centre|grey|neighbour|rumour|realises)'), 0, 'no guide either');
select is((select count(*)::integer from public.support_canned_replies where body_en ~* '\m(licence|colour|centre)'), 0,
  'nor a ready answer');

/* ---------- 5. For the server only ---------- */

select ok(not has_function_privilege('anon', 'public.english_spellings(text)', 'execute')
  and not has_function_privilege('authenticated', 'public.english_spellings(text)', 'execute')
  and not has_function_privilege('anon', 'public.english_spelling_pairs()', 'execute')
  and not has_function_privilege('authenticated', 'public.search_like_patterns(text)', 'execute'),
  'visitors and members can''t call the helpers');

select * from finish();
rollback;
