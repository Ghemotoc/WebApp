-- Local test of load-classic.sql (1 Jan 2027): the move guard (Step 3m), the 200-sign chapter titles of Step 4,
-- the line-end patches without a revision (Step 1b3, "no_revision": "line_ends") and chapter titles found by a
-- book's details instead of its address. Run against a local or test database only:
--   psql <url> -q -f scripts/classics/tests/move-guard-line-ends-test.sql ; everything is rolled back.
-- The books are made up for the test. Every line that starts with TEST should end in "true"; a refused call
-- prints its error and the TEST line after it, which would say false, is never reached.
--  1 a clean book whose text moves (3 chapters folded to 2) loads;
--  2-5 a book with a like, a comment, a reading place or a comment on chosen words from the first moved chapter
--      on is skipped whole (3 chapters stay, texts unchanged, the like and the rest still there), named by its
--      title only, and the next book in the same run still loads;
--  6 a like before "moves_from" doesn't stop the book;
--  7 a chapter title of 190 signs is kept whole;
--  8 a line-end patch joins the line, keeps no revision and writes its audit row;
--  9 a change that isn't a line end inside a paragraph (a space before it, a list after it, a chosen-words
--    comment, Chinese) is refused or skipped as the rule says;
-- 10 chapter titles found by title, author and language, without an address;
-- 11 a row that folds one chapter and adds another keeps the count: with "moves_from" it loads clean, passes a
--    second run, and a like from "moves_from" on skips it;
-- 12 a like between two parts of one book: the later part stops the run with "half moved";
-- 13 a new book in two parts with a reading place after part 1: part 2 only adds chapters and loads.
\set ON_ERROR_STOP off
begin;
-- A fresh test database has no classics account: the test writer takes its handle (coordinator, 1 Jan 2027).
update public.profiles set handle = (select value #>> '{}' from public.settings where key = 'classics_account_handle')
  where id = (select id from public.profiles where handle = 'adult_writer' limit 1);
set local classics.skip_writer_rank = 'on';
\i scripts/classics/load-classic.sql
create temp table reader as select p.id from public.profiles p where p.id <> public.classics_account_id() limit 1;
create temp table answers (n int, answer text);
create or replace function pg_temp.book(name text, bodies text[], extra jsonb default '{}'::jsonb) returns jsonb
language sql as $b$
  select jsonb_build_object('title', name, 'author', 'Test Author Moveguard', 'author_died', 1850, 'language', 'en',
    'kind', 'novel', 'first_published', 1840, 'source_title', 'Test', 'source_url', 'https://example.org/' || md5(name),
    'category', 'fiction', 'rating', '13_plus', 'blurb', 'A made-up book for the loader test.',
    'chapter_total', array_length(bodies, 1),
    'chapters', (select jsonb_agg(jsonb_build_object('position', i, 'title', 'Chapter ' || i, 'body', bodies[i]) order by i)
                 from generate_subscripts(bodies, 1) i)) || extra;
$b$;
create or replace function pg_temp.story(name text) returns uuid language sql as $s$
  select id from public.stories where title = name and deleted_at is null limit 1;
$s$;
create or replace function pg_temp.live(name text) returns int language sql as $l$
  select count(*)::int from public.chapters where story_id = pg_temp.story(name) and deleted_at is null and status = 'published';
$l$;
create or replace function pg_temp.texts(name text) returns text language sql as $t$
  select md5(string_agg(coalesce(published_body, ''), '#' order by position)) from public.chapters
  where story_id = pg_temp.story(name) and deleted_at is null;
$t$;
-- three chapters each; the first load makes the books
create temp table b3 (bodies text[]);
insert into b3 values (array['The first chapter tells of a long road and a small house by the river.',
  'The second chapter ends with a letter that the old man wrote to his son.',
  'JOHN. The third piece is only the signature and the last words of the letter.']);
select pg_temp.load_classic(pg_temp.book(n, (select bodies from b3)))
from unnest(array['Moveguard Test Clean', 'Moveguard Test Like', 'Moveguard Test Comment', 'Moveguard Test Place',
  'Moveguard Test Quote', 'Moveguard Test Next', 'Moveguard Test Early', 'Moveguard Test Lines', 'Moveguard Test Chinese',
  'Moveguard Test Same', 'Moveguard Test Same Like', 'Moveguard Test Half']) n;
-- one of the four on chapter 3, one like on chapter 1 of "Early"
insert into public.chapter_likes (user_id, chapter_id)
  select (select id from reader), id from public.chapters where story_id = pg_temp.story('Moveguard Test Like') and position = 3;
insert into public.comments (user_id, chapter_id, body)
  select (select id from reader), id, 'A comment.' from public.chapters where story_id = pg_temp.story('Moveguard Test Comment') and position = 3;
insert into public.reading_positions (user_id, story_id, chapter_id, percent, device_kind)
  select (select id from reader), story_id, id, 40, 'phone' from public.chapters where story_id = pg_temp.story('Moveguard Test Place') and position = 3;
insert into public.comments (user_id, chapter_id, body, paragraph_key, paragraph_number, quote_text, quote_start_offset,
    quote_end_block, quote_end_key, quote_end_offset)
  select (select id from reader), id, 'On these words.', 'p1', 1, 'signature', 20, 1, 'p1', 29
  from public.chapters where story_id = pg_temp.story('Moveguard Test Quote') and position = 3;
insert into public.chapter_likes (user_id, chapter_id)
  select (select id from reader), id from public.chapters where story_id = pg_temp.story('Moveguard Test Early') and position = 1;
create temp table before as select n, pg_temp.texts(n) as t from unnest(array['Moveguard Test Like', 'Moveguard Test Comment',
  'Moveguard Test Place', 'Moveguard Test Quote']) n;
-- the folded row: chapter 3 goes back into chapter 2, its first line a line of the text again
create temp table b2 (bodies text[]);
insert into b2 values (array['The first chapter tells of a long road and a small house by the river.',
  'The second chapter ends with a letter that the old man wrote to his son.' || E'\n\n' || 'Chapter 3' || E'\n\n'
  || 'JOHN. The third piece is only the signature and the last words of the letter.']);
insert into answers select 1, pg_temp.load_classic(pg_temp.book('Moveguard Test Clean', (select bodies from b2), '{"moves_from": 2}'));
select 'TEST 1 clean book folded to 2 chapters: ' || (pg_temp.live('Moveguard Test Clean') = 2)::text;
insert into answers select 2, pg_temp.load_classic(pg_temp.book('Moveguard Test Like', (select bodies from b2), '{"moves_from": 2}'));
insert into answers select 3, pg_temp.load_classic(pg_temp.book('Moveguard Test Comment', (select bodies from b2), '{"moves_from": 2}'));
insert into answers select 4, pg_temp.load_classic(pg_temp.book('Moveguard Test Place', (select bodies from b2), '{"moves_from": 2}'));
insert into answers select 5, pg_temp.load_classic(pg_temp.book('Moveguard Test Quote', (select bodies from b2), '{"moves_from": 2}'));
insert into answers select 55, pg_temp.load_classic(pg_temp.book('Moveguard Test Next', (select bodies from b2), '{"moves_from": 2}'));
select 'TEST ' || answers.n || ' skipped and named: ' || (answer like '%: skipped by the move guard')::text
  || ', 3 chapters stay: ' || (pg_temp.live(b.n) = 3)::text || ', texts unchanged: ' || (pg_temp.texts(b.n) = b.t)::text
  from answers join before b on b.n = case answers.n when 2 then 'Moveguard Test Like' when 3 then 'Moveguard Test Comment'
    when 4 then 'Moveguard Test Place' when 5 then 'Moveguard Test Quote' end where answers.n between 2 and 5;
select 'TEST 2-5 the answer names no count and no kind: ' || bool_and(answer like 'Moveguard Test %: skipped by the move guard' and answer !~ '[0-9]')::text from answers where n between 2 and 5;
select 'TEST 2-5 the members'' things stay: ' || ((select count(*) from public.chapter_likes l join public.chapters c on c.id = l.chapter_id
  where c.story_id in (pg_temp.story('Moveguard Test Like'))) = 1 and (select count(*) from public.comments m join public.chapters c on c.id = m.chapter_id
  where c.story_id in (pg_temp.story('Moveguard Test Comment'), pg_temp.story('Moveguard Test Quote'))) = 2
  and (select count(*) from public.reading_positions where story_id = pg_temp.story('Moveguard Test Place')) = 1)::text;
select 'TEST 2-5 the next book in the same run loads: ' || (pg_temp.live('Moveguard Test Next') = 2)::text;
insert into answers select 6, pg_temp.load_classic(pg_temp.book('Moveguard Test Early', (select bodies from b2), '{"moves_from": 2}'));
select 'TEST 6 a like before the moved chapters does not stop it: ' || (pg_temp.live('Moveguard Test Early') = 2)::text;
-- 7: a long title, same chapter count (no move)
select pg_temp.load_classic(pg_temp.book('Moveguard Test Next', (select bodies from b2)) #- '{chapters,0,title}'
  || jsonb_build_object('chapters', jsonb_build_array(jsonb_build_object('position', 1, 'title', repeat('Long title ', 17) || 'end',
     'body', (select bodies[1] from b2)))));
select 'TEST 7 a 190-sign title kept whole: ' || (published_title = repeat('Long title ', 17) || 'end')::text
  from public.chapters where story_id = pg_temp.story('Moveguard Test Next') and position = 1;
-- 8: a line end inside a paragraph
update public.chapters set published_body = 'The road ran on past the mill  ' || E'\n' || 'and into the wood, where nobody went.',
  draft_body = 'The road ran on past the mill  ' || E'\n' || 'and into the wood, where nobody went.'
  where story_id = pg_temp.story('Moveguard Test Lines') and position in (1, 2);
create or replace function pg_temp.line_patch(name text, pos int, at int, lang text default 'en') returns jsonb language sql as $p$
  select jsonb_build_object('title', name, 'author', 'Test Author Moveguard', 'language', lang, 'source_url', 'https://example.org/' || md5(name),
    'no_revision', 'line_ends', 'chapters', '[]'::jsonb, 'patch', jsonb_build_array(jsonb_build_object('position', pos,
    'before_md5', md5(c.published_body), 'after_md5', md5(overlay(c.published_body placing ' ' from at + 1 for 3)),
    'changes', jsonb_build_array(jsonb_build_array(at, E'  \n', ' ')))))
  from public.chapters c where c.story_id = pg_temp.story(name) and c.position = pos and c.deleted_at is null;
$p$;
create temp table revs as select count(*) as n from public.chapter_revisions r join public.chapters c on c.id = r.chapter_id
  where c.story_id = pg_temp.story('Moveguard Test Lines');
select pg_temp.load_classic(pg_temp.line_patch('Moveguard Test Lines', 1, strpos('The road ran on past the mill  ', '  ') - 1));
select 'TEST 8 joined: ' || (published_body = 'The road ran on past the mill and into the wood, where nobody went.')::text
  from public.chapters where story_id = pg_temp.story('Moveguard Test Lines') and position = 1;
select 'TEST 8 no revision kept: ' || ((select count(*) from public.chapter_revisions r join public.chapters c on c.id = r.chapter_id
  where c.story_id = pg_temp.story('Moveguard Test Lines')) = (select n from revs))::text;
select 'TEST 8 audit row: ' || exists (select 1 from public.audit_log where target_id = pg_temp.story('Moveguard Test Lines')::text
  and reason = 'Line ends inside paragraphs joined from the pack, no revision kept')::text;
-- 9: refused or skipped
savepoint s1;
update public.chapters set published_body = 'The road ran on past the mill   ' || E'\n' || 'and into the wood.',
  draft_body = 'The road ran on past the mill   ' || E'\n' || 'and into the wood.'
  where story_id = pg_temp.story('Moveguard Test Lines') and position = 2;
select pg_temp.load_classic(pg_temp.line_patch('Moveguard Test Lines', 2, strpos('The road ran on past the mill   ', '   ')));
select 'TEST 9 a space before it is refused: false';
rollback to savepoint s1;
update public.chapters set published_body = 'The road ran on past the mill  ' || E'\n' || '- and a list line.',
  draft_body = 'The road ran on past the mill  ' || E'\n' || '- and a list line.'
  where story_id = pg_temp.story('Moveguard Test Lines') and position = 3;
savepoint s2;
select pg_temp.load_classic(pg_temp.line_patch('Moveguard Test Lines', 3, strpos('The road ran on past the mill  ', '  ') - 1));
select 'TEST 9 a list after it is refused: false';
rollback to savepoint s2;
select 'TEST 9 a list after it is refused, the text stays: ' || (published_body like '%  ' || E'\n' || '- and%')::text
  from public.chapters where story_id = pg_temp.story('Moveguard Test Lines') and position = 3;
insert into public.comments (user_id, chapter_id, body, paragraph_key, paragraph_number, quote_text, quote_start_offset,
    quote_end_block, quote_end_key, quote_end_offset)
  select (select id from reader), id, 'On these words.', 'p1', 1, 'road', 4, 1, 'p1', 8
  from public.chapters where story_id = pg_temp.story('Moveguard Test Lines') and position = 2;
insert into answers select 9, pg_temp.load_classic(pg_temp.line_patch('Moveguard Test Lines', 2, strpos('The road ran on past the mill  ', '  ') - 1));
select 'TEST 9 a chapter with a comment on chosen words is skipped and named: '
  || (answer like '%; chapter 2 skipped')::text from answers where n = 9;
-- 9: the sign before and the next line (Quinn, 1 Jan 2027): refused after a hyphen, dash or soft hyphen, and
-- before "1. a", "1\. Etimologia", "\- a", "***" and "---"; accepted before "and so" and "*word* then".
create temp table starts (k int, before text, after text, refused boolean);
insert into starts values (1, 'x', '1. a list line', true), (2, 'x', '1\. Etimologia of the word', true), (3, 'x', '\- a line', true),
  (4, 'x', '***', true), (5, 'x', '---', true), (6, 'x', 'and so the road ran on', false), (7, 'x', '*word* then the road', false),
  (8, '-', 'and so on', true), (9, U&'\2014', 'and so on', true), (10, U&'\00AD', 'and so on', true), (11, 'x', '| a table', true),
  (12, 'x', '* * *', true), (13, 'x', '===' || E'\n' || 'and so', true), (14, 'x', '2) second', true);
create temp table start_answers (k int, refused boolean);
do $starts$
declare one record;
begin
  for one in select * from starts order by k loop
    update public.chapters set published_body = 'The road ran on past the mill an' || one.before || '  ' || E'\n' || one.after,
      draft_body = 'The road ran on past the mill an' || one.before || '  ' || E'\n' || one.after
      where story_id = pg_temp.story('Moveguard Test Lines') and position = 3;
    begin
      perform pg_temp.load_classic(pg_temp.line_patch('Moveguard Test Lines', 3, char_length('The road ran on past the mill an' || one.before)));
      insert into start_answers values (one.k, false);
    exception when others then
      insert into start_answers values (one.k, true);
    end;
  end loop;
end $starts$;
select 'TEST 9 line start ' || s.k || ' (' || left(replace(s.after, E'\n', ' '), 14) || ', after "' || s.before || '"): '
  || (a.refused = s.refused)::text from starts s join start_answers a using (k) order by s.k;
update public.stories set language_code = 'zh' where id = pg_temp.story('Moveguard Test Chinese');
savepoint s3;
select pg_temp.load_classic(pg_temp.line_patch('Moveguard Test Chinese', 1, 10, 'zh'));
select 'TEST 9 Chinese is refused: false';
rollback to savepoint s3;
select 'TEST 9 Chinese is refused, the text stays: ' || (pg_temp.live('Moveguard Test Chinese') = 3)::text;
-- 10: titles without an address
select pg_temp.chapter_title_by_address(jsonb_build_object('title', 'Moveguard Test Early', 'author', 'Test Author Moveguard',
  'language', 'en', 'reason', 'test', 'chapters', jsonb_build_array(jsonb_build_object('number', 2, 'from', 'Chapter 2',
  'to', 'Part One, Chapter 2'))));
select 'TEST 10 title found by the book''s details: ' || (published_title = 'Part One, Chapter 2')::text
  from public.chapters where story_id = pg_temp.story('Moveguard Test Early') and position = 2 and deleted_at is null;
-- 11: same count, a fold and an added chapter
create temp table b3x (bodies text[]);
insert into b3x values (array[(select bodies[1] from b3), (select bodies[2] from b2), 'An added chapter that the download had missed.']);
insert into answers select 11, pg_temp.load_classic(pg_temp.book('Moveguard Test Same', (select bodies from b3x), '{"moves_from": 2}'));
select 'TEST 11 same count, folded and added: ' || ((select published_body from public.chapters where story_id = pg_temp.story('Moveguard Test Same')
  and position = 3 and deleted_at is null) = (select bodies[3] from b3x))::text;
insert into answers select 111, pg_temp.load_classic(pg_temp.book('Moveguard Test Same', (select bodies from b3x), '{"moves_from": 2}'));
select 'TEST 11 a second run passes: ' || (answer not like '%skipped%')::text from answers where n = 111;
insert into public.chapter_likes (user_id, chapter_id)
  select (select id from reader), id from public.chapters where story_id = pg_temp.story('Moveguard Test Same Like') and position = 3;
insert into answers select 112, pg_temp.load_classic(pg_temp.book('Moveguard Test Same Like', (select bodies from b3x), '{"moves_from": 2}'));
select 'TEST 11 same count with a like is skipped: ' || (answer like '%: skipped by the move guard')::text
  || ', text unchanged: ' || ((select published_body from public.chapters where story_id = pg_temp.story('Moveguard Test Same Like')
  and position = 3 and deleted_at is null) = (select bodies[3] from b3))::text from answers where n = 112;
-- 12: part 1 (chapters 1 and 2) goes in, a like lands on chapter 3, part 2 (chapter 3) must stop the run
create temp table half as select pg_temp.book('Moveguard Test Half', (select bodies from b3x),
  jsonb_build_object('moves_from', 2, 'moves_md5', md5((select bodies[2] from b3x)))) as w;
select pg_temp.load_classic((select w from half) || jsonb_build_object('chapters', (select w -> 'chapters' from half) #- '{2}'));
insert into public.chapter_likes (user_id, chapter_id)
  select (select id from reader), id from public.chapters where story_id = pg_temp.story('Moveguard Test Half') and position = 3;
savepoint s4;
select pg_temp.load_classic((select w from half) || jsonb_build_object('chapters', jsonb_build_array((select w -> 'chapters' -> 2 from half))));
select 'TEST 12 the half-moved part did not stop the run: false';
rollback to savepoint s4;
-- 13: a new book in two parts, a reading place after part 1: part 2 only adds chapters and loads
create temp table fresh as select pg_temp.book('Moveguard Test Fresh', (select bodies from b3)) as w;
select pg_temp.load_classic((select w from fresh) || jsonb_build_object('chapters', (select w -> 'chapters' from fresh) #- '{2}'));
insert into public.reading_positions (user_id, story_id, chapter_id, percent, device_kind)
  select (select id from reader), story_id, id, 30, 'phone' from public.chapters where story_id = pg_temp.story('Moveguard Test Fresh') and position = 2;
insert into answers select 13, pg_temp.load_classic((select w from fresh) || jsonb_build_object('chapters', jsonb_build_array((select w -> 'chapters' -> 2 from fresh))));
select 'TEST 13 part 2 of a new book loads after a reading place: ' || (answer not like '%skipped%')::text
  || ', 3 chapters: ' || (pg_temp.live('Moveguard Test Fresh') = 3)::text from answers where n = 13;
select n, answer from answers order by n;
rollback;
