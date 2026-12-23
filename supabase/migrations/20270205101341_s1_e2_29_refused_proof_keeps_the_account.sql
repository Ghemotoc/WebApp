/**
 * S1-E2-29: a refused proof of age never deletes the account, and the 14 days count from the day we
 * asked for proof (Mia, MEMBER CARE, night check of 23 Dec 2026; Laura, LEGAL, agreed).
 *
 * Why: the nightly erase_unchecked_accounts() skipped every account with an open manual age check and
 * counted 14 days from sign-up for the rest. So an account older than 14 days was deleted the night
 * after staff refused its proof, although the site says that the account never closes for this. And
 * an account that was asked for proof and never sent any was never deleted, although the Terms
 * (section 2) say 14 days. Someone who moved to a country that asks for the age check was deleted the
 * next night too, before they could do the check.
 *
 * What it does:
 * 1. The setting age_proof_asked_from: until this release the page told members that the account
 *    never closes for this, so for them the 14 days start today and nobody is deleted tonight.
 * 2. age_check_deadline(): the moment an account without a passed age check may be deleted, or null
 *    when it may not, because proof was sent.
 * 3. erase_unchecked_accounts() uses it. The rule about a parent's or guardian's yes doesn't change.
 * 4. The support message that asks for proof names the 14 days (staff may have edited it, so only the
 *    sentence we know is changed).
 * No new data is collected and no table changes.
 * Who calls it: the pg_cron job erase-unchecked-accounts, every night.
 * Test: supabase/tests/database/610-refused-proof-keeps-the-account.test.sql.
 */

/* ---------- 1. Members we asked before this release ---------- */

insert into public.settings (key, value, is_public, description) values
  ('age_proof_asked_from', to_jsonb(now()), false,
   'The 14 days to send proof of age start no earlier than this moment, the release of the rule (S1-E2-29).');

/* ---------- 2. The deadline ---------- */

/**
 * age_check_deadline: when an account that hasn't passed the age check may be deleted.
 *
 * Input: the member's user ID. Returns: the moment, or null when the account stays (proof of age was
 * sent, whatever staff decided) or doesn't exist. Raises: nothing.
 * The 14 days start at the latest of: sign-up; the day the member's country was set, because a new
 * country may ask for a check the old one didn't; the day we asked for proof (the manual check
 * opened), or the release of this rule when we asked before it (setting age_proof_asked_from);
 * and the day staff closed a check without proof. A link that waits for a parent or guardian keeps
 * the account until the link runs out, because the email promises that it works until then.
 * Terms section 2 and Privacy notice "How long we keep data".
 * Internal: only the clean-up below calls it.
 */
create function public.age_check_deadline(target_user_id uuid)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(
    greatest(
      users.created_at,
      profiles.country_chosen_at,
      (select max(greatest(checks.created_at, checks.decided_at,
         (public.setting_value('age_proof_asked_from') #>> '{}')::timestamptz))
       from public.manual_age_checks as checks where checks.user_id = profiles.id)
    ) + interval '14 days',
    (select max(links.expires_at) from public.age_proof_guardian_links as links
     where links.user_id = profiles.id and links.status = 'sent'))
  from public.profiles
  join auth.users on users.id = profiles.id
  where profiles.id = target_user_id
    and not exists (
      select 1 from public.manual_age_checks as checks
      where checks.user_id = profiles.id and checks.proof_sent_at is not null);
$$;
comment on function public.age_check_deadline(uuid) is
  'Internal: when an account without a passed age check may be deleted; null once proof was sent (S1-E2-29).';
revoke execute on function public.age_check_deadline(uuid) from public, anon, authenticated;

/* ---------- 3. The nightly clean-up ---------- */

/**
 * erase_unchecked_accounts: deletes the accounts whose 14 days are over (S1-E2-08b, S1-E2-03).
 *
 * Inputs: none. Returns: how many it deleted. Raises: nothing.
 * Two reasons: no passed age check by age_check_deadline() (S1-E2-29), or no answer from a parent or
 * guardian by parental_consent_deadline(). Seed personas are left alone.
 * Internal: the pg_cron job erase-unchecked-accounts. Next: erase_unchecked_account() for each.
 */
create or replace function public.erase_unchecked_accounts()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  person record;
  erased integer := 0;
begin
  for person in
    select profiles.id from public.profiles
    join auth.users on users.id = profiles.id
    where profiles.deleted_at is null
      and coalesce(users.raw_app_meta_data ->> 'seed_persona', 'false') <> 'true'
      and (
        -- No passed age check, and the time to pass one or send proof is over.
        (public.age_check_deadline(profiles.id) <= now()
          and public.account_state(profiles.id) in ('age_check_pending', 'age_check_failed'))
        -- No answer from a parent or guardian; a withdrawn yes only makes the account read-only.
        or (public.parental_consent_deadline(profiles.id) <= now()
          and public.account_state(profiles.id) = 'awaiting_parental_consent'
          and not exists (
            select 1 from public.parental_consents
            where parental_consents.user_id = profiles.id and parental_consents.status = 'withdrawn')))
  loop
    perform public.erase_unchecked_account(person.id);
    erased := erased + 1;
  end loop;
  return erased;
end;
$$;
comment on function public.erase_unchecked_accounts() is
  'Daily: erases accounts with no passed age check 14 days after sign-up or after we asked for proof, never once proof was sent (S1-E2-08b, S1-E2-29).';

/* ---------- 4. The message that asks for proof ---------- */

update public.support_canned_replies set
  body_en = replace(body_en, 'Send it from the Age check page.',
    'Send it from the Age check page within 14 days. Without proof by then, we delete the account.'),
  body_ro = replace(body_ro, 'O poți trimite din pagina Verificarea vârstei.',
    'Trimite-o din pagina Verificarea vârstei în 14 zile. Fără dovadă până atunci, ștergem contul.')
where title = 'Age check: proof of age';
