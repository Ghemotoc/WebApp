-- Database test: a passage of a poem keeps its lines (story S1-E5-20; Robert, 23 Dec 2026, 13:07 UTC:
-- "whenever you're getting out poems, make sure they look like that").
-- Covers:
-- - passage_with_lines(): a line break the writer set stays; in a poem or a play every line break
--   stays; prose wrapped over several lines stays one paragraph;
-- - landing_passage() for a visitor: a stanza comes with its lines and without its number, also when
--   only the chapter's layout says it is a poem; a song's indents stay;
-- - paragraph_excerpt(): a long stanza ends at the end of a line, long prose at 160 characters;
-- - writer_chapter_insights(): the line readers loved keeps its lines;
-- - quoted_passage_with_lines(): a saved quote finds its lines again, prose and changed words don't;
-- - denied: the helpers stay closed to visitors and members.
begin;

create extension if not exists pgtap with schema extensions;

select plan(20);

/* ---------- 1. Which line breaks stay ---------- */

select is(public.passage_with_lines(E'First  line  \nSecond line\\\nThird', false), E'First line\nSecond line\nThird',
  'a line break the writer set stays, whether stored as two spaces or as a backslash');
select is(public.passage_with_lines(E'Prose that was\nwrapped in its file.', false), 'Prose that was wrapped in its file.',
  'prose wrapped over two lines stays one line');
select is(public.passage_with_lines(E'First line\nSecond line', true), E'First line\nSecond line',
  'in a chapter laid out as a poem or a play every line break stays');
select is(public.passage_with_lines(E'Out  \n\u00a0\u00a0\u00a0\u00a0In', false), E'Out\n\u00a0\u00a0\u00a0\u00a0In',
  'a line keeps its indent');
select is(public.passage_with_lines(null, true), '', 'no words give an empty passage');

/* ---------- 2. The passage visitors see ---------- */

-- Only this test's classic may be picked: the seed's own classics are set aside for the test.
update public.stories set hidden_in_countries = array['ZZ'] where classic_author_id is not null;
insert into public.classic_authors (name, died_year) values ('Poem Author 644', 1890);
insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
  completion_status, rating, first_published_at, last_chapter_published_at, genre_slugs, classic_author_id)
values ('00000000-0000-4000-8000-000000000001', 'poem-644', 'Poem 644', 'x', 'en',
  (select id from public.categories where slug = 'poetry'), 'completed', 'all_ages', now(), now(), array['lyric_poetry'],
  (select id from public.classic_authors where name = 'Poem Author 644'));
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select '64400000-0000-4000-8000-000000000001', id, user_id, 'poem6440', 1, 'One', 'x', 1, 'published', 'One',
  E'### The river\n\nII  \nThe river runs beside the mill  \nand carries *every* boat away  \nuntil the evening bell is still.',
  17, now()
from public.stories where slug = 'poem-644';
-- A new chapter of a poetry book is laid out as a poem; this one is prose at first, so only the
-- line breaks set in the text can say it is verse.
update public.chapters set layout = 'prose', is_poem = false where code = 'poem6440';

set local role anon;
select is(public.landing_passage('en', null) ->> 'passage',
  E'The river runs beside the mill\nand carries every boat away\nuntil the evening bell is still.',
  'allowed: a visitor gets the stanza with its lines, without its number and its Markdown marks');
reset role;

update public.chapters
set published_body = E'The river runs beside the mill\nand carries every boat away\nuntil the evening bell is still.'
where code = 'poem6440';
set local role anon;
select is(public.landing_passage('en', null) ->> 'passage',
  'The river runs beside the mill and carries every boat away until the evening bell is still.',
  'the same words in a prose chapter, wrapped in the file, are one paragraph');
reset role;
update public.chapters set layout = 'poem', is_poem = true where code = 'poem6440';
set local role anon;
select is(public.landing_passage('en', null) ->> 'passage',
  E'The river runs beside the mill\nand carries every boat away\nuntil the evening bell is still.',
  'and in a chapter laid out as a poem they keep their lines');
select throws_ok($$ select * from public.landing_paragraphs('x', true) $$, '42501', null,
  'denied: a visitor can''t call landing_paragraphs()');
select throws_ok($$ select public.passage_with_lines('x', true) $$, '42501', null,
  'denied: a visitor can''t call passage_with_lines()');
reset role;

/* ---------- 3. Lines readers loved ---------- */

select is(public.paragraph_excerpt(repeat('a', 100) || E'  \n' || repeat('b', 80), false), repeat('a', 100),
  'a stanza that is too long ends at the end of a line');
select is(public.paragraph_excerpt(repeat('a', 160) || E'  \n' || repeat('b', 80), false), repeat('a', 160),
  'a line that ends exactly at the limit stays whole');
select is(char_length(public.paragraph_excerpt(repeat('word ', 60), false)), 160,
  'long prose is cut at 160 characters, as before');
insert into public.paragraph_shares (chapter_id, paragraph_key, shared_on, total)
select '64400000-0000-4000-8000-000000000001', public.paragraph_key_of(blocks.block_text), current_date, 6
from public.chapters, lateral public.chapter_blocks(chapters.published_body) as blocks
where chapters.code = 'poem6440';
select is(public.writer_loved_lines('64400000-0000-4000-8000-000000000001',
    '00000000-0000-4000-8000-000000000001') -> 0 ->> 'excerpt',
  E'The river runs beside the mill\nand carries every boat away\nuntil the evening bell is still.',
  'the writer sees the loved stanza with its lines');

/* ---------- 4. Quotes saved before ---------- */

select is(public.quoted_passage_with_lines('evening bell (at last) is still. The boats',
    E'x\n\nuntil the *evening*  \nbell (at last) is still.\n\nThe boats  \ncome home', 2, 3, false),
  E'evening\nbell (at last) is still.\n\nThe boats',
  'a saved quote gets back its lines and the empty line between stanzas');
select is(public.quoted_passage_with_lines('One paragraph. Another one.',
    E'One paragraph.\n\nAnother one.', 1, 2, false), null,
  'a quote of prose is left alone');
select is(public.quoted_passage_with_lines('words the writer took out', E'First line  \nSecond line', 1, 1, false), null,
  'so is a quote whose words are no longer in the chapter');
select is(public.quoted_passage_with_lines('.* line', E'First line  \nSecond line', 1, 1, false), null,
  'signs in a quote match only themselves');

set local role authenticated;
select throws_ok($$ select public.quoted_passage_with_lines('x', 'x', 1, 1, true) $$, '42501', null,
  'denied: a member can''t call quoted_passage_with_lines()');
select throws_ok($$ select public.paragraph_excerpt('x', true) $$, '42501', null,
  'denied: a member can''t call paragraph_excerpt()');
reset role;

select * from finish();
rollback;
