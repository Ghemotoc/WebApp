-- invites2_150_and_copy_link: an invite link admits up to 150 people, and staff can copy the link
-- of an active invite again from the list (Robert, 30 Nov 2026: "increase the amount of people that
-- can be added on an invite to 150" and "grab the link from the invites that have already been
-- created").
--
-- Story: S1-E11-17 follow-up (invite links). Replaces the 23 Oct 2026 limits (Q12: 1 to 50 people).
-- What changes:
--   invites.link_code        the code of a platform invite, kept so the list can show its link
--                            again. Before this, only the hash was stored and the code was shown
--                            once, so links made before this migration still can't be shown: their
--                            row has no link_code. Class codes (purpose class_space) stay hash only.
--   admin_create_invite()    admits 1 to 150 (was 50) and keeps the code in link_code.
--   admin_list_invites()     also returns link_code, but only while the link is active: a used-up,
--                            expired or revoked link has nothing worth copying.
-- Who can read link_code: the same people who could already read invites, owner and admin in a
-- staff session (invites_select_admin; architecture 1.8.3). Sign-up still checks the hash
-- (use_platform_invite, check_invite), so nothing about joining changes. The code never goes into
-- the audit log.

/* ---------- The column ---------- */

alter table public.invites add column link_code text;
comment on column public.invites.link_code is
  'The code of a platform invite, so owner and admin can copy its link again; null for class codes and for links made before 30 Nov 2026 (only their hash was kept).';
comment on column public.invites.code_hash is
  'SHA-256 of the normalised code, in hex; sign-up checks this. Platform invites also keep the code in link_code (30 Nov 2026).';
comment on policy invites_select_admin on public.invites is
  'Allows owner and admin, in a staff session, to read invites, including the link code of platform invites (S1-E11-17; 30 Nov 2026).';

/* ---------- Making a link ---------- */

/**
 * admin_create_invite: makes a platform invite link.
 * Inputs: admits (how many people may sign up with it, 1 to 150, default 1; Robert, 30 Nov 2026);
 *   valid_days (1 to 90, default 14); private_note (optional, at most 80 characters, no "@": a
 *   first name or a role, never an email).
 * Returns: the invite's ID, the code and when it expires. The code is also kept in link_code, so
 *   admin_list_invites() can show the link again while it is active.
 * Errors: insufficient_privilege unless the caller may act on invites (owner and admin, in a staff
 *   session); check_violation for a number out of range or a note with an "@" or too long.
 * Where it fits: /staff/users/invites → useInviteLinks → api/inviteLinks.ts → here; the link the
 *   screen shows is <site address from the brand config>/join/<code>, which opens sign-up
 *   (S1-E2-01). Logged as invite.created with the admits, the expiry and the note, never the code.
 */
create or replace function public.admin_create_invite(
  admits integer default 1,
  valid_days integer default 14,
  private_note text default null
)
returns table (invite_id uuid, code text, expires_at timestamptz)
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_code text;
  new_invite public.invites;
  trimmed_note text := nullif(btrim(coalesce(private_note, '')), '');
begin
  -- Step 1: only owner and admin, in a staff session.
  if not public.staff_may('invites', 'act') then
    raise exception 'Only an owner or admin can make invite links.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: the limits (1 to 150 people, Robert 30 Nov 2026; 1 to 90 days, Q12).
  if admits is null or admits not between 1 and 150 then
    raise exception 'A link admits between 1 and 150 people.' using errcode = 'check_violation';
  end if;
  if valid_days is null or valid_days not between 1 and 90 then
    raise exception 'A link lasts between 1 and 90 days.' using errcode = 'check_violation';
  end if;
  if trimmed_note is not null and (char_length(trimmed_note) > 80 or trimmed_note like '%@%') then
    raise exception 'The note is at most 80 characters and never an email address.'
      using errcode = 'check_violation';
  end if;
  -- Step 3: a fresh code: its hash for sign-up, the code itself so the list can show the link.
  new_code := public.generate_invite_code();
  insert into public.invites (user_id, purpose, code_hash, link_code, max_uses, expires_at, note)
  values (
    (select auth.uid()), 'platform', public.invite_code_hash(new_code), new_code, admits,
    now() + make_interval(days => valid_days), trimmed_note
  )
  returning * into new_invite;
  -- Step 4: the audit row, in the same transaction (without the code).
  perform public.log_staff_action(
    'invite.created', 'invites', new_invite.id::text, null, null, null,
    jsonb_build_object('admits', admits, 'expires_at', new_invite.expires_at, 'note', trimmed_note)
  );
  return query select new_invite.id, new_code, new_invite.expires_at;
end;
$$;

comment on function public.admin_create_invite(integer, integer, text) is
  'Makes a platform invite link for 1 to 150 people (owner and admin); logged as invite.created (S1-E11-17; 30 Nov 2026).';

/* ---------- The list ---------- */

-- The return type gains a column, so the function is dropped and made again.
drop function public.admin_list_invites();

/**
 * admin_list_invites: every platform invite link, newest first.
 * Returns: one row per invite: ID, note, how many it admits, how many used it, when it expires,
 *   when it was revoked, its status (active, used_up, expired, revoked), the username of the
 *   staff member who made it, when it was made and its link code. The code comes back only while
 *   the link is active and was made from 30 Nov 2026 on (older links kept only a hash). Never who
 *   used it: an invite doesn't record that.
 * Errors: insufficient_privilege unless the caller may view invites (owner and admin).
 * Where it fits: the Invites list (InviteList → InviteRow, whose Copy link button uses the code).
 */
create function public.admin_list_invites()
returns table (
  id uuid,
  note text,
  max_uses integer,
  use_count integer,
  expires_at timestamptz,
  revoked_at timestamptz,
  status text,
  made_by_handle text,
  created_at timestamptz,
  link_code text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Step 1: only owner and admin, in a staff session.
  if not public.staff_may('invites', 'view') then
    raise exception 'Only an owner or admin can see invite links.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: each link with its status worked out; the code only while the link still works.
  return query
    with listed as (
      select
        invites.*,
        case
          when invites.revoked_at is not null then 'revoked'
          when invites.use_count >= invites.max_uses then 'used_up'
          when invites.expires_at <= now() then 'expired'
          else 'active'
        end as link_status
      from public.invites
      where invites.purpose = 'platform'
    )
    select
      listed.id,
      listed.note,
      listed.max_uses,
      listed.use_count,
      listed.expires_at,
      listed.revoked_at,
      listed.link_status,
      maker.handle,
      listed.created_at,
      case when listed.link_status = 'active' then listed.link_code end
    from listed
    join public.profiles as maker on maker.id = listed.user_id
    order by listed.created_at desc;
end;
$$;

comment on function public.admin_list_invites() is
  'Every platform invite link with its status, maker and, while active, its code; never who used it (owner and admin; S1-E11-17).';
revoke execute on function public.admin_list_invites() from public, anon;
grant execute on function public.admin_list_invites() to authenticated;
