/*
 * S1-E13-13: the list of banned people's data copies that wait for staff (Oscar, BUILD ORDER, and Vera,
 * PRIVACY, 23 Dec 2026; GDPR art. 12(3) and 15).
 *
 * Why: a copy of the data leaves by itself, except when staff must check something first (S1-E13-10):
 * a case about a sexual image of a child, or an address that was never confirmed. Until now such a copy
 * showed only on the account's own page, so nobody saw that a month was running out.
 *
 * What it does:
 * 1. banned_copies_waiting() finds every copy that is owed and held back by a check, with the day it is
 *    due: one month after the ban, or the day a request is due.
 * 2. admin_banned_copies_waiting() gives the list to the staff who may send a copy. A copy held back by a
 *    case about a child is in it only for staff with the safeguarding permission.
 * There is nothing to tick off: a copy leaves the list when staff send the link or plan the deletion,
 * because that records the check (record_banned_copy_check()).
 * Behind the switch `banned_account_rights`, which stays off until this list is live.
 * Test: supabase/tests/database/638-copies-waiting-for-a-check.test.sql.
 */

/* ---------- 1. What waits, and until when ---------- */

/*
 * banned_copies_waiting: the copies that are owed to a banned person and that a staff check holds back.
 *
 * Returns: one row per account: whose, what to check, why it is owed (ban, request, closing or
 * twelve_months), the data request if there is one, and the day it is due; the earliest day counts.
 * Who calls it: admin_banned_copies_waiting(). What it calls: banned_copy_checks(), banned_copy_may_go()
 * and banned_content_terms().
 * An address that was never confirmed waits for the person, not for staff, until the person asks: only
 * their own message can show whose address it is. So a ban alone doesn't put it in the list.
 */
create or replace function public.banned_copies_waiting()
returns table (user_id uuid, checks text[], owed_for text, request_id uuid, due_on date)
language sql stable security definer set search_path = '' as $$
  with held as materialized (
    -- Step 1: every live ban whose copy can't leave before a check.
    select bans.user_id, bans.starts_at, needed.checks, links.sent_at, links.opened_at
    from public.sanctions as bans
    left join public.banned_account_copy_links as links on links.sanction_id = bans.id
    cross join lateral (select public.banned_copy_checks(bans.user_id) as checks) as needed
    where bans.kind = 'ban' and bans.lifted_at is null
      and public.is_feature_enabled('banned_account_rights')
      and (public.live_ban_with_copy(bans.user_id)).id = bans.id
      and not public.banned_copy_may_go(bans.user_id, links.checked_for, links.checked_at)
      -- An account that is deleted has nothing left to copy.
      and not exists (select 1 from public.account_deletions as done
                      where done.user_id = bans.user_id and done.content_deleted_at is not null)
  ), owed as (
    -- Step 2a: the copy that goes with the ban, until it was opened once.
    select held.user_id, 'ban' as owed_for, null::uuid as request_id,
      (greatest(held.starts_at, (public.setting_value('banned_account_rights_since') #>> '{}')::timestamptz)
        at time zone 'Europe/Bucharest' + interval '1 month')::date as due_on
    from held
    where held.opened_at is null and held.checks <> array['email_not_confirmed']
    union all
    -- Step 2b: a request the person sent, until a link left after it. A parent's own copy goes another way.
    select held.user_id, 'request', requests.id, public.data_request_deadline(requests)
    from held join public.data_requests as requests on requests.user_id = held.user_id
    where requests.state = 'open' and requests.identity <> 'denied'
      and requests.request_type in ('copy', 'move', 'delete')
      and (requests.request_type = 'delete' or not requests.goes_to_parent)
      and (held.sent_at is null or held.sent_at < requests.created_at)
    union all
    -- Step 2c: an account that was closing when the ban came: its letter holds the copy (S1-E13-11).
    select held.user_id, 'closing', null, (closing.requested_at at time zone 'Europe/Bucharest' + interval '1 month')::date
    from held join public.account_deletions as closing on closing.user_id = held.user_id
    where closing.reason = 'requested' and closing.cancelled_at is null and closing.completed_at is null
      and (closing.letter_queued_at is null or held.sent_at is null or held.sent_at < closing.letter_queued_at)
    union all
    -- Step 2d: the content goes after twelve months, and the copy goes first (S1-E13-12).
    select held.user_id, 'twelve_months', null, (terms.ends_at at time zone 'Europe/Bucharest')::date
    from held join public.banned_content_terms() as terms on terms.user_id = held.user_id
    where public.setting_value('banned_content_deletion') = '"delete"'::jsonb
      and terms.ends_at <= now() + make_interval(days => public.keep_setting('banned_content_notice_days', 30))
  )
  -- Step 3: one row per account, with the day that comes first.
  select distinct on (owed.user_id) owed.user_id, held.checks, owed.owed_for, owed.request_id, owed.due_on
  from owed join held on held.user_id = owed.user_id
  order by owed.user_id, owed.due_on, owed.request_id nulls last;
$$;
comment on function public.banned_copies_waiting() is
  'Internal: the data copies of banned people that a staff check holds back, with the day each is due (S1-E13-13).';
revoke execute on function public.banned_copies_waiting() from public, anon, authenticated;

/* ---------- 2. The list staff see ---------- */

/*
 * admin_banned_copies_waiting: the list on Staff › Data requests and Staff › Moderation, first due first.
 *
 * Returns: a list of {user_id, handle, checks, owed_for, request_id, request_reference, due_on}, empty
 * when nothing waits or the switch is off. The request's ID only for staff who can open it.
 * Errors: insufficient_privilege (hint not_allowed) for anyone who can't send a copy.
 * Who calls it: the WaitingCopies panel (src/features/data-requests/). What it calls: banned_copies_waiting().
 * A case about a child is left out without a word for staff without the safeguarding permission, so the
 * list never tells them that it exists (Q6, 23 Oct 2026; Vera, 23 Dec 2026).
 */
create or replace function public.admin_banned_copies_waiting()
returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  -- Step 1: the staff who may send a copy: moderation and support.
  if not public.may_send_banned_copy() then
    raise exception 'Only moderation and support staff can see this.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  -- Step 2: the list, without what this person may not know about.
  return coalesce((
    select jsonb_agg(jsonb_build_object(
        'user_id', waiting.user_id, 'handle', profiles.handle, 'checks', to_jsonb(waiting.checks),
        'owed_for', waiting.owed_for,
        'request_id', case when public.staff_may('data_requests', 'act') then waiting.request_id end,
        'request_reference', requests.reference, 'due_on', waiting.due_on)
      order by waiting.due_on, profiles.handle)
    from public.banned_copies_waiting() as waiting
    join public.profiles on profiles.id = waiting.user_id
    left join public.data_requests as requests on requests.id = waiting.request_id
    where not (waiting.checks && array['case_open', 'child_image'])
       or public.staff_may('safeguarding', 'act')), '[]'::jsonb);
end;
$$;
comment on function public.admin_banned_copies_waiting() is
  'The data copies of banned people that wait for a staff check, first due first; one about a child only for safeguarding staff (S1-E13-13).';
revoke execute on function public.admin_banned_copies_waiting() from public, anon;
grant execute on function public.admin_banned_copies_waiting() to authenticated;
