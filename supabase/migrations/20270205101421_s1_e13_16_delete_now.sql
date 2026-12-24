/*
 * S1-E13-16: Delete now, beside "Delete in 14 days" (Robert, 4 Dec 2026, 19:49 UTC; GDPR art. 17).
 *
 * Why: a member who is sure they want to leave had to wait 14 days.
 *
 * What it does:
 * 1. delete_my_account_now() closes the account, deletes it at once and ends every session. It asks for
 *    a fresh log-in, as the 14 days do, and nobody can undo it.
 * 2. There is one way of deleting: finish_account_deletion(), called by this function at once and by
 *    the nightly purge_closed_accounts() after the 14 days. So what a case, an authority's order or the
 *    law keeps, stays exactly as before (account_deletion_rules(), S1-E13-03).
 * 3. An account that the nightly job may not delete yet (account_deletion_must_wait()) is closed and
 *    locked at once, and the nightly job deletes it when it may. The answer is the same.
 * 4. my_account_deletion() says whether Delete now is on and, while the account is closing, whether the
 *    log-in is fresh; my_account_deletion_effects() counts what other people lose.
 *
 * The switch: the flag delete_now is off until the Terms, the Privacy notice and Help describe it.
 * What it replaces: purge_closed_accounts(), cancel_account_deletion() and my_account_deletion().
 * Who calls it: server/delete-account-now.ts (POST /api/delete-account-now), which also sends the
 * email, and src/features/account-deletion/. Test: supabase/tests/database/647-delete-now.test.sql.
 */

/* ---------- 1. The switch and the mark ---------- */

insert into public.feature_flags (key, is_enabled, is_public, description) values
  ('delete_now', false, true,
   'Show "Delete now" beside "Delete in 14 days": the account is deleted at once, with no way back. Turn it on only when the Terms, the Privacy notice and Help describe it (S1-E13-16).')
on conflict (key) do nothing;

alter table public.account_deletions add column is_immediate boolean not null default false;

comment on column public.account_deletions.is_immediate is 'True when the person chose Delete now: the account is locked and nobody can cancel the deletion (S1-E13-16).';

/* ---------- 2. One way of deleting ---------- */

/**
 * account_deletion_must_wait: whether the law or the Terms stop us from deleting an account yet.
 *
 * Input: the account. Returns: true while evidence about an abuse image or a live ban keeps it.
 * Internal: purge_closed_accounts() and delete_my_account_now(), so both follow the same rule.
 */
create function public.account_deletion_must_wait(target_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.abuse_image_evidence
                 where abuse_image_evidence.user_id = target_user_id)
      or (public.active_sanction(target_user_id, 'ban')).id is not null;
$$;

revoke all on function public.account_deletion_must_wait(uuid) from public, anon, authenticated;
comment on function public.account_deletion_must_wait(uuid) is 'Internal: whether an account can''t be deleted yet: evidence about an abuse image, or a live ban (S1-E13-16).';

/**
 * finish_account_deletion: deletes one account for good and marks its request done.
 *
 * Input: the request's ID in account_deletions. Returns: nothing.
 * Internal: purge_closed_accounts() when the 14 days have passed, delete_my_account_now() at once. It
 * calls delete_account_data() (S1-E13-03), which keeps what a case or an order holds.
 */
create function public.finish_account_deletion(target_deletion_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  request public.account_deletions;
begin
  select * into strict request from public.account_deletions
  where account_deletions.id = target_deletion_id;
  -- Step 1: the stories of an account nobody used go to the archive before anything is deleted.
  if request.reason = 'unused' and public.is_feature_enabled('story_archive') then
    perform public.archive_account_stories(request.user_id, request.requested_at);
  end if;
  -- Step 2: everything else, by account_deletion_rules().
  perform public.delete_account_data(request.user_id);
  -- Step 3: the request is done; it stays as the record, with no personal data in it.
  update public.account_deletions set completed_at = now() where account_deletions.id = request.id;
end;
$$;

revoke all on function public.finish_account_deletion(uuid) from public, anon, authenticated;
comment on function public.finish_account_deletion(uuid) is 'Internal: deletes one closing account for good and marks its request done; an unused account''s stories are archived first (S1-E13-16, ARCHIVE-1).';

/**
 * purge_closed_accounts: the nightly deletion, now through the shared functions above (S1-E13-03).
 *
 * Returns: how many accounts it deleted. Called by the pg_cron job purge-closed-accounts.
 */
create or replace function public.purge_closed_accounts()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  request record;
  deleted_count integer := 0;
begin
  for request in
    select account_deletions.id from public.account_deletions
    where account_deletions.delete_after <= now()
      and account_deletions.cancelled_at is null and account_deletions.completed_at is null
      -- Evidence about a child abuse image (part e2b) and a live ban (part f1) keep the account.
      and not public.account_deletion_must_wait(account_deletions.user_id)
    order by account_deletions.delete_after
  loop
    perform public.finish_account_deletion(request.id);
    deleted_count := deleted_count + 1;
  end loop;
  return deleted_count;
end;
$$;

/* ---------- 3. Delete now ---------- */

/**
 * delete_my_account_now: deletes the caller's account at once, open or already closing.
 *
 * Returns: { email, language, handle }, read before the deletion, so our server can write the one
 * email that confirms it; nothing of it is stored.
 * Errors: insufficient_privilege (hint signed_out) without a live or closing account; check_violation
 * with hint switched_off while the flag is off, sign_in_again after an old log-in, staff_account for
 * a staff account. A slow deletion doesn't fail: the account is closed and locked, and the nightly
 * job finishes it.
 */
create function public.delete_my_account_now()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  deletion_id uuid;
  goodbye jsonb;
begin
  -- Step 1: the switch, then the same two checks as request_account_deletion().
  if not public.is_feature_enabled('delete_now') then
    raise exception 'Delete now is off.' using errcode = 'check_violation', hint = 'switched_off';
  end if;
  if not public.account_signed_in_recently() then
    raise exception 'Log in again to confirm.' using errcode = 'check_violation', hint = 'sign_in_again';
  end if;
  if exists (select 1 from public.staff_roles where staff_roles.user_id = caller_id) then
    raise exception 'A staff account can''t be deleted here.' using errcode = 'check_violation', hint = 'staff_account';
  end if;
  -- Step 2: one press at a time, then the address and the names for the email, while we have them.
  perform 1 from public.profiles where profiles.id = caller_id for update;
  select jsonb_build_object('email', users.email, 'language', profiles.locale, 'handle', profiles.handle)
  into goodbye
  from public.profiles join auth.users on users.id = profiles.id where profiles.id = caller_id;
  -- Step 3: the request: the one that waits its 14 days, or a new one that closes the account now.
  deletion_id := public.start_immediate_deletion(caller_id);
  -- Step 4: the deletion itself. When the database's time limit stops it, nothing is half deleted:
  -- the account stays closed and purge_closed_accounts() deletes it tonight.
  begin
    if not public.account_deletion_must_wait(caller_id) then
      perform public.finish_account_deletion(deletion_id);
    end if;
  exception when query_canceled then
    null;
  end;
  -- Step 5: an account that still waits for its deletion can't be logged in to any more.
  update auth.users set banned_until = now() + interval '100 years' where users.id = caller_id;
  return goodbye;
end;
$$;

/**
 * start_immediate_deletion: marks the account's deletion as one that starts now.
 *
 * Input: the account. Returns: the request's ID.
 * Errors: insufficient_privilege (hint signed_out) when the account is neither open nor closing by its
 * owner's choice or for want of use: it is deleted, or a ban has its own steps (S1-E13-11).
 * Internal: delete_my_account_now().
 */
create function public.start_immediate_deletion(target_user_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  deletion_id uuid;
begin
  -- Step 1: a ban has its own deletion, with a copy first (S1-E13-11).
  if (public.active_sanction(target_user_id, 'ban')).id is not null then
    raise exception 'Sign in first.' using errcode = 'insufficient_privilege', hint = 'signed_out';
  end if;
  -- Step 2: a closing account skips the rest of its days. The person asked, so nothing is archived.
  update public.account_deletions
  set is_immediate = true, reason = 'requested',
      delete_after = greatest(now(), account_deletions.requested_at + interval '1 second')
  where account_deletions.user_id = target_user_id and not account_deletions.is_immediate
    and account_deletions.reason in ('requested', 'unused')
    and account_deletions.cancelled_at is null and account_deletions.completed_at is null
  returning account_deletions.id into deletion_id;
  if deletion_id is not null then
    return deletion_id;
  end if;
  -- Step 3: an open account closes first, as with the 14 days, so nobody sees it even when the
  -- deletion has to wait for the night.
  perform public.require_live_profile();
  perform public.hide_closing_account(target_user_id);
  insert into public.account_deletions (user_id, delete_after, reason, is_immediate)
  values (target_user_id, now() + interval '1 second', 'requested', true)
  returning account_deletions.id into deletion_id;
  return deletion_id;
end;
$$;

revoke all on function public.start_immediate_deletion(uuid) from public, anon, authenticated;
comment on function public.start_immediate_deletion(uuid) is 'Internal: marks an account''s deletion as one that starts now, closing an open account first (S1-E13-16).';

revoke all on function public.delete_my_account_now() from public, anon;
grant execute on function public.delete_my_account_now() to authenticated;
comment on function public.delete_my_account_now() is 'Deletes the caller''s account at once, open or closing, with no way back; needs a fresh log-in and the flag delete_now (S1-E13-16).';

/* ---------- 4. Keeping an account, and where it stands ---------- */

/**
 * cancel_account_deletion: "Keep the account" (S1-E13-03). After Delete now there is nothing to keep.
 *
 * Returns: { outcome }: ok, or not_found. Errors: insufficient_privilege when signed out.
 */
create or replace function public.cancel_account_deletion()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  request public.account_deletions;
begin
  if caller_id is null then
    raise exception 'Sign in first.' using errcode = 'insufficient_privilege', hint = 'signed_out';
  end if;
  select * into request from public.account_deletions
  where account_deletions.user_id = caller_id and not account_deletions.is_immediate
    and account_deletions.cancelled_at is null and account_deletions.completed_at is null
  for update;
  if not found then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  perform public.restore_closing_account(request);
  return jsonb_build_object('outcome', 'ok');
end;
$$;

/**
 * my_account_deletion: where the caller's account stands (S1-E13-03).
 *
 * Returns: { state: closing, requested_at, delete_after, reason } or { state: open, deletion_days };
 * both with signed_in_recently and can_delete_now, for the dialog. Errors: signed out.
 */
create or replace function public.my_account_deletion()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  request public.account_deletions;
  choices jsonb;
begin
  if caller_id is null then
    raise exception 'Sign in first.' using errcode = 'insufficient_privilege', hint = 'signed_out';
  end if;
  -- Step 1: what the dialog needs either way: is the log-in fresh, and is Delete now on.
  choices := jsonb_build_object('signed_in_recently', public.account_signed_in_recently(),
    'can_delete_now', public.is_feature_enabled('delete_now'));
  -- Step 2: an open request means the account is closing.
  select * into request from public.account_deletions
  where account_deletions.user_id = caller_id and not account_deletions.is_immediate
    and account_deletions.cancelled_at is null and account_deletions.completed_at is null;
  if found then
    return choices || jsonb_build_object('state', 'closing', 'requested_at', request.requested_at,
      'delete_after', request.delete_after, 'reason', request.reason);
  end if;
  -- Step 3: otherwise the account is open.
  return choices || jsonb_build_object('state', 'open',
    'deletion_days', coalesce((public.setting_value('account_deletion_days'))::integer, 14));
end;
$$;

/**
 * my_account_deletion_effects: what other people lose when the caller's account is deleted.
 *
 * Returns: { classes, spaces, contest_entries }, three counts: the class spaces the caller runs that
 * aren't archived, the other spaces the caller owns, and entries in contests with no results yet.
 * Errors: insufficient_privilege when signed out. The dialog reads it when it opens.
 */
create function public.my_account_deletion_effects()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
begin
  if caller_id is null then
    raise exception 'Sign in first.' using errcode = 'insufficient_privilege', hint = 'signed_out';
  end if;
  return jsonb_build_object(
    'classes', (select count(*) from public.spaces
                where spaces.user_id = caller_id and spaces.kind = 'class'
                  and spaces.deleted_at is null and spaces.archived_at is null),
    'spaces', (select count(*) from public.spaces
               where spaces.user_id = caller_id and spaces.kind <> 'class' and spaces.deleted_at is null),
    'contest_entries', (select count(*) from public.contest_entries
                        join public.contests on contests.id = contest_entries.contest_id
                        where contest_entries.user_id = caller_id and contest_entries.status = 'valid'
                          and contests.results_published_at is null));
end;
$$;

revoke all on function public.my_account_deletion_effects() from public, anon;
grant execute on function public.my_account_deletion_effects() to authenticated;
comment on function public.my_account_deletion_effects() is 'How many classes, spaces and contest entries the caller''s deletion takes from other people (S1-E13-16).';
