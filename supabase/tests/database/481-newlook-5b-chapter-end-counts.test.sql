-- Database tests for the chapter's end counts of the website new look (NEWLOOK-5b; boards B02,
-- B05 and B06; CLAUDE.md rules 1 and 15).
-- What it proves:
-- - paragraph_comment_counts() names the paragraphs where the writer answered (B02's raspberry
--   dot), and not a paragraph where only readers wrote;
-- - it counts the chapter's own comments, replies included, and never a paragraph's (B05's
--   "Chapter comments · 86");
-- - it gives the readers who reached the end, all days together, and nothing while fewer than 5
--   (the small-number rule); a visitor gets the same counts;
-- - with comments off, nothing is answered or counted, while the readers at the end still show;
-- - chapter_readers_reached_end() is internal: members and visitors can't call it;
-- - nothing answers a user ID.
-- No new table or policy.
begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- adult_writer's (…01) seed story gets a published chapter of three paragraphs (the seed has no
-- chapters).
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'end00001', 1, 'Unu',
  'x', 9, 'published', 'Unu', E'Primul paragraf.\n\nAl doilea paragraf.\n\nAl treilea.', 9, now());
update public.stories set first_published_at = now(), last_chapter_published_at = now()
where id = '00000000-0000-4000-9000-000000000001';

-- IDs the test names later, kept where every role can read them.
create temporary table named (label text primary key, id uuid) on commit drop;
grant all on named to anon, authenticated;
insert into named select 'chapter', id from public.chapters where code = 'end00001';

/* ---------- 1. The paragraphs the writer answered on ---------- */

-- teacher (…07) is an active adult: a note on paragraph 2 and one on paragraph 3.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
insert into named select 'on_two', (public.post_paragraph_comment('statia-meteo-seed01', 'end00001', 2,
  'Aici m-am oprit.') ->> 'id')::uuid;
insert into named select 'on_three', (public.post_paragraph_comment('statia-meteo-seed01', 'end00001', 3,
  'Frumos final.') ->> 'id')::uuid;
select is(public.paragraph_comment_counts('statia-meteo-seed01', 'end00001') -> 'answered', '[]'::jsonb,
  'no paragraph is answered while only readers wrote');

-- The writer answers the note on paragraph 2.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
insert into named select 'answer', (public.post_comment('statia-meteo-seed01', 'end00001', 'Mulțumesc!', false,
  (select id from named where label = 'on_two')) ->> 'id')::uuid;
select is(public.paragraph_comment_counts('statia-meteo-seed01', 'end00001') -> 'answered', '[2]'::jsonb,
  'paragraph 2 is answered once the writer replied there, and paragraph 3 isn''t');

/* ---------- 2. The chapter's own comments ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
insert into named select 'whole', (public.post_comment('statia-meteo-seed01', 'end00001',
  'Un capitol bun.') ->> 'id')::uuid;
select is((public.paragraph_comment_counts('statia-meteo-seed01', 'end00001') ->> 'chapter_comments')::integer, 1,
  'a comment on the whole chapter counts, the paragraph notes don''t');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
insert into named select 'reply', (public.post_comment('statia-meteo-seed01', 'end00001', 'Mă bucur.', false,
  (select id from named where label = 'whole')) ->> 'id')::uuid;
select is((public.paragraph_comment_counts('statia-meteo-seed01', 'end00001') ->> 'chapter_comments')::integer, 2,
  'and so does a reply to it');

/* ---------- 3. The readers who reached the end ---------- */

select is(public.paragraph_comment_counts('statia-meteo-seed01', 'end00001') -> 'readers_reached_end', 'null'::jsonb,
  'no finishes: no number');
reset role;
insert into public.chapter_finishes (chapter_id, read_on, total)
select id, current_date - 1, 3 from public.chapters where code = 'end00001';
insert into public.chapter_finishes (chapter_id, read_on, total)
select id, current_date, 1 from public.chapters where code = 'end00001';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.paragraph_comment_counts('statia-meteo-seed01', 'end00001') -> 'readers_reached_end', 'null'::jsonb,
  'fewer than 5 readers at the end: still no number (the small-number rule)');
reset role;
update public.chapter_finishes set total = 4
where chapter_id = (select id from public.chapters where code = 'end00001') and read_on = current_date;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is((public.paragraph_comment_counts('statia-meteo-seed01', 'end00001') ->> 'readers_reached_end')::integer, 7,
  'from 5, every day''s finishes add up');
select pg_temp.sign_out();
select is((public.paragraph_comment_counts('statia-meteo-seed01', 'end00001') ->> 'readers_reached_end')::integer, 7,
  'a visitor sees the same number');
select ok(public.paragraph_comment_counts('statia-meteo-seed01', 'end00001')::text not like '%00000000-0000-4000-8000-%',
  'the counts never answer a user ID');

/* ---------- 4. The internal count ---------- */

select throws_ok(format($$ select public.chapter_readers_reached_end(%L) $$,
  (select id from named where label = 'chapter')), '42501', null,
  'a visitor can''t call chapter_readers_reached_end() itself');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select throws_ok(format($$ select public.chapter_readers_reached_end(%L) $$,
  (select id from named where label = 'chapter')), '42501', null,
  'nor can a member');

/* ---------- 5. Comments off ---------- */

reset role;
update public.stories set comments_enabled = false where id = '00000000-0000-4000-9000-000000000001';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.paragraph_comment_counts('statia-meteo-seed01', 'end00001') - 'paragraphs' - 'earlier' - 'parts'
  - 'comments_enabled', '{"answered": [], "chapter_comments": 0, "readers_reached_end": 7}'::jsonb,
  'with comments off nothing is answered or counted, and the readers at the end still show');

select * from finish();
rollback;
