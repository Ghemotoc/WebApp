-- Migration: "N people writing right now" with their faces, under the landing's hero (HERO-2;
-- board A02, the faces strip).
--
-- Why: the faces strip was approved with the new look (Robert, 4 Dec 2026, 09:18 and 21:11 UTC:
-- members 18 and over writing right now, each face a link to the profile, hidden when nobody
-- writes, WITH an opt-out), postponed in NEWLOOK-3b and never built; Robert spotted it missing on
-- the live home page on 12 Dec 2026, 04:51 UTC.
--
-- What it adds:
-- 1. profiles.shows_in_writing_now: the member's switch "Show me in Writing right now" in
--    Settings › Privacy. Null means "not chosen": on for adults (Robert's opt-out, 4 Dec 2026,
--    21:11 UTC). Under 18 a face is never shown, whatever the switch says.
--    shows_in_writing_now_of() reads it; set_shows_in_writing_now() changes it;
--    my_privacy_settings() returns it.
-- 2. The flag writing_now_row, ON: Privacy notice 1.1 names the strip (LEGAL, PR #843, approved
--    by Robert 12 Dec 2026 and merged before this migration; legal basis legitimate interest,
--    with the switch as the way to object). Staff can turn it off; with the flag off
--    writing_right_now() returns no one.
-- 3. writing_right_now(): for anyone, visitors included, how many members saved or published a
--    chapter in the last 7 days (a total only; Robert, 12 Dec 2026, 05:21 UTC: "wrote within the
--    past week", and the line doesn't show when nobody has) and the faces of up to six of them: adults whose
--    profile is open to everyone (profile_is_searchable(), the same test search engines use),
--    with the switch on, never staff, the classics account, a suspended or banned member, or
--    someone who blocked the viewer or whom the viewer blocked (CLAUDE.md rule 6). A face carries
--    the username and the name shown, never a user ID (CLAUDE.md rule 15).
-- 4. Indexes on chapters.draft_saved_at and chapters.first_published_at, so the 7-day window
--    reads only recent saves and publishes.
--
-- What it stores: nothing new about anyone apart from the switch; "writing right now" is worked
-- out from draft_saved_at and first_published_at, which saving and publishing already write.
-- Who calls it: LandingFacts on the home page (writing_right_now()), Settings › Privacy (the
--   switch). What it calls next: profile_is_searchable(), age_band_of(), is_staff_account(),
--   is_classics_account(), active_sanction(), is_blocked_with().

/* ---------- 1. The switch ---------- */

alter table public.profiles
  add column shows_in_writing_now boolean;
comment on column public.profiles.shows_in_writing_now is
  'Show me in Writing right now (HERO-2): null until chosen, which counts as on for adults; never shown under 18. Private to the member.';

/**
 * shows_in_writing_now_of: may this member's face show in "writing right now"?
 * Input: person_id. Returns: their choice, or, until they choose, true for adults; always false
 *   under 18 or of unknown age (Robert, 4 Dec 2026, 09:18 UTC: members 18 and over only).
 * Internal: writing_right_now(), my_privacy_settings().
 */
create function public.shows_in_writing_now_of(person_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select public.age_band_of(profiles.id) = '18_plus' and coalesce(profiles.shows_in_writing_now, true)
  from public.profiles where profiles.id = person_id;
$$;
comment on function public.shows_in_writing_now_of(uuid) is
  'Internal: whether the member''s face may show in Writing right now: adults only, on until they turn it off (HERO-2).';
revoke execute on function public.shows_in_writing_now_of(uuid) from public, anon, authenticated;

/**
 * set_shows_in_writing_now: the signed-in member turns "Show me in Writing right now" on or off.
 * Input: should_show (null counts as off). Returns nothing.
 * Errors: insufficient_privilege when signed out (require_live_profile()).
 * Where it fits: Settings › Privacy → this → profiles.shows_in_writing_now. Off takes the face out
 *   of the strip from the next time the page asks (the total still counts the draft save).
 */
create function public.set_shows_in_writing_now(should_show boolean)
returns void
language sql security definer set search_path = ''
as $$
  update public.profiles set shows_in_writing_now = coalesce(should_show, false), updated_at = now()
  where profiles.id = public.require_live_profile();
$$;
comment on function public.set_shows_in_writing_now(boolean) is
  'The signed-in member turns Show me in Writing right now on or off (HERO-2).';
revoke execute on function public.set_shows_in_writing_now(boolean) from public, anon;
grant execute on function public.set_shows_in_writing_now(boolean) to authenticated;

/**
 * my_privacy_settings: as in S1-E15-06, plus shows_in_writing_now (HERO-2).
 */
create or replace function public.my_privacy_settings()
returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object(
    'profile_audience', public.profile_audience_of(profiles),
    'library_audience', profiles.library_visible_to,
    'shows_online_status', profiles.shows_online_status,
    'message_audience', public.message_audience_of(profiles),
    'is_under_18', public.message_age_group(profiles) <> 'adult',
    'suggest_me', coalesce(public.suggests_me(profiles.id), false),
    'parent_spotlight', case
      when public.age_band_of(profiles.id) <> '13_to_15' then 'not_needed'
      when public.has_spotlight_consent(profiles.id) then 'agreed'
      when exists (select 1 from public.parental_consents
                   where parental_consents.user_id = profiles.id and parental_consents.status = 'agreed'
                     and parental_consents.spotlight_requested_at is not null
                     and parental_consents.spotlight_requested_at
                         > coalesce(parental_consents.spotlight_withdrawn_at, '-infinity')) then 'asked'
      else 'none'
    end,
    'can_ask_parent', public.age_band_of(profiles.id) = '13_to_15' and public.has_parental_consent(profiles.id),
    'shows_reader_level', profiles.shows_reader_level,
    -- MUST-1b: whether the browser asks "Post anyway?" before sending what looks like contact details.
    'checks_personal_details', public.checks_personal_details_of(profiles),
    -- S1-E15-06: "Suggestions from my reading".
    'suggests_from_reading', coalesce(public.suggests_from_reading_of(profiles.id), false),
    -- HERO-2: "Show me in Writing right now" (false under 18, where it isn't offered).
    'shows_in_writing_now', coalesce(public.shows_in_writing_now_of(profiles.id), false))
  from public.profiles where profiles.id = public.require_live_profile();
$$;
comment on function public.my_privacy_settings() is
  'The signed-in member''s privacy settings, with Suggest me, the parent''s separate yes, the reading level switch, the personal details heads-up, Suggestions from my reading and Show me in Writing right now (S1-E13-01, S1-E5-11, S1-E2-03b, G7a, MUST-1b, S1-E15-06, HERO-2).';

/* ---------- 2. The flag ---------- */

insert into public.feature_flags (key, is_enabled, is_public, description) values
  ('writing_now_row', true, false,
   'The landing''s "N people writing right now" strip with faces (HERO-2). On since Privacy notice 1.1 names it; off hides the strip.')
on conflict (key) do nothing;

/* ---------- 3. Who is writing right now ---------- */

create index if not exists chapters_draft_saved_at_index
  on public.chapters (draft_saved_at)
  where deleted_at is null and draft_saved_at is not null;

create index if not exists chapters_first_published_at_index
  on public.chapters (first_published_at)
  where deleted_at is null and first_published_at is not null;

/**
 * writing_right_now: the landing's faces strip (HERO-2, board A02).
 * Inputs: none; the viewer is the caller (a visitor too).
 * Returns: {"count": n, "faces": [{"handle", "display_name"}, …]}: how many members saved a
 *   or published a chapter in the last 7 days, and up to six faces, latest first. With the flag
 *   writing_now_row off: {"count": 0, "faces": []}.
 * Errors: none.
 * Where it fits: useWritingRightNow → this, every minute on the home page.
 * It reads chapters and profiles, which their owners guard, so it runs as its owner and returns
 * a total, usernames and the names members show publicly, never a user ID or a story.
 */
create or replace function public.writing_right_now()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with
  -- Step 1: members who saved a chapter draft or published a chapter in the last 7 days, latest
  -- each (Robert, 12 Dec 2026). Two reads, each on its own index. Staff, the classics account and
  -- suspended or banned members never count.
  activity as (
    select chapters.user_id, chapters.draft_saved_at as written_at
    from public.chapters
    where chapters.deleted_at is null
      and chapters.draft_saved_at >= now() - interval '7 days'
    union all
    select chapters.user_id, chapters.first_published_at as written_at
    from public.chapters
    where chapters.deleted_at is null
      and chapters.first_published_at >= now() - interval '7 days'
  ),
  recent as (
    select activity.user_id, max(activity.written_at) as saved_at
    from activity
    where (select feature_flags.is_enabled from public.feature_flags
           where feature_flags.key = 'writing_now_row')
    group by activity.user_id
  ),
  writers as (
    select recent.user_id, recent.saved_at
    from recent
    join public.profiles on profiles.id = recent.user_id and profiles.deleted_at is null
    where not public.is_staff_account(recent.user_id)
      and not public.is_classics_account(recent.user_id)
      and (public.active_sanction(recent.user_id, 'suspension')).id is null
      and (public.active_sanction(recent.user_id, 'ban')).id is null
  ),
  -- Step 2: the faces: adults with a profile open to everyone and the switch on, never between
  -- people who block each other.
  faces as (
    select profiles.handle, coalesce(nullif(btrim(profiles.pen_name), ''), profiles.handle) as display_name,
      writers.saved_at
    from writers
    join public.profiles on profiles.id = writers.user_id
    where public.profile_is_searchable(writers.user_id)
      and public.shows_in_writing_now_of(writers.user_id)
      and not public.is_blocked_with(writers.user_id)
    order by writers.saved_at desc, profiles.handle
    limit 6
  )
  select jsonb_build_object(
    'count', (select count(*) from writers),
    'faces', coalesce((select jsonb_agg(jsonb_build_object('handle', faces.handle,
                                                           'display_name', faces.display_name)
                                        order by faces.saved_at desc, faces.handle)
                       from faces), '[]'::jsonb));
$$;
comment on function public.writing_right_now() is
  'The landing''s faces strip: how many members saved or published a chapter in the last 7 days and up to six adult faces who allow it; nothing while writing_now_row is off (HERO-2).';
revoke execute on function public.writing_right_now() from public;
grant execute on function public.writing_right_now() to anon, authenticated;
