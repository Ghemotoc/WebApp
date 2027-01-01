-- Database tests for the join prompt for visitors (board A19 of the website new look; Robert,
-- 10 Dec 2026, 10:14 UTC, copy pass canvas Version 40).
-- What it proves:
-- - the promotion of 2 Dec 2026 is seeded in English and Romanian and ends at 23:59 Stockholm
--   time on 31 January 2027 (OFFER-1; it was 31 December);
-- - join_prompt_now() gives a visitor the line live now in the language, English for a language
--   with no line, none for a language whose line ended or hasn't started;
-- - its covers are staff picks (and classics) rated All ages, five at most, and a story rated 13+
--   or more never shows;
-- - join_prompt_promotions_select_staff: staff with the website area read every line, a member
--   and a support worker read none, a visitor can't read the table, and nobody writes it directly;
-- - only staff with the website area list, save and remove lines; each change is in the audit
--   log; an unknown language, empty words or an end before the start are refused.
-- Since PLANS-1 the table also holds the offer banner's lines (placement offer_banner), so the
-- seeded lines are read by their placement.
-- Personas: adult_writer (…01), admin (…09), support (…11). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(27);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);
$$;
-- The SQLSTATE a statement raises, or 'ok' when it runs.
create function pg_temp.refusal(statement text) returns text language plpgsql as $$
begin
  execute statement;
  return 'ok';
exception when others then
  return sqlstate;
end;
$$;
-- How many audit-log rows have an action (the audit log is read only by owners and admins).
create function pg_temp.audit_count(wanted text) returns integer language sql security definer as $$
  select count(*)::integer from public.audit_log where audit_log.action = wanted;
$$;
-- How many promotion lines there are, read past row-level security.
create function pg_temp.line_count() returns integer language sql security definer as $$
  select count(*)::integer from public.join_prompt_promotions;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. The seeded promotion ---------- */

select is(
  (select ends_at from public.join_prompt_promotions
   where language_code = 'en' and placement = 'join_prompt'),
  timestamp '2027-01-31 23:59:00' at time zone 'Europe/Stockholm',
  'the early-member promotion ends at 23:59 Stockholm time on 31 January 2027 (OFFER-1)');
select is(
  (select words from public.join_prompt_promotions
   where language_code = 'ro' and placement = 'join_prompt'),
  'Înscrie-te până pe 31 ianuarie 2027: Pro gratuit 12 luni de la deschiderea planurilor.',
  'and has its Romanian line');

-- From here the test writes its own lines, so it passes after the seeded one ends too.
delete from public.join_prompt_promotions;
insert into public.join_prompt_promotions (language_code, words, shows_from, ends_at) values
  ('en', 'Live in English.', now() - interval '1 day', now() + interval '1 day'),
  ('ro', 'Ended in Romanian.', now() - interval '2 days', now() - interval '1 day'),
  ('ro', 'Later in Romanian.', now() + interval '1 day', null);

-- The local seed has no staff pick or classic rated All ages, so the test makes its own: a story
-- by the adult writer (18+, "Suggest me" on) with one published chapter, picked by an admin.
update public.profiles set suggest_me = true where id = '00000000-0000-4000-8000-000000000001';
insert into public.stories (id, user_id, title, slug, rating, language_code, category_id, first_published_at)
values ('00000000-0000-4000-9491-00000000000a', '00000000-0000-4000-8000-000000000001', 'Picked A',
        'picked-a-qa491', 'all_ages', 'en', (select id from public.categories where slug = 'fiction'),
        now() - interval '5 days');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9491-00000000000a', '00000000-0000-4000-8000-000000000001', 'q491aaa1', 1,
        'One', 'x', 1, 'published', 'One', 'Text.', 1, now() - interval '1 day');
update public.stories set last_chapter_published_at = now() - interval '1 day'
where id = '00000000-0000-4000-9491-00000000000a';
insert into public.featured_picks (story_id, position, user_id)
values ('00000000-0000-4000-9491-00000000000a', 1, '00000000-0000-4000-8000-000000000009');

/* ---------- 2. What a visitor reads ---------- */

select pg_temp.sign_out();
select is(public.join_prompt_now('en') ->> 'promotion', 'Live in English.',
  'a visitor reads the line live now in English');
select is(public.join_prompt_now('sv') ->> 'promotion', 'Live in English.',
  'a language with no line of its own reads the English one');
select is(public.join_prompt_now('ro') ->> 'promotion', null,
  'a language whose line ended, and whose next one hasn''t started, shows no line');

select cmp_ok(jsonb_array_length(public.join_prompt_now('en') -> 'covers'), '>', 0,
  'the dialog gets covers to show');
select cmp_ok(jsonb_array_length(public.join_prompt_now('en') -> 'covers'), '<=', 5,
  'five at most');

-- Checked past row-level security: a visitor can't read featured_picks, and needn't.
reset role;
select is(
  (select count(*)::integer
   from jsonb_array_elements(public.join_prompt_now('en') -> 'covers') as cover
   where cover ->> 'rating' <> 'all_ages'
      or not exists (select 1 from public.featured_picks
                     where featured_picks.story_id = (cover ->> 'id')::uuid
                       and featured_picks.removed_at is null)),
  0, 'every cover is a staff pick rated All ages');

update public.stories set rating = '13_plus'
where stories.id in (select featured_picks.story_id from public.featured_picks where removed_at is null);
select pg_temp.sign_out();
select is(jsonb_array_length(public.join_prompt_now('en') -> 'covers'), 0,
  'a pick rated 13+ never shows on the join prompt');

select is(pg_temp.refusal($$ select count(*) from public.join_prompt_promotions $$), '42501',
  'a visitor can''t read the table itself');

/* ---------- 3. join_prompt_promotions_select_staff ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is((select count(*)::integer from public.join_prompt_promotions), 3,
  'allowed: join_prompt_promotions_select_staff: staff with the website area read every line, past and future');
select is(pg_temp.refusal($$ insert into public.join_prompt_promotions (language_code, words)
                             values ('en', 'Direct.') $$), '42501',
  'nobody writes the table directly, staff included');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*)::integer from public.join_prompt_promotions), 0,
  'denied: join_prompt_promotions_select_staff: a member reads no line from the table');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select is((select count(*)::integer from public.join_prompt_promotions), 0,
  'nor does a support worker, who has no website area');

/* ---------- 4. Staff › Website › Join prompt ---------- */

select is(pg_temp.refusal($$ select public.admin_join_prompt_promotions() $$), '42501',
  'a support worker can''t list the lines');
select is(pg_temp.refusal($$ select public.admin_save_join_prompt_promotion(
  'en', 'Mine.', null, now(), null) $$), '42501', 'nor save one');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.refusal($$ select public.admin_save_join_prompt_promotion(
  'en', 'Mine.', null, now(), null) $$), '42501', 'nor can a member');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(jsonb_array_length(public.admin_join_prompt_promotions()), 3,
  'staff with the website area list every line');
select is(
  (select count(*)::integer from jsonb_array_elements(public.admin_join_prompt_promotions()) as line
   where (line ->> 'is_live')::boolean),
  1, 'and see which one is live');

create temporary table saved_line as
select public.admin_save_join_prompt_promotion(
  'ro', '  Intră acum.  ', null, now() - interval '1 hour', now() + interval '1 week') as id;
grant select on saved_line to authenticated;
select is(pg_temp.audit_count('join_prompt.promotion_saved'), 1,
  'saving a new line is in the audit log');
select is(public.join_prompt_now('ro') ->> 'promotion', 'Intră acum.',
  'the saved line shows at once, without the spaces around it');

select is(pg_temp.refusal($$ select public.admin_save_join_prompt_promotion(
  'xx', 'Words.', null, now(), null) $$), '23514', 'a language the website isn''t shown in is refused');
select is(pg_temp.refusal($$ select public.admin_save_join_prompt_promotion(
  'en', '   ', null, now(), null) $$), '23514', 'empty words are refused');
select is(pg_temp.refusal($$ select public.admin_save_join_prompt_promotion(
  'en', 'Words.', null, now(), now() - interval '1 day') $$), '23514', 'an end before the start is refused');

select public.admin_save_join_prompt_promotion(
  'ro', 'Intră azi.', (select id from saved_line), now() - interval '1 hour');
select is(public.join_prompt_now('ro') ->> 'promotion', 'Intră azi.',
  'changing a line shows the new words, and the change is logged too');

select public.admin_remove_join_prompt_promotion((select id from saved_line));
select is(
  array[pg_temp.audit_count('join_prompt.promotion_saved'), pg_temp.audit_count('join_prompt.promotion_removed'),
        pg_temp.line_count()],
  array[2, 1, 3], 'removing a line takes it away and is in the audit log');
select is(pg_temp.refusal($$ select public.admin_remove_join_prompt_promotion(
  (select id from saved_line)) $$), 'P0002', 'a line that is gone says so');

select * from finish();
rollback;
