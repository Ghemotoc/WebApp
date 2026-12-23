/*
 * S1-E2-31: an email before an account is deleted for a missing age check (Laura, LEGAL, 23 Dec 2026).
 *
 * Why: erase_unchecked_accounts() deletes an account 14 days after we first asked for the age check.
 * Someone who already wrote stories, comments or forum posts (they moved to a country whose law asks
 * for the check, or staff asked for proof of age) lost them without any email.
 *
 * What it does:
 * 1. Two emails, in Romanian or English:
 *    - new_country: within the hour, once a member's country changes to one that asks for the check;
 *    - seven_days_left: 7 days before the last day, to a member with at least one story, comment or post.
 * 2. An account with writing is deleted only once that second email left at least 7 whole days
 *    before (age_check_erasure_due_at()). No email, no deletion: a stopped email job costs nobody
 *    their stories. An email that leaves late names a later last day (Laura and Vera, 23 Dec 2026).
 * 3. Every email names the last day to act (age_check_last_day()), from the same dates the clean-up
 *    uses, so the two can never disagree.
 * 4. Outside the countries whose law asks for the check, the clean-up deletes nothing: Terms section 2
 *    says such an account is closed, not deleted. It stays read-only until staff decide (the first
 *    point of S1-E2-32; Laura, 23 Dec 2026), and nobody there is told that it will be deleted.
 * How it runs: pg_cron, every hour, run_age_check_email_worker() wakes POST /api/age-check-emails
 * through pg_net, with the notification emails' worker key, so nothing new is set up by hand. The
 * worker claims what is due, writes it (email.json "ageCheckEmail", staff can edit it), sends it and
 * marks what left. An email that fails is tried again on the next run.
 * They are account emails, so there is no opt-in and no unsubscribe link (S1-E7-02 criterion 1).
 * Data: four dates on profiles, which only the member can read (policy profiles_select_own). Never logged: addresses or keys
 * (CLAUDE.md rule 12).
 * Test: supabase/tests/database/629-age-check-warning-emails.test.sql.
 */

/* ---------- 1. What was sent ---------- */

alter table public.profiles
  -- When the country last changed, while the email about it still waits; empty once it left.
  add column age_country_email_due_at timestamptz,
  -- The deadline the last "7 days left" email was about. A later deadline gets its own email.
  add column age_warning_sent_for timestamptz,
  -- When that email left. The account stays at least 7 whole days after it.
  add column age_warning_sent_at timestamptz,
  -- When a worker run last took one of the two emails, so a second run doesn't send it too.
  add column age_email_claimed_at timestamptz;

comment on column public.profiles.age_country_email_due_at is
  'When the country changed, while the email about the age check waits (S1-E2-31).';
comment on column public.profiles.age_warning_sent_for is
  'The age_check_deadline() that the "7 days left" email named (S1-E2-31).';
comment on column public.profiles.age_warning_sent_at is
  'When the "7 days left" email left; the account stays at least 7 whole days after it (S1-E2-31).';
comment on column public.profiles.age_email_claimed_at is
  'When the worker last took an age check email for this account (S1-E2-31).';

/**
 * note_age_country_email: notes that a member's country changed, so the worker can write to them.
 *
 * The first country someone picks is part of joining, so only a change counts. Whether the new
 * country asks for the check is decided when the email is due (age_check_email_due()).
 * Called by: the trigger below. Today only staff change a country (write_member_detail()).
 */
create function public.note_age_country_email()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if old.country_code is not null and new.country_code is distinct from old.country_code then
    new.age_country_email_due_at := now();
  end if;
  return new;
end;
$$;
comment on function public.note_age_country_email() is
  'Trigger: notes a changed country, for the email about the age check (S1-E2-31).';
revoke execute on function public.note_age_country_email() from public, anon, authenticated;

create trigger profiles_note_age_country_email
  before update of country_code on public.profiles
  for each row execute function public.note_age_country_email();

/* ---------- 2. The deadline and the last day ---------- */

/**
 * has_own_writing: whether a member has at least one story, comment or forum post that isn't deleted.
 *
 * Input: the member's user ID. Returns: true or false. Raises: nothing.
 * Internal: age_check_erasure_due_at() and age_check_email_due().
 */
create function public.has_own_writing(target_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.stories
                 where stories.user_id = target_user_id and stories.deleted_at is null)
    or exists (select 1 from public.comments
               where comments.user_id = target_user_id and comments.deleted_at is null)
    or exists (select 1 from public.forum_posts
               where forum_posts.user_id = target_user_id and forum_posts.deleted_at is null);
$$;
comment on function public.has_own_writing(uuid) is
  'Internal: whether a member has a story, comment or forum post (S1-E2-31).';
revoke execute on function public.has_own_writing(uuid) from public, anon, authenticated;

/**
 * country_asks_for_age_check: whether the member's country has the age check at all.
 *
 * Input: the member's profile. Returns: true in the age_check_countries (UK, Australia and Brazil),
 * and everywhere while the date-of-birth rules are off, as account_state() has it (DIDIT-1).
 * Raises: nothing. Internal: age_check_deadline() and latest_age_proof().
 */
create function public.country_asks_for_age_check(person public.profiles)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select not public.is_feature_enabled('date_of_birth_rules')
    or coalesce(public.setting_value('age_check_countries'), '[]'::jsonb) ? upper(coalesce(person.country_code, ''));
$$;
comment on function public.country_asks_for_age_check(public.profiles) is
  'Internal: whether the law of the member''s country asks for the age check (S1-E2-31).';
revoke execute on function public.country_asks_for_age_check(public.profiles) from public, anon, authenticated;

/**
 * age_check_deadline: when the 14 days to pass the age check or send proof are over (S1-E2-29).
 *
 * Input: the member's user ID. Returns: the moment, or null when the account stays (proof of age was
 * sent, whatever staff decided; or the country asks for no check, S1-E2-31) or doesn't exist.
 * Raises: nothing.
 * The 14 days start at the latest of: sign-up; the day the member's country was set, because a new
 * country may ask for a check the old one didn't; the day we asked for proof (the manual check
 * opened), or the release of this rule when we asked before it (setting age_proof_asked_from);
 * and the day staff closed a check without proof. A link that waits for a parent or guardian keeps
 * the account until the link runs out, because the email promises that it works until then.
 * Terms section 2 and Privacy notice "How long we keep data".
 * Internal: age_check_erasure_due_at() and the emails below call it.
 */
create or replace function public.age_check_deadline(target_user_id uuid)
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
    and public.country_asks_for_age_check(profiles)
    and not exists (
      select 1 from public.manual_age_checks as checks
      where checks.user_id = profiles.id and checks.proof_sent_at is not null);
$$;

/**
 * age_check_warning_end: the earliest moment an account may be deleted after its warning email.
 *
 * Input: when the email left. Returns: 8 days and 5 hours later, which is 7 whole days in every time
 * zone (age_check_last_day() explains the hours). Raises: nothing.
 * Internal: age_check_erasure_due_at() and age_check_email_claim().
 */
create function public.age_check_warning_end(sent_at timestamptz)
returns timestamptz
language sql
immutable
set search_path = ''
as $$
  select sent_at + interval '8 days 5 hours';
$$;
comment on function public.age_check_warning_end(timestamptz) is
  'Internal: 7 whole days after a warning email, in every time zone (S1-E2-31).';
revoke execute on function public.age_check_warning_end(timestamptz) from public, anon, authenticated;

/**
 * age_check_erasure_due_at: when the clean-up may delete an account without a passed age check.
 *
 * Input: the member's user ID. Returns: age_check_deadline() for someone who wrote nothing. For
 * someone with a story, a comment or a post: that moment or 7 whole days after the warning email,
 * whichever is later, and null while the email about this deadline hasn't left. Raises: nothing.
 * Internal: erase_unchecked_accounts().
 */
create function public.age_check_erasure_due_at(target_user_id uuid)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when not public.has_own_writing(profiles.id) then due.deadline
    when profiles.age_warning_sent_for = due.deadline
      then greatest(due.deadline, public.age_check_warning_end(profiles.age_warning_sent_at))
    end
  from public.profiles
  cross join lateral (select public.age_check_deadline(profiles.id) as deadline) as due
  where profiles.id = target_user_id;
$$;
comment on function public.age_check_erasure_due_at(uuid) is
  'Internal: when an account without a passed age check may be deleted; never without a warning when it holds writing (S1-E2-31).';
revoke execute on function public.age_check_erasure_due_at(uuid) from public, anon, authenticated;

/**
 * age_check_last_day: the last calendar day someone can act, for the email.
 *
 * Input: the moment the account may go. Returns: a date that is over everywhere before the deadline.
 * Why 29 hours: a day ends up to 5 hours later in Brazil's far west than in UTC, and the whole day
 * (24 hours) has to fit before the deadline. So "after 1 January" is true in every country.
 * Internal: age_check_email_due() and age_check_email_claim().
 */
create function public.age_check_last_day(deadline timestamptz)
returns date
language sql
immutable
set search_path = ''
as $$
  select ((deadline at time zone 'UTC') - interval '29 hours')::date;
$$;
comment on function public.age_check_last_day(timestamptz) is
  'Internal: the last whole day before an age check deadline, in every time zone (S1-E2-31).';
revoke execute on function public.age_check_last_day(timestamptz) from public, anon, authenticated;

/**
 * erase_unchecked_accounts: the nightly clean-up of accounts without a passed age check or without a
 * parent's or guardian's yes (S1-E2-08b, S1-E2-03, S1-E2-29). New in S1-E2-31: an account with a story,
 * a comment or a post goes only after its warning email, and only where the law asks for the check.
 *
 * Returns: how many accounts were deleted. Raises: nothing. Called by: pg_cron, every night.
 */
create or replace function public.erase_unchecked_accounts()
returns integer
language plpgsql security definer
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
        -- No passed age check, the time to pass one or send proof is over, and writers were warned.
        (public.age_check_erasure_due_at(profiles.id) <= now()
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

/**
 * latest_age_proof: the proof part of my_age_check() (DIDIT-1b).
 *
 * Input: the member's profile. Returns: a JSON object. New in S1-E2-31: is_deleted_without, true where
 * the account is deleted when no proof arrives in 14 days, so the page says it only there.
 */
create or replace function public.latest_age_proof(person public.profiles)
returns jsonb
language sql stable security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'can_send', public.age_proof_can_send(person),
    'is_deleted_without', public.country_asks_for_age_check(person),
    'route', latest.proof_route,
    'sent_at', latest.proof_sent_at,
    'delete_by', case when latest.proof_sent_at is not null and latest.proof_deleted_at is null
                      then public.age_proof_delete_by(latest.proof_sent_at) end,
    'deleted_at', latest.proof_deleted_at,
    'ticket_id', public.open_age_check_ticket_of(person.id),
    'guardian', (
      select jsonb_build_object('email', links.guardian_email, 'status', links.status,
        'expires_at', links.expires_at, 'sent_at', links.created_at)
      from public.age_proof_guardian_links as links
      where links.user_id = person.id and links.status in ('sent', 'declined')
      order by links.created_at desc
      limit 1))
  from (select 1) as anchor
  left join lateral (
    select * from public.manual_age_checks
    where manual_age_checks.user_id = person.id
    order by manual_age_checks.created_at desc
    limit 1) as latest on true;
$$;

/* ---------- 3. Which email is due ---------- */

/**
 * age_check_email_due: which of the two emails an account should get now.
 *
 * Input: the member's user ID. Returns: 'new_country', 'seven_days_left' or null for none.
 * Raises: nothing. Seed personas never get one.
 * Internal: the claim, the mark and run_age_check_email_worker().
 */
create function public.age_check_email_due(target_user_id uuid)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  person public.profiles;
  state public.account_status;
  deadline timestamptz;
  is_country_new boolean;
begin
  -- Step 1: the quick reasons to stop: no live account, or neither email could apply.
  select * into person from public.profiles
  where profiles.id = target_user_id and profiles.deleted_at is null
    and exists (select 1 from auth.users where users.id = profiles.id and users.email is not null
      and coalesce(users.raw_app_meta_data ->> 'seed_persona', 'false') <> 'true');
  -- An old change isn't news any more: after 2 days only the "7 days left" email is left to send.
  is_country_new := coalesce(person.age_country_email_due_at > now() - interval '2 days', false);
  if person.id is null or not (is_country_new or public.has_own_writing(person.id)) then
    return null;
  end if;
  -- Step 2: only someone the clean-up would delete.
  state := public.account_state(person.id);
  deadline := public.age_check_deadline(person.id);
  if state not in ('age_check_pending', 'age_check_failed') or deadline is null then
    return null;
  end if;
  -- Step 3: the new country first, then the last 7 days, once for each deadline. The warning stays due
  -- after the deadline: the account waits for it.
  if is_country_new and state = 'age_check_pending' and deadline > now() then
    return 'new_country';
  end if;
  if public.has_own_writing(person.id)
     and person.age_warning_sent_for is distinct from deadline
     and public.age_check_last_day(deadline) - (now() at time zone 'UTC')::date <= 7 then
    return 'seven_days_left';
  end if;
  return null;
end;
$$;
comment on function public.age_check_email_due(uuid) is
  'Internal: which email about a missing age check an account should get now (S1-E2-31).';
revoke execute on function public.age_check_email_due(uuid) from public, anon, authenticated;

/* ---------- 4. The worker's functions ---------- */

/**
 * age_check_email_claim: hands the worker the emails due now, skipping any another run took in the
 * last 15 minutes.
 *
 * Inputs: worker_key (the Vault secret email_worker_key); batch_size (1 to 50).
 * Returns: a JSON array of {id, kind, to, language, country_code, last_day, can_send_proof}.
 * can_send_proof says which page opens: the proof of age page, or the age check.
 * Raises: insufficient_privilege for a wrong key.
 * Next: server/age-check-emails.ts sends each one, then age_check_email_mark_sent().
 */
create function public.age_check_email_claim(worker_key text, batch_size integer default 50)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  claimed jsonb := '[]'::jsonb;
  due record;
begin
  -- Step 1: only our worker may ask.
  if not public.email_worker_key_matches(worker_key) then
    raise exception 'Not allowed.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: the accounts with an email due that nobody else is sending.
  for due in
    select profiles.id, users.email, public.age_check_email_due(profiles.id) as kind,
      public.written_language_for(profiles.locale) as language, profiles.country_code,
      public.age_check_deadline(profiles.id) as deadline,
      public.age_proof_can_send(profiles) as can_send_proof
    from public.profiles
    join auth.users on users.id = profiles.id
    where public.age_check_email_due(profiles.id) is not null
      and (profiles.age_email_claimed_at is null
           or profiles.age_email_claimed_at < now() - interval '15 minutes')
    order by public.age_check_deadline(profiles.id)
    limit least(greatest(coalesce(batch_size, 50), 1), 50)
    for update of profiles skip locked
  loop
    -- Step 3: a warning that leaves late moves the last day, so it always names one 7 days away.
    if due.kind = 'seven_days_left' then
      due.deadline := greatest(due.deadline, public.age_check_warning_end(now()));
    end if;
    -- Step 4: claim it, so a second run doesn't send it too.
    update public.profiles set age_email_claimed_at = now() where profiles.id = due.id;
    claimed := claimed || jsonb_build_array(jsonb_build_object('id', due.id, 'kind', due.kind,
      'to', due.email, 'language', due.language, 'country_code', due.country_code,
      'last_day', public.age_check_last_day(due.deadline), 'can_send_proof', due.can_send_proof));
  end loop;
  return claimed;
end;
$$;
comment on function public.age_check_email_claim(text, integer) is
  'The worker claims the emails about a missing age check that are due now (S1-E2-31).';
revoke execute on function public.age_check_email_claim(text, integer) from public;
grant execute on function public.age_check_email_claim(text, integer) to anon, authenticated;

/**
 * age_check_email_mark_sent: marks one email that left, so it never goes twice.
 *
 * Inputs: worker_key; target_user_id and kind, as age_check_email_claim() gave them.
 * Returns: true when it was marked. Raises: insufficient_privilege for a wrong key.
 * The claim ends here too, so the other email can go on the next run when it is due.
 */
create function public.age_check_email_mark_sent(worker_key text, target_user_id uuid, kind text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.email_worker_key_matches(worker_key) then
    raise exception 'Not allowed.' using errcode = 'insufficient_privilege';
  end if;
  update public.profiles set
    age_email_claimed_at = null,
    age_country_email_due_at = case when kind = 'new_country' then null
      else profiles.age_country_email_due_at end,
    age_warning_sent_for = case when kind = 'seven_days_left' then public.age_check_deadline(profiles.id)
      else profiles.age_warning_sent_for end,
    age_warning_sent_at = case when kind = 'seven_days_left' then now()
      else profiles.age_warning_sent_at end
  where profiles.id = target_user_id and profiles.deleted_at is null;
  return found;
end;
$$;
comment on function public.age_check_email_mark_sent(text, uuid, text) is
  'The worker marks an email about a missing age check that left (S1-E2-31).';
revoke execute on function public.age_check_email_mark_sent(text, uuid, text) from public;
grant execute on function public.age_check_email_mark_sent(text, uuid, text) to anon, authenticated;

/**
 * run_age_check_email_worker: wakes /api/age-check-emails through pg_net when an email is due.
 *
 * It uses the notification worker's address (Vault email_worker_url) with the last part of the path
 * changed. Does nothing while the Vault lacks the address or the key.
 * Returns: true when it called the worker. Internal: pg_cron, every hour at :27.
 */
create function public.run_age_check_email_worker()
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  worker_url text;
  worker_key text;
begin
  select decrypted_secret into worker_url from vault.decrypted_secrets where name = 'email_worker_url';
  select decrypted_secret into worker_key from vault.decrypted_secrets where name = 'email_worker_key';
  if coalesce(worker_url, '') = '' or coalesce(worker_key, '') = ''
     or not exists (select 1 from public.profiles
                    where public.age_check_email_due(profiles.id) is not null) then
    return false;
  end if;
  perform net.http_post(
    url := regexp_replace(worker_url, '/api/[^/?]*$', '/api/age-check-emails'),
    headers := jsonb_build_object('Authorization', 'Bearer ' || worker_key, 'Content-Type', 'application/json'),
    body := '{}'::jsonb);
  return true;
end;
$$;
comment on function public.run_age_check_email_worker() is
  'Internal: calls the age check email worker through pg_net when an email is due (S1-E2-31); pg_cron every hour.';
revoke execute on function public.run_age_check_email_worker() from public, anon, authenticated;

select cron.schedule('run-age-check-email-worker', '27 * * * *', 'select public.run_age_check_email_worker()');


/* ---------- 5. The message that asks for proof ---------- */

-- It said "we delete the account" in every country (S1-E2-29). Laura's words, 23 Dec 2026. A sentence
-- that staff already changed isn't found, so it stays as they wrote it.
update public.support_canned_replies set
  body_en = replace(body_en, 'Without proof by then, we delete the account.',
    'Without proof by then, we close the account. In the United Kingdom, Australia and Brazil we delete it.'),
  body_ro = replace(body_ro, 'Fără dovadă până atunci, ștergem contul.',
    'Fără dovadă până atunci, închidem contul. În Regatul Unit, Australia și Brazilia îl ștergem.')
where title = 'Age check: proof of age';
