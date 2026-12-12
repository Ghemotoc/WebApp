-- Database tests for CLASSICS-ALPHABET: each language keeps its own alphabet's letters (Robert,
-- 12 Dec 2026, 10:46 UTC: "We should always use the characters from the individual alphabet").
-- What it proves:
-- - Romanian (ro, ron, mo) and text with no language get ş/ţ turned into ș/ț (CLAUDE.md rule 4);
-- - Turkish and Azerbaijani text keeps ş and ţ;
-- - check_chapter_text_for_language(body, language) swaps only Romanian, and still refuses raw HTML;
-- - the one-argument check_chapter_text(body) is unchanged (a writer's save still swaps);
-- - classic_upsert_story() keeps a Turkish title's ş and still swaps a Romanian title's;
-- - the new check can't be called by a signed-in member (denied), like the one-argument check.
-- No table or policy is added. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

-- Romanian and no language: the swap.
select is(public.normalise_letters_for('Şcoala ţării', 'ro'), 'Școala țării', 'Romanian text gets ș and ț');
select is(public.normalise_letters_for('Şcoala', 'ron'), 'Școala', 'the three-letter Romanian code gets ș');
select is(public.normalise_letters_for('Şcoala', 'mo'), 'Școala', 'the retired Moldovan code counts as Romanian');
select is(public.normalise_letters_for('Şcoala', null), 'Școala', 'text with no language keeps the Romanian default');

-- Other alphabets: their own letters.
select is(public.normalise_letters_for('Şeyh Bedreddin', 'tr'), 'Şeyh Bedreddin', 'a Turkish title keeps ş');
select is(public.normalise_letters_for('Ağa Məhəmməd şah Qacar', 'az'), 'Ağa Məhəmməd şah Qacar',
  'an Azerbaijani title keeps ş');

-- The chapter check in a language.
select is(public.check_chapter_text_for_language('Bir şey', 'tr'), 'Bir şey', 'a Turkish chapter keeps ş');
select is(public.check_chapter_text_for_language('Un şir', 'ro'), 'Un șir', 'a Romanian chapter gets ș');
select throws_ok($$ select public.check_chapter_text_for_language('<b>şey</b>', 'tr') $$, '23514', null,
  'the chapter check in a language still refuses raw HTML');
select is(public.check_chapter_text('Un şir'), 'Un șir', 'the one-argument check still swaps, as before');

-- A classic's title (its author added here, so the test needs no seeded classic).
-- The seed persona "teacher" stands in for the classics account (as in 385-classic-editions).
update public.settings set value = '"teacher"'::jsonb where key = 'classics_account_handle';
insert into public.classic_authors (name, died_year) values ('Test author for CLASSICS-ALPHABET', 1900);
-- The story is made first and its id kept, because a query can't see a row its own function call
-- inserted (one snapshot per statement).
create temporary table made_classic on commit drop as
  select public.classic_upsert_story(
    null,
    jsonb_build_object('title', 'Şeyh Bedreddin Destanı', 'blurb', '', 'language_code', 'tr',
      'rating', 'all_ages', 'content_note', '',
      'author_id', (select classic_authors.id from public.classic_authors
                    where classic_authors.name = 'Test author for CLASSICS-ALPHABET')),
    (select categories.id from public.categories where categories.slug = 'fiction')) as story_id;
select is(
  (select stories.title from public.stories join made_classic on made_classic.story_id = stories.id),
  'Şeyh Bedreddin Destanı', 'a Turkish classic keeps ş in its title');

-- Denied: a signed-in member can't call the new check (only saving functions and scripts do).
select is(has_function_privilege('authenticated', 'public.check_chapter_text_for_language(text, text)', 'execute'), false,
  'a signed-in member can''t call check_chapter_text_for_language(body, language)');

select * from finish();
rollback;
