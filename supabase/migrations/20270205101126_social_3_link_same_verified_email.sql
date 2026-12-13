/*
 * SOCIAL-3: a Google, Apple, Microsoft or Discord log-in joins the account that already has the same
 * email, when the provider has checked that email.
 *
 * Why: Robert, decision card in the website builder thread, 12 Dec 2026 17:56 UTC ("Approve").
 * Live, a member with an email account who pressed "Continue with Google" saw "Something went
 * wrong": guard_identity_link() refused the new identity, because before this a provider joined an
 * existing account only when asked for from Settings (S1-E2-09, criterion 5). Now it also joins on
 * its own when every check below holds; anything else keeps the old rule (log in the usual way and
 * connect it in Settings).
 *
 * The checks, so nobody can take over an account with an email they don't own:
 * 1. Supabase Auth says the provider verified the email: identity_data.email_verified is true.
 *    Supabase Auth fills it from each provider's own signal (Google email_verified, Discord
 *    verified, Apple always verified; internal/api/external.go and the provider files in supabase/auth).
 * 2. Microsoft ("azure") must also send xms_edov (email domain owner verified) as true: without it
 *    Supabase Auth trusts any email Microsoft sends, the "nOAuth" risk with multi-tenant apps. The
 *    claim is optional in Azure: until it is added to the app's token configuration, Microsoft
 *    keeps the old rule.
 * 3. The provider's email is the account's email (case ignored).
 * 4. The account confirmed its email, so a stranger's unconfirmed sign-up with someone else's
 *    address can't collect that person's Google log-in.
 * The member is told and emailed when a way to log in is connected, as before (S1-E2-09,
 * criterion 4), so a join they didn't expect is never silent.
 *
 * Calls: is_social_provider(), account_set_up_before_now(). Called by: the trigger on
 * auth.identities (unchanged).
 */

/**
 * provider_email_verified_for_link: true when a new provider identity carries an email the provider
 * verified, and that email is the confirmed email of the account it joins (checks 1 to 4 above).
 * Inputs: the provider's name, the account the identity joins and the identity's data, as Supabase
 * Auth writes them in auth.identities. Returns: boolean. Internal.
 */
create or replace function public.provider_email_verified_for_link(
  provider_name text, target_user_id uuid, identity_data jsonb
)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  provider_email text := lower(identity_data ->> 'email');
  domain_owner_verified text := lower(identity_data -> 'custom_claims' ->> 'xms_edov');
begin
  -- Check 1: the provider verified the email (Supabase Auth's own normalised flag).
  if coalesce(identity_data ->> 'email_verified', 'false') <> 'true'
     or provider_email is null or provider_email = '' then
    return false;
  end if;
  -- Check 2: Microsoft also needs the domain owner to vouch for the email.
  if provider_name = 'azure' and coalesce(domain_owner_verified, '') not in ('true', '1') then
    return false;
  end if;
  -- Checks 3 and 4: the same email as the account, and the account confirmed it.
  return exists (
    select 1 from auth.users
    where users.id = target_user_id
      and lower(users.email) = provider_email
      and users.email_confirmed_at is not null
  );
end;
$$;
comment on function public.provider_email_verified_for_link(text, uuid, jsonb) is
  'Internal: a provider identity with a verified email equal to the account''s confirmed email (SOCIAL-3; Microsoft also needs xms_edov).';
revoke execute on function public.provider_email_verified_for_link(text, uuid, jsonb) from public, anon, authenticated;

/**
 * guard_identity_link: trigger on auth.identities. A provider joins an account that is already set
 * up when the person asked for it from Settings in the last ten minutes (S1-E2-09), or, since
 * SOCIAL-3, when the provider verified the same email the account confirmed.
 * Returns: the row. Errors: check_violation identity_link_not_requested otherwise.
 */
create or replace function public.guard_identity_link()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  used_request uuid;
begin
  -- Step 1: a brand-new account, or a password or passkey identity: nothing to guard.
  if not public.is_social_provider(new.provider) or not public.account_set_up_before_now(new.user_id) then
    return new;
  end if;
  -- Step 2: a request from Settings is used up when there is one, as before.
  delete from public.identity_link_requests
  where identity_link_requests.user_id = new.user_id
    and identity_link_requests.provider = new.provider
    and identity_link_requests.expires_at > now()
  returning identity_link_requests.id into used_request;
  if used_request is not null then
    return new;
  end if;
  -- Step 3: no request: the same verified email joins on its own (Robert, 12 Dec 2026).
  if public.provider_email_verified_for_link(new.provider, new.user_id, new.identity_data) then
    return new;
  end if;
  raise exception 'identity_link_not_requested: log in the usual way and connect % in Settings.', new.provider
    using errcode = 'check_violation';
end;
$$;
comment on function public.guard_identity_link() is
  'Trigger on auth.identities: a provider joins an existing account when asked for from Settings, or when it verified the same confirmed email (S1-E2-09, SOCIAL-3).';
