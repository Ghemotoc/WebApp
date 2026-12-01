-- S1-E11-41: a side menu that folds (STAFF-1; staff redesign approved by Robert, 27 Nov 2026).
--
-- What it changes:
--   - staff_dashboard() gains one number, moderation.removalOrders: the removal orders (cases
--     from an authority order, S1-E10-09) still open. The folding side menu reads it to open the
--     Safety group on every staff page and show the group's number in the warning colour while
--     an order waits (S1-E11-41, criterion 6). The rest of the function is unchanged from
--     waitlist1_02 (which last redefined it).
-- Who calls it: src/features/staff/api/staffDashboard.ts (the home page tiles and, from this
--   story, the side menu's group numbers through useStaffDashboard).
-- Rules: no new table, so no new policy (CLAUDE.md rule 1). Counts only, nothing personal, so
--   reading it is not a sensitive read (architecture 1.8.3).

/**
 * staff_dashboard: the admin site's numbers at a glance, one entry per area the caller may view.
 *
 * Inputs: none; it reads the caller's staff session and areas.
 * Returns: a JSON object of counts by area (moderation, appeals, schools, dataRequests,
 *   supportTickets, metrics, logs, waitlist), leaving out every area the caller may not view.
 * Errors: insufficient_privilege (42501) outside a live staff session.
 * Where it fits: the home page's tiles (DASH-1) and the side menu's group numbers (S1-E11-41).
 */
create or replace function public.staff_dashboard()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  numbers jsonb := '{}'::jsonb;
  may_see_safeguarding boolean := public.staff_may('safeguarding', 'view');
begin
  -- Step 1: only a live staff session gets numbers (architecture 1.8.1).
  if not public.is_staff_session() then
    raise exception 'Only staff in a staff session can see the dashboard.'
      using errcode = 'insufficient_privilege';
  end if;

  -- Step 2: moderation: reports waiting for a decision, those past their deadline, the
  -- pictures waiting for a reviewer and the removal orders still open (the same cases admin_pictures_to_check() lists, counted
  -- here without opening any file).
  if public.staff_may('moderation', 'view') then
    numbers := numbers || jsonb_build_object('moderation', jsonb_build_object(
      'waiting', (select count(*) from public.cases
        where cases.status = 'open' and cases.item_type <> 'picture'
          and (not cases.is_safeguarding or may_see_safeguarding)),
      'overdue', (select count(*) from public.cases
        where cases.status = 'open' and cases.item_type <> 'picture' and cases.deadline_at < now()
          and (not cases.is_safeguarding or may_see_safeguarding)),
      'pictures', (select count(*) from public.cases
        join public.picture_checks as picture on picture.id = cases.item_id
        where cases.item_type = 'picture' and cases.status = 'open' and not cases.is_safeguarding
          and cases.source in ('picture_review', 'picture_check') and picture.status = 'held'),
      -- Removal orders still open (S1-E10-09). They are already counted in "waiting"; the side
      -- menu needs them apart, to open the Safety group and show its number in the warning colour
      -- on every staff page (S1-E11-41). Every moderator sees these cases in the queue anyway, so
      -- the count tells them nothing new.
      'removalOrders', (select count(*) from public.cases
        where cases.status = 'open' and cases.source = 'authority_order'
          and (not cases.is_safeguarding or may_see_safeguarding))));
  end if;

  -- Step 3: appeals waiting for a second moderator (S1-E10-07).
  if public.staff_may('appeals', 'view') then
    numbers := numbers || jsonb_build_object('appeals', jsonb_build_object(
      'open', (select count(*) from public.appeals where appeals.status = 'open')));
  end if;

  -- Step 4: teacher checks waiting for staff (S1-E2-11).
  if public.staff_may('schools', 'view') then
    numbers := numbers || jsonb_build_object('schools', jsonb_build_object(
      'teacherChecks', (select count(*) from public.teacher_checks
        where teacher_checks.status = 'waiting_for_staff')));
  end if;

  -- Step 5: data requests still open, and those past their legal deadline (GDPR art. 12(3):
  -- one month, extendable by two; S1-E11-09).
  if public.staff_may('data_requests', 'view') then
    numbers := numbers || jsonb_build_object('dataRequests', jsonb_build_object(
      'open', (select count(*) from public.data_requests where data_requests.state = 'open'),
      'overdue', (select count(*) from public.data_requests
        where data_requests.state = 'open'
          and coalesce(data_requests.extended_to, data_requests.due_on) < current_date)));
  end if;

  -- Step 6: support tickets that still need the team (new or open; S1-E11-13).
  if public.staff_may('support_tickets', 'view') then
    numbers := numbers || jsonb_build_object('supportTickets', jsonb_build_object(
      'open', (select count(*) from public.support_tickets
        where support_tickets.status in ('new', 'open'))));
  end if;

  -- Step 7: sign-ups in the last 7 days, an aggregate the metrics area already shows (S1-E11-04).
  if public.staff_may('metrics', 'view') then
    numbers := numbers || jsonb_build_object('metrics', jsonb_build_object(
      'signUpsThisWeek', (select count(*) from public.profiles
        where profiles.created_at > now() - interval '7 days' and profiles.deleted_at is null)));
  end if;

  -- Step 8: calls that failed on our side or the network, and browser crashes, in the last
  -- 24 hours (LOGS-1). A refused call (client_error) is often the rules working, so it isn't
  -- counted as a failure here.
  if public.staff_may('call_log', 'view') then
    numbers := numbers || jsonb_build_object('logs', jsonb_build_object(
      'failedCalls', (select count(*) from public.call_log
        where call_log.created_at > now() - interval '24 hours'
          and call_log.outcome in ('server_error', 'network_error')),
      'crashes', (select count(*) from public.client_errors
        where client_errors.created_at > now() - interval '24 hours')));
  end if;

  -- Step 9: people still waiting on the list (WAITLIST-1).
  if public.staff_may('waitlist', 'view') then
    numbers := numbers || jsonb_build_object('waitlist', jsonb_build_object(
      'waiting', (select count(*) from public.waitlist_entries
        join public.profiles on profiles.id = waitlist_entries.user_id
        where waitlist_entries.admitted_at is null and profiles.deleted_at is null)));
  end if;

  return numbers;
end;
$$;

revoke all on function public.staff_dashboard() from public;
grant execute on function public.staff_dashboard() to authenticated;
