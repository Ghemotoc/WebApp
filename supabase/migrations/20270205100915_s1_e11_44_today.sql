-- S1-E11-44: Today replaces the dashboard (STAFF-2; staff redesign approved by Robert,
-- 27 Nov 2026).
--
-- What it adds:
--   - staff_today(): the "Needs you" list on /staff. Every waiting item from the areas the caller
--     can act on (cases, pictures, removal orders, moderator mail, appeals, support tickets,
--     manual age checks, data requests, teacher checks), soonest deadline first, at most 50 rows.
--     Each row has its kind, the ID its page takes, a short label, a few words of detail, the
--     deadline (or none), when it started waiting and one action: claim or open.
--   - staff_today_last_closed(): when the caller's areas last closed an item, for the empty list
--     ("Nothing waits for you.").
-- Who calls it: src/features/staff/api/staffToday.ts (StaffTodayPage).
-- Rules:
--   - It reads only the existing queues, with the same "waiting" rules as staff_dashboard()
--     (S1-E11-41), and only areas where the caller may act (staff_may(area, 'act'), which asks
--     for a staff session too; architecture 1.8.3). A safeguarding case also needs the
--     safeguarding permission (may_see_case()).
--   - It returns no email address, no year of birth and no message text: a manual age check and a
--     teacher check show only that one waits (least privilege, architecture 1.8.3).

/**
 * today_moderation_items: the moderation part of the Needs you list.
 *
 * Inputs: none; reads the caller's permissions.
 * Returns: open cases (removal orders flagged), held pictures and open moderator mail, as
 *   (kind, record_id, label, detail, deadline_at, waiting_since, action, is_removal_order).
 * Errors: none; staff_today() checked the staff session.
 * Where it fits: staff_today(), step 2. A case is "claim" when nobody holds it, or the claim is
 *   older than the setting case_claim_minutes (S1-E10-03b); otherwise "open".
 */
create function public.today_moderation_items()
returns table (kind text, record_id text, label text, detail text, deadline_at timestamptz,
  waiting_since timestamptz, action text, is_removal_order boolean)
language sql
stable
security definer
set search_path = ''
as $$
  -- Step 1: open cases and held pictures, the same rows the queue and staff_dashboard() count.
  select
    case when cases.item_type = 'picture' then 'picture' else 'case' end,
    cases.id::text,
    cases.reference,
    public.reportable_item_summary(cases.item_type, cases.item_id),
    cases.deadline_at,
    cases.received_at,
    case
      when cases.claimed_by_user_id is null
        or cases.claimed_at < now() - make_interval(mins =>
          coalesce((public.setting_value('case_claim_minutes'))::text::integer, 60))
        then 'claim'
      else 'open'
    end,
    cases.source = 'authority_order'
  from public.cases
  where cases.status = 'open'
    and public.may_see_case(cases.is_safeguarding)
  union all
  -- Step 2: moderator mail still open (S1-E10-11), unassigned or assigned to the caller.
  select 'mail', threads.reference, threads.reference, threads.subject, null::timestamptz,
    threads.last_message_at, 'open', false
  from public.moderator_mail_threads as threads
  where threads.status = 'open'
    and (threads.assigned_to_user_id is null or threads.assigned_to_user_id = auth.uid());
$$;
comment on function public.today_moderation_items() is
  'Internal: the moderation rows of the Today list (cases, pictures, removal orders, mail); S1-E11-44.';
revoke execute on function public.today_moderation_items() from public, anon, authenticated;

/**
 * today_people_items: the appeals, support, age check, data request and teacher check part of
 * the Needs you list, each only when the caller may act in that area.
 *
 * Inputs: none; reads the caller's permissions.
 * Returns: rows in the same shape as today_moderation_items(); every action is "open".
 * Errors: none; staff_today() checked the staff session.
 * Where it fits: staff_today(), step 3. A data request's deadline is the end of its due day, or
 *   of its extended day (GDPR art. 12(3); S1-E11-09).
 */
create function public.today_people_items()
returns table (kind text, record_id text, label text, detail text, deadline_at timestamptz,
  waiting_since timestamptz, action text, is_removal_order boolean)
language sql
stable
security definer
set search_path = ''
as $$
  -- Step 1: appeals waiting for a second moderator (S1-E10-07); safeguarding stays hidden.
  select 'appeal', appeals.reference, appeals.reference, null::text, null::timestamptz,
    appeals.created_at, 'open', false
  from public.appeals
  join public.statements_of_reasons on statements_of_reasons.id = appeals.statement_id
  left join public.cases on cases.id = statements_of_reasons.case_id
  where appeals.status = 'open' and public.staff_may('appeals', 'act')
    and public.may_see_case(coalesce(cases.is_safeguarding, false))
  union all
  -- Step 2: support tickets that still need the team (S1-E11-13), never marked spam.
  select 'ticket', tickets.number::text, '#' || tickets.number, tickets.subject, null,
    tickets.created_at, 'open', false
  from public.support_tickets as tickets
  where tickets.status in ('new', 'open') and not tickets.is_spam
    and public.staff_may('support_tickets', 'act')
  union all
  -- Step 3: manual age checks waiting for staff (S1-E2-08b). No year of birth here.
  select 'age_check', checks.id::text, null, null, null, checks.created_at, 'open', false
  from public.manual_age_checks as checks
  where checks.status = 'open' and public.staff_may('users', 'act')
  union all
  -- Step 4: data requests still open, with their legal deadline (S1-E11-09).
  select 'data_request', requests.id::text, requests.reference, requests.request_type::text,
    (coalesce(requests.extended_to, requests.due_on) + 1)::timestamp
      at time zone 'Europe/Bucharest',
    requests.created_at, 'open', false
  from public.data_requests as requests
  where requests.state = 'open' and public.staff_may('data_requests', 'act')
  union all
  -- Step 5: teacher checks waiting for staff (S1-E2-11). No proof or school address here.
  select 'teacher_check', checks.id::text, null, null, null, checks.created_at, 'open', false
  from public.teacher_checks as checks
  where checks.status = 'waiting_for_staff' and public.staff_may('schools', 'act');
$$;
comment on function public.today_people_items() is
  'Internal: the appeals, support, age check, data request and teacher check rows of the Today list; S1-E11-44.';
revoke execute on function public.today_people_items() from public, anon, authenticated;

/**
 * staff_today: the Needs you list on /staff (S1-E11-44, criterion 1).
 *
 * Inputs: none; the caller is the signed-in staff member.
 * Returns: at most 50 rows as (kind, record_id, label, detail, deadline_at, waiting_since, action,
 *   is_removal_order): open removal orders first, then the soonest deadline, then the oldest
 *   item without a deadline.
 * Errors: insufficient_privilege (42501) outside a staff session.
 * Where it fits: StaffTodayPage → staffToday.ts → here → the queue tables.
 */
create function public.staff_today()
returns table (kind text, record_id text, label text, detail text, deadline_at timestamptz,
  waiting_since timestamptz, action text, is_removal_order boolean)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Step 1: only a live staff session sees the list (architecture 1.8.1).
  if not public.is_staff_session() then
    raise exception 'Only staff in a staff session can see Today.'
      using errcode = 'insufficient_privilege';
  end if;

  -- Step 2: moderation rows, only for those who may act on moderation.
  -- Step 3: every other area, each checked on its own inside the helper.
  return query
    select items.*
    from (
      select * from public.today_moderation_items() where public.staff_may('moderation', 'act')
      union all
      select * from public.today_people_items()
    ) as items
    order by items.is_removal_order desc, items.deadline_at asc nulls last,
      items.waiting_since asc
    limit 50;
end;
$$;
comment on function public.staff_today() is
  'The Needs you list on /staff: waiting items from the areas the caller can act on, soonest deadline first, at most 50 (S1-E11-44).';
revoke all on function public.staff_today() from public;
grant execute on function public.staff_today() to authenticated;

/**
 * staff_today_last_closed: when an item in the caller's areas was last closed.
 *
 * Inputs: none; the caller is the signed-in staff member.
 * Returns: the latest close among the areas the caller may act on, or null when none ever closed.
 * Errors: insufficient_privilege (42501) outside a staff session.
 * Where it fits: StaffTodayPage's empty list, "Nothing waits for you." with this time
 *   (criterion 3).
 */
create function public.staff_today_last_closed()
returns timestamptz
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Step 1: only a live staff session may ask (architecture 1.8.1).
  if not public.is_staff_session() then
    raise exception 'Only staff in a staff session can see Today.'
      using errcode = 'insufficient_privilege';
  end if;

  -- Step 2: the latest close in each area the caller may act on; greatest() skips nulls.
  return greatest(
    (select max(cases.decided_at) from public.cases
      where public.staff_may('moderation', 'act') and public.may_see_case(cases.is_safeguarding)),
    (select max(appeals.decided_at) from public.appeals where public.staff_may('appeals', 'act')),
    (select max(coalesce(tickets.solved_at, tickets.closed_at)) from public.support_tickets as tickets
      where public.staff_may('support_tickets', 'act')),
    (select max(checks.decided_at) from public.manual_age_checks as checks
      where public.staff_may('users', 'act')),
    (select max(requests.closed_at) from public.data_requests as requests
      where public.staff_may('data_requests', 'act')),
    (select max(checks.decided_at) from public.teacher_checks as checks
      where public.staff_may('schools', 'act')));
end;
$$;
comment on function public.staff_today_last_closed() is
  'When an item in the caller''s staff areas was last closed, for the empty Today list (S1-E11-44).';
revoke all on function public.staff_today_last_closed() from public;
grant execute on function public.staff_today_last_closed() to authenticated;
