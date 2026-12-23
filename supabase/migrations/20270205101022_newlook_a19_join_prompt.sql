-- The join prompt for visitors (board A19 of the website new look; Robert, 9 Dec 2026, approved
-- with changes on 10 Dec 2026, 10:14 UTC; copy pass canvas Version 40).
--
-- A visitor who isn't logged in sees, once a visit, one dialog that leads to a free account: five
-- real covers, "Keep every story you start", one line, a promotion line staff edit, Join free and
-- Log in. Everything about when it opens lives in the browser (local storage, no cookie, nothing
-- sent to us); the database gives the two things the dialog shows:
--   - the promotion line, staff-edited website copy in each language, with a show-from and an end
--     date ("Join by 31 December: Pro free for 12 months." ends 31 Dec 2026, 23:59 Stockholm time
--     and goes by itself; with no promotion live, no line);
--   - five covers picked at random each time it opens: classics and staff picks rated All ages
--     (the boards' "Everyone") by writers aged 18 or over, never Young Adult, Adult or Erotica.
--
-- What it adds:
--   join_prompt_promotions                 the promotion lines, per language, with their dates
--   join_prompt_now(language)              visitors: the live promotion and five covers
--   admin_join_prompt_promotions()         staff with the website area: every line
--   admin_save_join_prompt_promotion(...)  staff: write or change a line (audit log)
--   admin_remove_join_prompt_promotion()   staff: take a line away (audit log)
--   feature flag join_prompt               on from the start; staff switch it in Settings › Flags
-- Who calls it: src/features/join-prompt (the dialog) and its staff tab in Staff › Website.
-- Tests: 491-join-prompt.test.sql.

-- Step 1: the promotion lines. Staff copy, so the audit log says who wrote each one.
create table public.join_prompt_promotions (
  id uuid primary key default gen_random_uuid(),
  language_code text not null,
  words text not null,
  shows_from timestamptz not null default now(),
  ends_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint join_prompt_promotions_language_is_bcp47 check (language_code ~ '^[a-z]{2,3}(-[A-Z]{2})?$'),
  -- One short line under the dialog's text (board A19: "Join by 31 December: Pro free for 12 months.").
  constraint join_prompt_promotions_words_length check (char_length(btrim(words)) between 1 and 120),
  constraint join_prompt_promotions_ends_after_start check (ends_at is null or ends_at > shows_from)
);

comment on table public.join_prompt_promotions is
  'kind: platform
The promotion line of the join prompt for visitors, per language, with the moment it starts and ends (board A19). Website copy staff edit in Staff › Website › Join prompt; the audit log says who wrote it.';

comment on column public.join_prompt_promotions.language_code is 'The interface language the line is written in (BCP 47, as the interface text).';
comment on column public.join_prompt_promotions.shows_from is 'When the line starts to show.';
comment on column public.join_prompt_promotions.ends_at is 'When it stops by itself; null keeps it until staff take it away.';

create index join_prompt_promotions_language_idx on public.join_prompt_promotions (language_code, shows_from);

create trigger join_prompt_promotions_set_updated_at before update on public.join_prompt_promotions
  for each row execute function public.set_updated_at();

alter table public.join_prompt_promotions enable row level security;

-- join_prompt_promotions_select_staff: staff with the website area read every line, future and
-- past ones too; visitors read only the live line, through join_prompt_now().
create policy join_prompt_promotions_select_staff on public.join_prompt_promotions
  for select to authenticated
  using ((select public.staff_may('website_cms', 'view')));

comment on policy join_prompt_promotions_select_staff on public.join_prompt_promotions is
  'Staff with the website area read every promotion line (board A19). Visitors read only the live line through join_prompt_now(); changes go through the admin_ functions.';

grant select on public.join_prompt_promotions to authenticated;

-- Step 2: today's promotion, in English and Romanian (Robert, 2 Dec 2026: members who join by
-- 31 Dec 2026 get Pro free for 12 months). It ends at 23:59 Stockholm time on 31 December.
-- The start is a fixed date, the day the board was approved, and not now(): with now(), a database
-- built after 31 December had a start later than its end, the table's check refused the rows and no
-- later migration could run (S1-E1-16). The live database ran this file before the change.
insert into public.join_prompt_promotions (language_code, words, shows_from, ends_at)
values
  ('en', 'Join by 31 December: Pro free for 12 months.',
   timestamp '2026-12-10 10:14:00' at time zone 'UTC',
   timestamp '2026-12-31 23:59:00' at time zone 'Europe/Stockholm'),
  ('ro', 'Intră până pe 31 decembrie: Pro gratuit 12 luni.',
   timestamp '2026-12-10 10:14:00' at time zone 'UTC',
   timestamp '2026-12-31 23:59:00' at time zone 'Europe/Stockholm');

-- Step 2b: the switch, on from the start (board A19 approved for every visitor). The seed turns it
-- off, so the older end-to-end tests of visitor pages see no dialog; e2e/join-prompt.spec.ts turns
-- it on for itself.
insert into public.feature_flags (key, is_enabled, is_public, description)
values
  ('join_prompt', true, true,
   'While on, a visitor who isn''t logged in sees the join prompt once a visit on reading pages (board A19).')
on conflict (key) do nothing;

-- Step 3: what the dialog reads.
-- join_prompt_promotion_now: the line live now in a language.
-- Inputs: the interface language. Returns: the words, or null when none is live.
-- Where it fits: join_prompt_now(). Falls back to English when the language has no line of its
-- own at all, as interface text does; a language whose line ended shows none.
create or replace function public.join_prompt_promotion_now(wanted_language text)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  with chosen_language as (
    select case
      when exists (select 1 from public.join_prompt_promotions
                   where join_prompt_promotions.language_code = wanted_language) then wanted_language
      else 'en' end as code
  )
  select join_prompt_promotions.words
  from public.join_prompt_promotions, chosen_language
  where join_prompt_promotions.language_code = chosen_language.code
    and join_prompt_promotions.shows_from <= now()
    and (join_prompt_promotions.ends_at is null or join_prompt_promotions.ends_at > now())
  order by join_prompt_promotions.shows_from desc
  limit 1;
$$;

comment on function public.join_prompt_promotion_now(text) is
  'Internal: the join prompt''s promotion line live now in a language (English when the language has none), or null (board A19).';

revoke all on function public.join_prompt_promotion_now(text) from public;

-- join_prompt_cover_ids: five stories for the dialog's row, at random.
-- Returns: up to five story IDs: classics and staff picks rated All ages by writers aged 18 or
--   over, open to everyone and not hidden in the visitor's country.
-- Where it fits: join_prompt_now(). The cheap checks run on every candidate, then a random 40 go
-- through the slower ones (featured_ineligible_reason reads chapters and moderation), so the
-- dialog doesn't wait on four thousand classics.
create or replace function public.join_prompt_cover_ids()
returns setof uuid
language sql
volatile
security definer
set search_path = ''
as $$
  with classics_account as (
    select profiles.id from public.profiles
    where profiles.handle = (public.setting_value('classics_account_handle') #>> '{}')
      and profiles.deleted_at is null
  ),
  candidates as (
    select stories.id, stories.user_id, stories.hidden_in_countries,
           stories.user_id in (select classics_account.id from classics_account) as is_classic
    from public.stories
    -- Board A19: All ages only ("Everyone"), so never 13+, 16+ or 18+, and never Erotica, which
    -- locks a story at 18+ (S1-E3-01).
    where stories.rating = 'all_ages'
      and stories.deleted_at is null
      and stories.visibility = 'public'
      and not stories.class_only
      and (stories.user_id in (select classics_account.id from classics_account)
           or exists (select 1 from public.featured_picks
                      where featured_picks.story_id = stories.id and featured_picks.removed_at is null))
    order by random()
    limit 40
  )
  select candidates.id
  from candidates
  where public.featured_ineligible_reason(candidates.id) is null
    -- Board A19: writers aged 18 or over only; the classics account has no age.
    and (candidates.is_classic or public.age_band_of(candidates.user_id) = '18_plus')
    -- COUNTRY-1: never a story hidden in the visitor's country.
    and not public.story_hidden_here(candidates.hidden_in_countries, candidates.user_id)
  limit 5;
$$;

comment on function public.join_prompt_cover_ids() is
  'Internal: five stories at random for the join prompt''s covers: classics and staff picks rated All ages by writers aged 18 or over (board A19).';

revoke all on function public.join_prompt_cover_ids() from public;

-- join_prompt_now: what the join prompt shows when it opens.
-- Inputs: the interface language ("en", "ro").
-- Returns: jsonb { promotion: text or null, covers: [story cards] }; a new random five each call.
-- Errors: none; an unknown language reads the English line.
-- Where it fits: src/features/join-prompt/api/joinPrompt.ts, called as the dialog opens, for a
--   visitor who isn't logged in (the page decides; the answer holds nothing private anyway).
create or replace function public.join_prompt_now(wanted_language text)
returns jsonb
language sql
volatile
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'promotion', public.join_prompt_promotion_now(wanted_language),
    'covers', coalesce((select jsonb_agg(public.story_card_json(picked.id))
                        from public.join_prompt_cover_ids() as picked (id)), '[]'::jsonb));
$$;

comment on function public.join_prompt_now(text) is
  'The join prompt for visitors: the promotion line live in the language and five covers at random (board A19).';

revoke all on function public.join_prompt_now(text) from public;
grant execute on function public.join_prompt_now(text) to anon, authenticated;

-- Step 4: Staff › Website › Join prompt.
-- admin_join_prompt_promotions: every promotion line, newest first.
-- Returns: jsonb [{ id, language_code, words, shows_from, ends_at, is_live }].
-- Errors: insufficient_privilege without the website area.
create or replace function public.admin_join_prompt_promotions()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.staff_may('website_cms', 'view') then
    raise exception 'Only staff with the website area can see the join prompt.' using errcode = 'insufficient_privilege';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'id', promotions.id,
             'language_code', promotions.language_code,
             'words', promotions.words,
             'shows_from', promotions.shows_from,
             'ends_at', promotions.ends_at,
             'is_live', promotions.shows_from <= now()
                        and (promotions.ends_at is null or promotions.ends_at > now()))
           order by promotions.language_code, promotions.shows_from desc)
    from public.join_prompt_promotions as promotions), '[]'::jsonb);
end;
$$;

comment on function public.admin_join_prompt_promotions() is
  'Staff with the website area: every promotion line of the join prompt, live or not (board A19).';

revoke all on function public.admin_join_prompt_promotions() from public;
grant execute on function public.admin_join_prompt_promotions() to authenticated;

-- admin_save_join_prompt_promotion: writes a new line, or changes one.
-- Inputs: the line's language and words; its ID (left out for a new line), start (left out for
--   now) and end (left out for none).
-- Returns: the line's ID.
-- Errors: insufficient_privilege without the website area (act); check_violation for an unknown
--   interface language, empty or long words or an end before the start (the table's checks);
--   no_data_found for an ID that isn't there.
-- Where it fits: the Join prompt tab; written to the audit log as join_prompt.promotion_saved.
create or replace function public.admin_save_join_prompt_promotion(
  wanted_language text,
  new_words text,
  promotion_id uuid default null,
  new_shows_from timestamptz default null,
  new_ends_at timestamptz default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  before_values jsonb;
  saved_id uuid;
begin
  -- Step 1: website staff only (decided 17 Oct 2026, 19:19: website copy is admin-only).
  if not public.staff_may('website_cms', 'act') then
    raise exception 'Only staff with the website area can change the join prompt.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: only an interface language a visitor can read the dialog in.
  if not exists (select 1 from public.languages
                 where languages.code = wanted_language and languages.is_interface) then
    raise exception 'Pick a language the website is shown in.' using errcode = 'check_violation';
  end if;
  -- Step 3: a new line, or the change of one that is there.
  if promotion_id is null then
    insert into public.join_prompt_promotions (language_code, words, shows_from, ends_at)
    values (wanted_language, btrim(new_words), coalesce(new_shows_from, now()), new_ends_at)
    returning id into saved_id;
  else
    select to_jsonb(promotions) into before_values
    from public.join_prompt_promotions as promotions where promotions.id = promotion_id for update;
    if before_values is null then
      raise exception 'That promotion line is not there any more.' using errcode = 'no_data_found';
    end if;
    update public.join_prompt_promotions
    set language_code = wanted_language, words = btrim(new_words),
        shows_from = coalesce(new_shows_from, now()), ends_at = new_ends_at
    where join_prompt_promotions.id = promotion_id
    returning id into saved_id;
  end if;
  -- Step 4: the audit log, before and after.
  perform public.log_staff_action('join_prompt.promotion_saved', 'join_prompt_promotions', saved_id::text,
    null, null, before_values,
    (select to_jsonb(promotions) from public.join_prompt_promotions as promotions where promotions.id = saved_id));
  return saved_id;
end;
$$;

comment on function public.admin_save_join_prompt_promotion(text, text, uuid, timestamptz, timestamptz) is
  'Staff with the website area: writes or changes a promotion line of the join prompt, in the audit log (board A19).';

revoke all on function public.admin_save_join_prompt_promotion(text, text, uuid, timestamptz, timestamptz) from public;
grant execute on function public.admin_save_join_prompt_promotion(text, text, uuid, timestamptz, timestamptz) to authenticated;

-- admin_remove_join_prompt_promotion: takes a line away for good.
-- Inputs: the line's ID. Returns: nothing.
-- Errors: insufficient_privilege without the website area (act); no_data_found when it is gone.
-- Where it fits: the Join prompt tab's Remove; written to the audit log with the words it had.
create or replace function public.admin_remove_join_prompt_promotion(promotion_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  before_values jsonb;
begin
  if not public.staff_may('website_cms', 'act') then
    raise exception 'Only staff with the website area can change the join prompt.' using errcode = 'insufficient_privilege';
  end if;
  delete from public.join_prompt_promotions where join_prompt_promotions.id = promotion_id
  returning to_jsonb(join_prompt_promotions) into before_values;
  if before_values is null then
    raise exception 'That promotion line is not there any more.' using errcode = 'no_data_found';
  end if;
  perform public.log_staff_action('join_prompt.promotion_removed', 'join_prompt_promotions', promotion_id::text,
    null, null, before_values, null);
end;
$$;

comment on function public.admin_remove_join_prompt_promotion(uuid) is
  'Staff with the website area: takes a promotion line of the join prompt away, in the audit log (board A19).';

revoke all on function public.admin_remove_join_prompt_promotion(uuid) from public;
grant execute on function public.admin_remove_join_prompt_promotion(uuid) to authenticated;
