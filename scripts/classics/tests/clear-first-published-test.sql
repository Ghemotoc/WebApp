-- Local test of pg_temp.clear_first_published (28 Dec 2026). Run against the local database only:
-- psql <local url> -q -f scripts/classics/tests/clear-first-published-test.sql ; everything is rolled back.
-- Expected: 1 the right year is emptied on classic_works and stories, with one audit row; 2 a different
-- year stays ("kept"); 3 an already empty year answers "already empty"; 4 an unknown address stops the
-- part; 5 a wrong title stops the part; 6 nothing but the year changed (chapters fingerprint the same);
-- 7 a second language whose first language still has a year stops the part.
\set ON_ERROR_STOP off
begin;
\i scripts/classics/load-classic.sql
create temp table t as select s.id, s.slug, s.title, s.language_code, c.first_published_year as y
  from stories s join classic_works c on c.story_id = s.id
  where s.deleted_at is null and s.edition_of_story_id is null and c.first_published_year is not null
    and s.user_id = public.classics_account_id() limit 2;
select slug, title, y from t;
create temp table fp as select md5(string_agg(concat_ws('|', ch.id, ch.position, md5(coalesce(ch.published_body, '')),
  ch.published_title, ch.status), '#' order by ch.id)) as f from chapters ch where ch.story_id = (select id from t limit 1);
-- 1: right year -> emptied
select pg_temp.clear_first_published(jsonb_build_object('slug', (select slug from t limit 1), 'id', 'test-1',
  'title', (select title from t limit 1), 'language', (select language_code from t limit 1),
  'was', (select y from t limit 1), 'reason', 'test'));
select 'TEST 1 classic_works year: ' || coalesce(c.first_published_year::text, 'empty') || ', stories year: '
  || coalesce(s.first_published_year::text, 'empty') from classic_works c join stories s on s.id = c.story_id
  where s.id = (select id from t limit 1);
select 'TEST 1 audit rows: ' || count(*) from audit_log where target_id = (select id::text from t limit 1)
  and reason like 'First-publication year emptied (test-1)%';
-- 6: nothing else changed
select 'TEST 6 chapters unchanged: ' || ((select f from fp) = (select md5(string_agg(concat_ws('|', ch.id, ch.position,
  md5(coalesce(ch.published_body, '')), ch.published_title, ch.status), '#' order by ch.id)) from chapters ch
  where ch.story_id = (select id from t limit 1)))::text;
-- 3: again -> already empty
select pg_temp.clear_first_published(jsonb_build_object('slug', (select slug from t limit 1), 'id', 'test-3',
  'title', (select title from t limit 1), 'language', (select language_code from t limit 1),
  'was', (select y from t limit 1), 'reason', 'test'));
-- 2: a different year -> kept
select pg_temp.clear_first_published(jsonb_build_object('slug', (select slug from t offset 1 limit 1), 'id', 'test-2',
  'title', (select title from t offset 1 limit 1), 'language', (select language_code from t offset 1 limit 1),
  'was', (select y from t offset 1 limit 1) + 1, 'reason', 'test'));
select 'TEST 2 year kept: ' || (c.first_published_year = (select y from t offset 1 limit 1))::text
  from classic_works c where c.story_id = (select id from t offset 1 limit 1);
-- 4: unknown address -> stops
savepoint a;
select pg_temp.clear_first_published(jsonb_build_object('slug', 'no-such-address-000000', 'id', 'test-4',
  'title', 'x', 'language', 'en', 'was', 1900, 'reason', 'test'));
rollback to savepoint a;
-- 5: wrong title -> stops
savepoint b;
select pg_temp.clear_first_published(jsonb_build_object('slug', (select slug from t offset 1 limit 1), 'id', 'test-5',
  'title', 'Wrong title', 'language', (select language_code from t offset 1 limit 1),
  'was', (select y from t offset 1 limit 1), 'reason', 'test'));
rollback to savepoint b;
-- 7: a second language whose first language keeps a year -> stops. A copy of the first test book is made
-- a second language of the second one (an edition can only be made at insert).
savepoint c;
create temp table e as select gen_random_uuid() as id, 'test-second-language-x7q2' as slug,
  (select title from t limit 1) as title,
  (select l from unnest(array['en','fr','de','sv']) l where l <> (select language_code from t offset 1 limit 1) limit 1) as language_code;
insert into stories select (jsonb_populate_record(null::stories, to_jsonb(s) || jsonb_build_object('id', (select id from e),
  'slug', (select slug from e), 'language_code', (select language_code from e), 'edition_of_story_id', (select id from t offset 1 limit 1)))).*
  from stories s where s.id = (select id from t limit 1);
insert into classic_works select (jsonb_populate_record(null::classic_works, to_jsonb(c) || jsonb_build_object('story_id', (select id from e),
  'first_published_year', 1999))).* from classic_works c where c.story_id = (select id from t limit 1);
select 'TEST 7 second language set up, page year: ' || coalesce(first_published_year::text, 'empty') from stories where id = (select id from e);
select pg_temp.clear_first_published(jsonb_build_object('slug', (select slug from e), 'id', 'test-7',
  'title', (select title from stories where id = (select id from e)), 'language', (select language_code from e),
  'was', 1999, 'reason', 'test'));
rollback to savepoint c;
rollback;
