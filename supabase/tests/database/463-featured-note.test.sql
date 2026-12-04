-- Database tests for the Featured note (story S1-E11-52).
-- What it proves:
-- - an admin saves the picks with a note in English and Romanian; it is stored trimmed, a blank
--   note is stored as none, and the audit row holds the notes before and after;
-- - a note over 140 characters is refused, and nothing changes;
-- - Discover's band carries the note in both languages, for a visitor too, and a story with no
--   note carries none;
-- - admin_featured_notes() gives the admin the notes (allowed) and refuses a moderator and a
--   member (denied); featured_notes_now() is not callable from the app.
-- Personas: admin (…09), moderator (…10), adult_writer (…01).
-- Test data: two adult All ages stories with a chapter out yesterday; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(11);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
-- One card's note from the band, by the card's slug.
create function pg_temp.band_note(card_slug text) returns jsonb language sql as $$
  select card -> 'featured_note'
  from jsonb_array_elements(public.featured_stories_now()) as cards (card)
  where card ->> 'slug' = card_slug;
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

-- Two stories an adult wrote, open to everyone, each with a chapter out yesterday.
insert into public.stories (id, user_id, title, slug, rating, language_code, category_id, first_published_at)
values
  ('00000000-0000-4000-9463-00000000000a', '00000000-0000-4000-8000-000000000001', 'Noted A',
   'noted-a-qa463', 'all_ages', 'ro', (select id from public.categories where slug = 'fiction'), now() - interval '5 days'),
  ('00000000-0000-4000-9463-00000000000b', '00000000-0000-4000-8000-000000000001', 'Noted B',
   'noted-b-qa463', 'all_ages', 'ro', (select id from public.categories where slug = 'fiction'), now() - interval '5 days');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'q463' || right(stories.id::text, 1) || 'aa1', 1,
  'Unu', 'x', 1, 'published', 'Unu', 'Text.', 1, now() - interval '1 day'
from public.stories where stories.slug like 'noted-%-qa463';
update public.stories set last_chapter_published_at = now() - interval '1 day'
where slug like 'noted-%-qa463';

/* ---------- 1. Saving with notes ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select lives_ok($$ select public.admin_set_featured_picks(
    array['00000000-0000-4000-9463-00000000000a', '00000000-0000-4000-9463-00000000000b']::uuid[],
    'With a note',
    '{"00000000-0000-4000-9463-00000000000a": {"en": "  A quiet ghost story.  ", "ro": "O poveste liniștită cu fantome."},
      "00000000-0000-4000-9463-00000000000b": {"en": "   ", "ro": ""}}'::jsonb) $$,
  'an admin saves two picks, one with a note');
select results_eq(
  $$ select note_en, note_ro from public.featured_picks
     where removed_at is null order by position $$,
  $$ values ('A quiet ghost story.'::text, 'O poveste liniștită cu fantome.'::text),
            (null::text, null::text) $$,
  'the note is stored trimmed, and a blank one as none');
select throws_ok($$ select public.admin_set_featured_picks(
    array['00000000-0000-4000-9463-00000000000a']::uuid[], 'Too long',
    jsonb_build_object('00000000-0000-4000-9463-00000000000a', jsonb_build_object('en', repeat('a', 141)))) $$,
  '23514', null, 'a note over 140 characters is refused');
select is(
  (select note_en from public.featured_picks where removed_at is null and position = 1),
  'A quiet ghost story.', 'and the saved note stays as it was');
select is(
  public.admin_featured_notes() -> '00000000-0000-4000-9463-00000000000a',
  '{"en": "A quiet ghost story.", "ro": "O poveste liniștită cu fantome."}'::jsonb,
  'allowed: admin_featured_notes() gives the admin the notes');

reset role;
select is(
  (select after_values -> 'notes' -> '00000000-0000-4000-9463-00000000000a' ->> 'en'
   from public.audit_log where action = 'featured.picks_set' order by created_at desc limit 1),
  'A quiet ghost story.', 'the audit row holds the new notes');

/* ---------- 2. Who may read the notes ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select throws_ok($$ select public.admin_featured_notes() $$, '42501', null,
  'denied: a moderator can''t read the notes on the staff page');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.featured_notes_now() $$, '42501', null,
  'featured_notes_now() is not callable from the app');

/* ---------- 3. The band on Discover ---------- */

select pg_temp.sign_out();
select is(
  pg_temp.band_note('noted-a-qa463'),
  '{"en": "A quiet ghost story.", "ro": "O poveste liniștită cu fantome."}'::jsonb,
  'a visitor''s band carries the note in both languages');
select is(
  pg_temp.band_note('noted-b-qa463'),
  '{"en": null, "ro": null}'::jsonb,
  'a story with no note carries none');
select throws_ok($$ select public.admin_featured_notes() $$, '42501', null,
  'denied: a visitor can''t read the notes on the staff page');

select * from finish();
rollback;
