-- Database tests for Prompt picks (NEWLOOK-3c; board A03, Robert 5 Dec 2026, 17:05 UTC).
-- What it proves:
-- - prompt_picks_select_hub_staff: staff with the contests area read the picks; a member reads none;
-- - only that staff sees the suggestions, sets the picks and switches the section; members are refused;
-- - the suggestions hold only stories from the prompt, the most liked first;
-- - a pick list over three, with a story twice, with a story from another prompt or without a
--   reason is refused; a good list is logged;
-- - hub_prompt_picks() gives the picks in order, leaves out a story above the reader's rating,
--   refuses a signed-out caller, and answers null while the switch is off or nothing is picked.
-- Personas: adult_writer (…01), teen_17 (…02), admin (…09). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(18);

-- The switch is off since S1-E11-101; this test shows the picks, so it goes on first.
update public.feature_flags set is_enabled = true where key = 'prompt_picks';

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
grant execute on all functions in schema pg_temp to anon, authenticated;

-- The teen persona is active only once the March flags are off.
update public.feature_flags set is_enabled = false where key in ('adults_only', 'parental_consent');
-- Members give their full date of birth, as on the live site; Adult work needs it (S1-E10-16).
update public.profiles set birth_date = make_date(birth_year, 1, 1)
where id = '00000000-0000-4000-8000-000000000001';

-- The weekly prompts loaded for January to March 2027 (S1-E11-101) step aside, so that the start days
-- below are free on every date.
update public.writing_prompts set deleted_at = now() where deleted_at is null;
-- Two prompts: last week's (the one picked from) and an older one.
insert into public.writing_prompts (id, prompt_ro, prompt_en, starts_on)
values ('00000000-0000-4000-9475-0000000000a1', 'O scrisoare.', 'A letter.', public.romania_today() - 8),
       ('00000000-0000-4000-9475-0000000000a2', 'Un tren.', 'A train.', public.romania_today() - 30);

-- Four published stories from last week's prompt (one 18+) and one from the older prompt.
insert into public.stories (id, user_id, title, slug, rating, language_code, category_id,
  first_published_at, writing_prompt_id)
select ids.id, '00000000-0000-4000-8000-000000000001', ids.title, ids.slug, ids.rating::public.story_rating,
  'ro', (select id from public.categories where slug = 'fiction'), now() - interval '5 days', ids.prompt_id
from (values
  ('00000000-0000-4000-9475-00000000000a'::uuid, 'Pick A', 'pick-a-qa475', 'all_ages', '00000000-0000-4000-9475-0000000000a1'::uuid),
  ('00000000-0000-4000-9475-00000000000b'::uuid, 'Pick B', 'pick-b-qa475', 'all_ages', '00000000-0000-4000-9475-0000000000a1'::uuid),
  ('00000000-0000-4000-9475-00000000000c'::uuid, 'Pick C', 'pick-c-qa475', '18_plus', '00000000-0000-4000-9475-0000000000a1'::uuid),
  ('00000000-0000-4000-9475-00000000000d'::uuid, 'Pick D', 'pick-d-qa475', 'all_ages', '00000000-0000-4000-9475-0000000000a1'::uuid),
  ('00000000-0000-4000-9475-00000000000e'::uuid, 'Other', 'other-qa475', 'all_ages', '00000000-0000-4000-9475-0000000000a2'::uuid)
) as ids (id, title, slug, rating, prompt_id);
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'q475' || right(stories.id::text, 1) || 'aa1', 1,
  'Unu', 'x', 1, 'published', 'Unu', 'Text.', 1, now() - interval '1 day'
from public.stories where stories.slug like '%-qa475';
-- Pick B has two likes and Pick D one, so B leads the suggestions.
insert into public.story_likes (user_id, story_id) values
  ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-9475-00000000000b'),
  ('00000000-0000-4000-8000-000000000003', '00000000-0000-4000-9475-00000000000b'),
  ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-9475-00000000000d');

/* ---------- 1. Members can't run Prompt picks ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.refusal($$ select public.admin_prompt_picks_state('00000000-0000-4000-9475-0000000000a1') $$),
  '42501', 'a member can''t see the suggestions');
select is(pg_temp.refusal($$ select public.admin_set_prompt_picks('00000000-0000-4000-9475-0000000000a1',
  array['00000000-0000-4000-9475-00000000000a']::uuid[], 'Best of the week') $$),
  '42501', 'a member can''t set the picks');
select is(pg_temp.refusal($$ select public.admin_set_prompt_picks_shown(false) $$),
  '42501', 'a member can''t switch the section off');

/* ---------- 2. Staff see the suggestions ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(jsonb_array_length(public.admin_prompt_picks_state('00000000-0000-4000-9475-0000000000a1') -> 'suggestions'),
  4, 'the suggestions are the four stories from the prompt, not the other prompt''s');
select is(public.admin_prompt_picks_state('00000000-0000-4000-9475-0000000000a1') -> 'suggestions' -> 0 ->> 'title',
  'Pick B', 'the most liked story comes first');

/* ---------- 3. Staff set the picks ---------- */

select is(pg_temp.refusal($$ select public.admin_set_prompt_picks('00000000-0000-4000-9475-0000000000a1',
  array['00000000-0000-4000-9475-00000000000a', '00000000-0000-4000-9475-00000000000b',
        '00000000-0000-4000-9475-00000000000c', '00000000-0000-4000-9475-00000000000d']::uuid[], 'Four') $$),
  '23514', 'more than three picks are refused');
select is(pg_temp.refusal($$ select public.admin_set_prompt_picks('00000000-0000-4000-9475-0000000000a1',
  array['00000000-0000-4000-9475-00000000000a', '00000000-0000-4000-9475-00000000000a']::uuid[], 'Twice') $$),
  '23514', 'a story twice is refused');
select is(pg_temp.refusal($$ select public.admin_set_prompt_picks('00000000-0000-4000-9475-0000000000a1',
  array['00000000-0000-4000-9475-00000000000e']::uuid[], 'Other prompt') $$),
  '23514', 'a story from another prompt is refused');
select is(pg_temp.refusal($$ select public.admin_set_prompt_picks('00000000-0000-4000-9475-0000000000a1',
  array['00000000-0000-4000-9475-00000000000a']::uuid[], ' ') $$),
  '23514', 'a change without a reason is refused');
select public.admin_set_prompt_picks('00000000-0000-4000-9475-0000000000a1',
  array['00000000-0000-4000-9475-00000000000b', '00000000-0000-4000-9475-00000000000c',
        '00000000-0000-4000-9475-00000000000a']::uuid[], 'Best of the week');
select is(pg_temp.audit_count('prompt_picks.set'), 1, 'the new picks are in the audit log');
select is((select count(*)::integer from public.prompt_picks where removed_at is null), 3,
  'allowed: prompt_picks_select_hub_staff: hub staff read the picks');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*)::integer from public.prompt_picks), 0, 'denied: prompt_picks_select_hub_staff: a member reads no picks');

/* ---------- 4. What members see ---------- */

select is((select array_agg(story ->> 'title') from jsonb_array_elements(public.hub_prompt_picks() -> 'stories') as story),
  array['Pick B', 'Pick C', 'Pick A'], 'an adult sees the three picks in the staff''s order');
select is((public.hub_prompt_picks() -> 'stories' -> 0 ->> 'likes')::integer, 2, 'each pick carries its likes');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is((select array_agg(story ->> 'title') from jsonb_array_elements(public.hub_prompt_picks() -> 'stories') as story),
  array['Pick B', 'Pick A'], 'a 17-year-old doesn''t see the 18+ pick');
select pg_temp.sign_out();
select is(pg_temp.refusal($$ select public.hub_prompt_picks() $$), '42501', 'a visitor can''t ask');

/* ---------- 5. The switch and taking the picks down ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select public.admin_set_prompt_picks_shown(false);
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.hub_prompt_picks(), null::jsonb, 'nothing shows while staff switch the section off');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select public.admin_set_prompt_picks_shown(true);
select public.admin_set_prompt_picks('00000000-0000-4000-9475-0000000000a1', array[]::uuid[], 'Taken down');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.hub_prompt_picks(), null::jsonb, 'nothing shows once the picks are taken down');

select * from finish();
rollback;
