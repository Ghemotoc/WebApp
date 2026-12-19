-- PICTURES-LIVE: picture uploads go live with no picture check; moderation works from reports
-- (Robert, 18 Dec 2026, 21:34 UTC: "I want cookbook set live, but I also want image upload set
-- live. We will set up the securuty later." and "At the moment, no check at all. We only work with
-- reports. If people report it's inappropriate, then we take it down.").
--
-- What it changes:
-- 1. A new flag, picture_check (off). While it is off, a member's picture is passed the moment it
--    is registered: no checking service and no moderator hold, also for under-16 uploaders and
--    All ages or 13+ stories. Turning it on brings back the whole S1-E10-05 path unchanged
--    (/api/picture-check, record_picture_check() and picture_needs_person()), so the real check
--    slots back in without new code. Sponsor creatives keep their staff review either way.
-- 2. The flag picture_uploads goes on, so covers, profile pictures, chapter pictures, drawings,
--    Story Atlas pictures, space banners and logos and signature pictures can be uploaded.
-- 3. A report about a picture goes to the same-day tier at the latest (attach_report_to_case()).
--    Covers are reported with their story and profile pictures with their profile; staff hide a
--    cover (admin_update_story) or reset a profile picture (admin_set_member_detail) as before,
--    and reject a chapter picture from its case (admin_reject_picture).
-- Who calls it: the register_*_picture() functions insert into picture_checks; the triggers here
--   run on that insert.
-- What it calls next: show_passed_avatar() for a profile picture, as record_picture_check() does
--   when a check passes.
-- No table, policy, grant or personal data is added. Local and e2e databases turn picture_check
--   on in supabase/seed.sql, so the tests keep running the check path.
-- Tests: supabase/tests/database/557-pictures-live-no-check.test.sql.

-- Step 1: the switch. Off on staging and the live site; supabase/seed.sql turns it on locally.
insert into public.feature_flags (key, is_enabled, is_public, description)
values
  ('picture_check', false, false,
   'While on, every uploaded picture waits for the picture check (S1-E10-05) and, where the rules ask, a moderator before anyone else sees it. While off, pictures show at once and moderation works from reports (PICTURES-LIVE, Robert, 18 Dec 2026).')
on conflict (key) do nothing;

-- Step 2: uploads on (Robert, 18 Dec 2026, 21:34 UTC).
update public.feature_flags set is_enabled = true where key = 'picture_uploads';

/**
 * pass_picture_without_check: trigger before a picture_checks row is inserted. While the
 * picture_check flag is off it marks the picture passed at once, with provider 'none', so it
 * shows without a checking service or a moderator (PICTURES-LIVE).
 *
 * Inputs: the new row. Returns: the row, passed when the check is off; unchanged when the check
 *   is on or the picture is a sponsor creative (sponsor creatives keep their staff review).
 * Raises nothing.
 * Where it fits: runs inside every register_*_picture() call; record_picture_check() then leaves
 *   a passed picture as it is.
 */
create or replace function public.pass_picture_without_check()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Step 1: the check is on, or a sponsor creative: the usual pending row.
  if public.is_feature_enabled('picture_check') or new.kind = 'sponsor_creative' then
    return new;
  end if;
  -- Step 2: no check: passed now, with no flags and no service named.
  new.status := 'passed';
  new.provider := 'none';
  new.flags := '{}'::jsonb;
  new.checked_at := now();
  return new;
end;
$$;

comment on function public.pass_picture_without_check() is
  'Trigger: passes a new picture at once while the picture_check flag is off; sponsor creatives excepted (PICTURES-LIVE).';

revoke all on function public.pass_picture_without_check() from public, anon, authenticated;

create trigger picture_checks_pass_without_check
  before insert on public.picture_checks
  for each row execute function public.pass_picture_without_check();

/**
 * show_avatar_passed_on_insert: trigger after a picture_checks row is inserted. A profile picture
 * that was passed at once (the check is off) becomes the member's picture straight away, as
 * record_picture_check() does when a check passes.
 *
 * Inputs: the new row. Returns: nothing (after trigger). Raises nothing.
 * Where it fits: runs after pass_picture_without_check(), only for passed avatars.
 */
create or replace function public.show_avatar_passed_on_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.show_passed_avatar(new);
  return null;
end;
$$;

comment on function public.show_avatar_passed_on_insert() is
  'Trigger: shows a profile picture that was passed as it was registered (PICTURES-LIVE).';

revoke all on function public.show_avatar_passed_on_insert() from public, anon, authenticated;

create trigger picture_checks_show_passed_avatar
  after insert on public.picture_checks
  for each row
  when (new.status = 'passed' and new.kind = 'avatar')
  execute function public.show_avatar_passed_on_insert();

/**
 * attach_report_to_case: as in S1-E10-03a, with one change (PICTURES-LIVE): a report about a
 * picture is in the same-day tier at the latest, because no check runs before a picture shows.
 *
 * Inputs: the new report. Returns: the case's ID. Raises nothing of its own.
 * Where it fits: report_item() and the public notice form, through the reports trigger.
 */
create or replace function public.attach_report_to_case(new_report public.reports)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  reason_tier public.report_reason_tiers;
  open_case public.cases;
  new_deadline timestamptz;
begin
  select * into reason_tier from public.report_reason_tiers where reason = new_report.reason;
  -- Step 0 (PICTURES-LIVE): no check runs before a picture shows, so a report about a picture is
  -- looked at the same day at the latest, whatever reason the reporter picked.
  if new_report.item_type = 'picture' and public.tier_rank(reason_tier.tier) > public.tier_rank('same_day') then
    reason_tier.tier := 'same_day';
  end if;
  select * into open_case from public.cases
    where item_type = new_report.item_type and item_id = new_report.item_id and status = 'open'
    for update;
  if open_case.id is null then
    -- Step 1: a new case, referenced like its first report.
    insert into public.cases (reference, user_id, item_type, item_id, source, tier, received_at,
                              deadline_at, top_reason, report_count, reporter_under_18, is_safeguarding)
    values (new_report.reference, new_report.reported_user_id, new_report.item_type, new_report.item_id,
            'report', reason_tier.tier, new_report.created_at,
            new_report.created_at + make_interval(hours => public.tier_hours(reason_tier.tier)),
            new_report.reason, 1, new_report.reporter_age_band in ('under_13', '13_to_15', '16_to_17'),
            reason_tier.is_safeguarding)
    returning * into open_case;
    return open_case.id;
  end if;
  -- Step 2: join the open case; the more urgent tier and the earliest deadline win.
  new_deadline := open_case.received_at + make_interval(hours => public.tier_hours(reason_tier.tier));
  update public.cases set
    report_count = report_count + 1,
    reporter_under_18 = reporter_under_18 or new_report.reporter_age_band in ('under_13', '13_to_15', '16_to_17'),
    is_safeguarding = is_safeguarding or reason_tier.is_safeguarding,
    tier = case when public.tier_rank(reason_tier.tier) < public.tier_rank(tier) then reason_tier.tier else tier end,
    top_reason = case when public.tier_rank(reason_tier.tier) < public.tier_rank(tier) then new_report.reason else top_reason end,
    deadline_at = least(deadline_at, new_deadline)
  where id = open_case.id;
  return open_case.id;
end;
$$;


comment on function public.attach_report_to_case(public.reports) is
  'Internal: opens or joins the item''s open case for a new report; picture reports wait a day at most (S1-E10-03a, PICTURES-LIVE).';
