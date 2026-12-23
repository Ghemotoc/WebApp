-- copy-by-address.check.sql: proves pg_temp.copy_by_address (MIXED-COPIES, 23 Dec 2026) refuses
-- every damaged order and leaves the kept copy untouched, and that hide, unhide and delete work.
-- Who runs it: a person, on the LOCAL Supabase only (supabase start), from the repository root:
--   psql postgresql://postgres:postgres@127.0.0.1:54322/postgres -v ON_ERROR_STOP=1 -f scripts/classics/copy-by-address.check.sql
-- It runs inside one transaction and rolls it back at the end, so it leaves nothing behind.
-- Never on staging or production. It stops at the first wrong answer.
\set ON_ERROR_STOP on
begin;
\i scripts/classics/load-classic.sql

-- Two copies of one book: the same three chapters, different credits and sources.
create function pg_temp.copy(translator text, source text, second_body text) returns jsonb language sql as $$
  select jsonb_build_object('title', 'Mixed Copy Check', 'author', 'Check Author', 'author_died', 1800,
    'language', 'en', 'kind', 'essay', 'category', 'nonfiction_essays', 'rating', '13_plus', 'first_published', 1790,
    'blurb', 'A stand-in book for the address check.', 'source_title', 'Check edition', 'source_url', source,
    'original_language', 'el', 'translator_name', translator, 'translator_died_year', 1850,
    'translation_rights', 'public_domain', 'chapter_total', 3,
    'chapters', jsonb_build_array(
      jsonb_build_object('position', 1, 'title', 'Part 1', 'body', 'The first part, word for word.', 'kind', 'chapter'),
      jsonb_build_object('position', 2, 'title', 'Part 2', 'body', second_body, 'kind', 'chapter'),
      jsonb_build_object('position', 3, 'title', 'Part 3', 'body', 'The third part, word for word.', 'kind', 'chapter')))
$$;
select pg_temp.load_classic(pg_temp.copy('Right Translator', 'https://example.org/right', 'The second part, word for word.'));
select pg_temp.load_classic(pg_temp.copy('Wrong Translator', 'https://example.org/wrong', 'The second part, word for word.'));

select stories.slug as good from public.stories join public.classic_works on classic_works.story_id = stories.id
where classic_works.translator_name = 'Right Translator' and stories.title = 'Mixed Copy Check' \gset
select stories.slug as bad from public.stories join public.classic_works on classic_works.story_id = stories.id
where classic_works.translator_name = 'Wrong Translator' and stories.title = 'Mixed Copy Check' \gset
\echo good copy :good, wrong copy :bad

-- The kept copy's fingerprint: its story row and every chapter row, compared after each step.
create function pg_temp.fingerprint(target text) returns text language sql as $$
  select md5(row_to_json(stories)::text || coalesce((select string_agg(row_to_json(chapters)::text, '|' order by chapters.position)
    from public.chapters where chapters.story_id = stories.id), ''))
  from public.stories where stories.slug = target
$$;
create function pg_temp.expect(got text, wanted text) returns text language plpgsql as $$
begin
  if got not like wanted then raise exception 'FAILED: wanted %, got %', wanted, got; end if;
  return 'ok: ' || got;
end $$;
create function pg_temp.order_for(step text, remove text, keep text, wrong text) returns jsonb language sql as $$
  select jsonb_build_object('step', step, 'remove', remove, 'keep', keep, 'wrong_translator', wrong,
    'reason', 'check: full duplicate with the wrong credit')
$$;
select pg_temp.fingerprint(:'good') as good_before \gset

-- Readers on the wrong copy: one with everything there, one who also has the kept copy.
select '00000000-0000-4000-8000-000000000002' as reader_a, '00000000-0000-4000-8000-000000000003' as reader_b \gset
insert into public.library_entries (user_id, story_id, shelf)
select :'reader_a'::uuid, id, 'reading'::public.library_shelf from public.stories where slug = :'bad'
union all select :'reader_b'::uuid, id, 'reading'::public.library_shelf from public.stories where slug = :'bad'
union all select :'reader_b'::uuid, id, 'reading'::public.library_shelf from public.stories where slug = :'good';
insert into public.story_likes (user_id, story_id) select :'reader_a'::uuid, id from public.stories where slug = :'bad';
insert into public.follows_stories (user_id, story_id) select :'reader_a'::uuid, id from public.stories where slug = :'bad';
insert into public.reading_lists (user_id, name) values (:'reader_a'::uuid, 'Check list') returning id as list_id \gset
insert into public.reading_list_stories (list_id, user_id, story_id) select :'list_id'::uuid, :'reader_a'::uuid, id from public.stories where slug = :'bad';
insert into public.reading_positions (user_id, story_id, chapter_id, percent, device_kind)
select :'reader_a'::uuid, chapters.story_id, chapters.id, 40, 'phone' from public.chapters join public.stories on stories.id = chapters.story_id
where stories.slug = :'bad' and chapters.position = 2;
insert into public.chapter_likes (user_id, chapter_id)
select :'reader_a'::uuid, chapters.id from public.chapters join public.stories on stories.id = chapters.story_id
where stories.slug = :'bad' and chapters.position = 1;
insert into public.comments (user_id, chapter_id, body)
select :'reader_a'::uuid, chapters.id, 'A comment on the wrong copy.' from public.chapters join public.stories on stories.id = chapters.story_id
where stories.slug = :'bad' and chapters.position = 1;
-- The kept copy's fingerprint is taken again: reader B's shelf row is not part of it, but be sure.
select pg_temp.fingerprint(:'good') as good_before \gset

\echo '1. Damaged orders are refused'
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('hide', :'good', :'bad', 'Wrong Translator')), '%NOT changed, its credit is "Right Translator"%');
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('hide', :'bad', 'no-such-address', 'Wrong Translator')), '%NOT changed, the copy to keep (no-such-address) is not on the site');
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('hide', 'no-such-address', :'good', 'Wrong Translator')), 'no-such-address: NOT changed, no story has this address');
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('hide', :'bad', :'good', 'Right Translator')), '%NOT changed, its credit is "Wrong Translator"%');
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('hide', :'bad', :'bad', 'Wrong Translator')), '%the two addresses are the same');
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('delete', :'bad', :'good', 'Wrong Translator')), '%NOT deleted, hide it first');
-- One chapter different (on either copy), then put back.
savepoint changed_text;
update public.chapters set published_body = published_body || ' One word more.'
where story_id = (select id from public.stories where slug = :'bad') and position = 2;
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('hide', :'bad', :'good', 'Wrong Translator')), '%NOT changed, its text is not the same%');
rollback to savepoint changed_text;
savepoint missing_chapter;
update public.chapters set deleted_at = now()
where story_id = (select id from public.stories where slug = :'bad') and position = 3;
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('hide', :'bad', :'good', 'Wrong Translator')), '%NOT changed, its text is not the same%');
rollback to savepoint missing_chapter;
savepoint kept_not_whole;
update public.chapters set status = 'draft'
where story_id = (select id from public.stories where slug = :'good') and position = 3;
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('hide', :'bad', :'good', 'Wrong Translator')), '%NOT changed, the copy to keep is not complete on the site');
rollback to savepoint kept_not_whole;
savepoint kept_deleted;
update public.stories set deleted_at = now() where slug = :'good';
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('hide', :'bad', :'good', 'Wrong Translator')), '%NOT changed, the copy to keep%is not on the site');
rollback to savepoint kept_deleted;
select pg_temp.expect(pg_temp.fingerprint(:'good'), :'good_before');
select pg_temp.expect((select count(*)::text from public.chapters join public.stories on stories.id = chapters.story_id
  where stories.slug = :'bad' and chapters.status = 'published'), '3');

\echo '2. Hide, twice'
select max(last_published_at) as bad_last_published, max(first_published_at) as bad_first_published
from public.chapters where story_id = (select id from public.stories where slug = :'bad') \gset
select last_chapter_published_at as bad_story_date from public.stories where slug = :'bad' \gset
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('hide', :'bad', :'good', 'Wrong Translator')), '%: hidden (3 chapters back to drafts)');
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('hide', :'bad', :'good', 'Wrong Translator')), '%: already hidden');
select pg_temp.expect((select count(*)::text from public.chapters join public.stories on stories.id = chapters.story_id
  where stories.slug = :'bad' and chapters.status = 'published'), '0');
select pg_temp.expect(pg_temp.fingerprint(:'good'), :'good_before');

\echo '3. Undo the hide, twice: the same chapters live again, dates unchanged'
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('unhide', :'bad', :'good', 'Wrong Translator')), '%: unhidden (3 chapters live again)');
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('unhide', :'bad', :'good', 'Wrong Translator')), '%NOT changed, it was not hidden by address');
select pg_temp.expect((select count(*)::text from public.chapters join public.stories on stories.id = chapters.story_id
  where stories.slug = :'bad' and chapters.status = 'published' and chapters.unpublished_at is null), '3');
select pg_temp.expect((select max(last_published_at)::text from public.chapters where story_id = (select id from public.stories where slug = :'bad')), :'bad_last_published');
select pg_temp.expect((select max(first_published_at)::text from public.chapters where story_id = (select id from public.stories where slug = :'bad')), :'bad_first_published');
select pg_temp.expect((select last_chapter_published_at::text from public.stories where slug = :'bad'), :'bad_story_date');
select pg_temp.expect(pg_temp.fingerprint(:'good'), :'good_before');

\echo '4. Hide again, then delete, twice: readers move to the kept copy'
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('hide', :'bad', :'good', 'Wrong Translator')), '%: hidden (3 chapters back to drafts)');
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('delete', :'bad', :'good', 'Wrong Translator')), '%: deleted (3 chapters), readers moved to%');
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('delete', :'bad', :'good', 'Wrong Translator')), '%: already deleted');
select pg_temp.expect(pg_temp.copy_by_address_answer(pg_temp.order_for('hide', :'bad', :'good', 'Wrong Translator')), '%NOT changed, it is deleted');
select pg_temp.expect((select (deleted_at is not null)::text from public.stories where slug = :'bad'), 'true');
select pg_temp.expect((select count(*)::text from public.classic_works where story_id = (select id from public.stories where slug = :'bad')), '0');
-- Reader A's rows are all on the kept copy now; reader B kept their own shelf row.
select pg_temp.expect((select string_agg(stories.slug, ',') from public.library_entries join public.stories on stories.id = library_entries.story_id
  where library_entries.user_id = :'reader_a'::uuid), :'good');
select pg_temp.expect((select count(*)::text from public.library_entries where user_id = :'reader_b'::uuid
  and story_id = (select id from public.stories where slug = :'good')), '1');
select pg_temp.expect((select count(*)::text from public.story_likes join public.stories on stories.id = story_likes.story_id
  where story_likes.user_id = :'reader_a'::uuid and stories.slug = :'good'), '1');
select pg_temp.expect((select count(*)::text from public.follows_stories join public.stories on stories.id = follows_stories.story_id
  where follows_stories.user_id = :'reader_a'::uuid and stories.slug = :'good'), '1');
select pg_temp.expect((select count(*)::text from public.reading_list_stories join public.stories on stories.id = reading_list_stories.story_id
  where reading_list_stories.list_id = :'list_id'::uuid and stories.slug = :'good'), '1');
select pg_temp.expect((select chapters.position::text from public.reading_positions join public.chapters on chapters.id = reading_positions.chapter_id
  join public.stories on stories.id = chapters.story_id where reading_positions.user_id = :'reader_a'::uuid and stories.slug = :'good'
  and reading_positions.story_id = stories.id), '2');
select pg_temp.expect((select chapters.position::text from public.chapter_likes join public.chapters on chapters.id = chapter_likes.chapter_id
  join public.stories on stories.id = chapters.story_id where chapter_likes.user_id = :'reader_a'::uuid and stories.slug = :'good'), '1');
select pg_temp.expect((select chapters.position::text from public.comments join public.chapters on chapters.id = comments.chapter_id
  join public.stories on stories.id = chapters.story_id where comments.user_id = :'reader_a'::uuid and stories.slug = :'good'), '1');
select pg_temp.expect(pg_temp.fingerprint(:'good'), :'good_before');
\echo '5. The wrapper the run calls stops on a refusal and passes an answer that is already done'
do $$ begin
  perform pg_temp.copy_by_address(pg_temp.order_for('hide', 'no-such-address', 'other-address', 'Wrong Translator'));
  raise exception 'FAILED: a refusal did not stop the part';
exception when others then
  if sqlerrm not like 'copy_by_address refused:%' then raise; end if;
end $$;
select pg_temp.expect(pg_temp.copy_by_address(pg_temp.order_for('delete', :'bad', :'good', 'Wrong Translator')), '%: already deleted');
\echo 'Every check passed.'
rollback;
