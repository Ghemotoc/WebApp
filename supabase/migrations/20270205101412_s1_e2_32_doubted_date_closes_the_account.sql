/*
 * S1-E2-32: outside the countries whose law asks for the age check, a doubted date of birth closes the
 * account and never deletes it (Laura, LEGAL, and Vera, PRIVACY, 23 Dec 2026; Terms 1.1, sections 2 and
 * 15; Privacy notice 1.4, section 5).
 *
 * Why: the Terms say "we close the account", and until S1-E2-31 the code deleted it. S1-E2-31 stopped
 * the deletion. This migration gives such an account an end that a person decides.
 *
 * What it does:
 * 1. The 14 days for the proof, counted for these countries too (age_proof_closing_at()). A document that
 *    staff asked for to correct a date (S1-E2-28) never starts them.
 * 2. The email 7 days before says "we close the account" there. An account that waits for a parent or
 *    guardian and already holds writing gets an email too, and isn't deleted before it left 7 days ago.
 * 3. admin_age_decisions_waiting(): the staff list of the accounts whose 14 days are over, or whose check
 *    failed without an open request, each with the day by which staff decide, 14 days later.
 * 4. admin_close_account_for_age(): staff close the account for one of four reasons. It is a ban like any
 *    other (S1-E13-10 to 12), with its own time limits:
 *    - date_false: content 12 months, the ban 3 years, as for every ban;
 *    - proof_missing: content, ban and scrambled email address go together after 12 months;
 *    - below_joining_age and parent_missing: content and profile go after 30 days, the copy first.
 *    An open appeal stops the deletion until it is decided.
 * 5. Lifting such a ban (admin_lift_sanction()) opens the account again. Without a passed check it is
 *    read-only, so the member can send the proof, and 14 new days start.
 * In the UK, Australia and Brazil the clean-up works as before. Closing works only while the switch
 * `banned_account_rights` is on, because the copy and the time limits hang on it.
 * No limit here is set by a law; Vera proposed them and Laura decided.
 * Test: supabase/tests/database/637-doubted-date-closes-the-account.test.sql.
 */

/* ---------- 1. Why an account was closed, and the settings ---------- */

alter table public.sanctions
  add column age_reason text,
  add constraint sanctions_age_reason_is_known check (
    age_reason is null or (kind = 'ban'
      and age_reason in ('date_false', 'proof_missing', 'below_joining_age', 'parent_missing')));
comment on column public.sanctions.age_reason is
  'For a ban about age, why the account closed; it decides how long things are kept (S1-E2-32).';

insert into public.settings (key, value, is_public, description) values
  ('age_decision_days', '14', false,
   'How many days staff have to decide about an account after the days for its proof of age are over, outside the countries whose law asks for the check (S1-E2-32).'),
  ('banned_young_content_keep_days', '30', false,
   'How many days the content of an account is kept when staff closed it because the person is below the joining age or a parent or guardian hasn''t agreed (Privacy notice 1.4; S1-E2-32).'),
  -- The words the member reads, filled in for staff, who may change them before they close the account.
  ('age_closing_messages', jsonb_build_object(
    'date_false', jsonb_build_object(
      'en', 'The proof of age shows another date of birth than the one on this account. The Terms ask for the true date of birth (section 2), so we closed the account.',
      'ro', 'Dovada vârstei arată altă dată de naștere decât cea din cont. Termenii cer data de naștere adevărată (secțiunea 2), așa că am închis contul.'),
    'proof_missing', jsonb_build_object(
      'en', 'We had reason to think that the date of birth on this account isn’t true, so we asked for proof of age. No proof arrived within 14 days, so we closed the account (Terms, section 2). If the date is true, reply to this email. We then open the account for reading, and the proof can be sent from it.',
      'ro', 'Am avut motive să credem că data de naștere din cont nu e adevărată, așa că am cerut o dovadă a vârstei. Dovada nu a ajuns în 14 zile, așa că am închis contul (Termeni, secțiunea 2). Dacă data e adevărată, răspunde la acest email. Deschidem apoi contul pentru citit, iar dovada poate fi trimisă din el.'),
    'below_joining_age', jsonb_build_object(
      'en', 'We have good reason to think that this account belongs to someone below the age to join in the country of the account. The Terms list the ages under “Ages by country”. That is why we closed the account. We delete its content and profile after 30 days, and send a copy of the data first.',
      'ro', 'Avem motive întemeiate să credem că acest cont e al cuiva sub vârsta la care te poți înscrie în țara contului. Termenii dau vârstele la „Vârste pe țări”. De aceea am închis contul. Ștergem conținutul și profilul după 30 de zile și trimitem mai întâi o copie a datelor.'),
    'parent_missing', jsonb_build_object(
      'en', 'In the country of this account, a parent or guardian must agree before someone of this age can use it. We don’t have that agreement, so we closed the account. We delete its content and profile after 30 days, and send a copy of the data first. A parent or guardian who agrees can reply to this email before then.',
      'ro', 'În țara acestui cont, un părinte sau un tutore trebuie să fie de acord înainte ca cineva de această vârstă să îl folosească. Nu avem acest acord, așa că am închis contul. Ștergem conținutul și profilul după 30 de zile și trimitem mai întâi o copie a datelor. Un părinte sau un tutore care e de acord poate răspunde la acest email până atunci.')),
   false,
   'What the member reads when staff close an account because of age, one text per reason and language. Staff can change the words each time (S1-E2-32; DSA art. 17).')
on conflict (key) do nothing;


/* ---------- 2. The 14 days outside the countries that ask for the check ---------- */

/**
 * latest_age_proof_request: the last time the member was asked for proof because the age was in doubt.
 *
 * Input: the member's user ID. Returns: the request, or a row of nulls. A document that staff asked for
 * to correct a date of birth (is_for_birth_date, S1-E2-28) doesn't count: that account waits for nothing
 * (Laura and Vera, 23 Dec 2026). Internal: the functions below.
 */
create function public.latest_age_proof_request(target_user_id uuid)
returns public.manual_age_checks
language sql
stable
security definer
set search_path = ''
as $$
  select checks.* from public.manual_age_checks as checks
  where checks.user_id = target_user_id and not checks.is_for_birth_date
  order by checks.created_at desc
  limit 1;
$$;
comment on function public.latest_age_proof_request(uuid) is
  'Internal: the last request for proof of a doubted age, never one to correct a date (S1-E2-32).';

/**
 * age_proof_closing_at: when the 14 days for the proof are over, in a country without the age check.
 *
 * Input: the member's user ID. Returns: the moment, or null: in a country that asks for the check
 * (age_check_deadline() counts there), for anyone whose check didn't fail, when nobody asked for proof,
 * and when proof was sent. The days start again when staff open a closed account, and a link that waits
 * for a parent or guardian keeps the account open until it runs out. Internal: the emails, the staff
 * list and the closing.
 */
create function public.age_proof_closing_at(target_user_id uuid)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(
    greatest(
      request.created_at,
      (public.setting_value('age_proof_asked_from') #>> '{}')::timestamptz,
      (select max(bans.lifted_at) from public.sanctions as bans
       where bans.user_id = profiles.id and bans.age_reason is not null)
    ) + interval '14 days',
    (select max(links.expires_at) from public.age_proof_guardian_links as links
     where links.user_id = profiles.id and links.status = 'sent'))
  from public.profiles
  cross join lateral public.latest_age_proof_request(profiles.id) as request
  where profiles.id = target_user_id
    and request.id is not null and request.proof_sent_at is null
    and not public.country_asks_for_age_check(profiles)
    and public.account_state(profiles.id) = 'age_check_failed';
$$;
comment on function public.age_proof_closing_at(uuid) is
  'Internal: when the 14 days for proof of age are over where the law asks for no check (S1-E2-32).';

-- The two other deadlines about age, as S1-E2-31 and S1-E2-03 built them. New: 14 new days once staff open
-- a closed account again, so the nightly clean-up can't delete it the same night.
create or replace function public.age_check_deadline(target_user_id uuid) returns timestamp with time zone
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
       from public.manual_age_checks as checks where checks.user_id = profiles.id),
      (select max(bans.lifted_at) from public.sanctions as bans
       where bans.user_id = profiles.id and bans.age_reason is not null)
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


create or replace function public.parental_consent_deadline(target_user_id uuid) returns timestamp with time zone
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(
    greatest(users.created_at, coalesce(profiles.age_checked_at, users.created_at),
      (select max(bans.lifted_at) from public.sanctions as bans
       where bans.user_id = profiles.id and bans.age_reason is not null)) + interval '14 days',
    coalesce(profiles.consent_grace_until + interval '14 days', '-infinity'))
  from public.profiles join auth.users on users.id = profiles.id
  where profiles.id = target_user_id;
$$;



/* ---------- 3. The email 7 days before ---------- */

-- Which email an account gets before its last day, and what that day hangs on.
create type public.age_warning as (kind text, deadline timestamptz);

/**
 * age_warning_of: which "7 days left" email belongs to an account, and the deadline it names.
 *
 * Input: the member's user ID. Returns: seven_days_left (the account is deleted: the law asks for the
 * check), closing_seven_days_left (it is closed: everywhere else, only while closing is switched on),
 * parent_seven_days_left (it is deleted: no yes from a parent or guardian), or a row of nulls.
 * An account whose parent withdrew the yes only becomes read-only, so it gets none.
 * Internal: age_check_email_due(), the claim and the mark.
 */
create function public.age_warning_of(target_user_id uuid)
returns public.age_warning
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  state public.account_status := public.account_state(target_user_id);
  warning public.age_warning;
begin
  if state = 'awaiting_parental_consent' then
    if not exists (select 1 from public.parental_consents
                   where parental_consents.user_id = target_user_id and parental_consents.status = 'withdrawn') then
      warning := row('parent_seven_days_left', public.parental_consent_deadline(target_user_id));
    end if;
  elsif state in ('age_check_pending', 'age_check_failed') then
    warning := row('seven_days_left', public.age_check_deadline(target_user_id));
    if warning.deadline is null and public.is_feature_enabled('banned_account_rights') then
      warning := row('closing_seven_days_left', public.age_proof_closing_at(target_user_id));
    end if;
  end if;
  if warning.deadline is null then
    return null;
  end if;
  return warning;
end;
$$;
comment on function public.age_warning_of(uuid) is
  'Internal: which email an account gets 7 days before it is deleted or closed about age (S1-E2-32).';

/**
 * age_check_email_due: which of the emails about age an account should get now.
 *
 * Input: the member's user ID. Returns: 'new_country', one of age_warning_of()'s kinds, or null for none.
 * Raises: nothing. Seed personas never get one. New in S1-E2-32: the two kinds for a closing and for a
 * parent who doesn't answer.
 * Internal: the claim, the mark and run_age_check_email_worker().
 */
create or replace function public.age_check_email_due(target_user_id uuid)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  person public.profiles;
  warning public.age_warning;
  is_country_new boolean;
  is_writer boolean;
begin
  -- Step 1: the quick reasons to stop: no live account, or no email could apply.
  select * into person from public.profiles
  where profiles.id = target_user_id and profiles.deleted_at is null
    and exists (select 1 from auth.users where users.id = profiles.id and users.email is not null
      and coalesce(users.raw_app_meta_data ->> 'seed_persona', 'false') <> 'true');
  -- An old change isn't news any more: after 2 days only the "7 days left" email is left to send.
  is_country_new := coalesce(person.age_country_email_due_at > now() - interval '2 days', false);
  is_writer := public.has_own_writing(person.id);
  if person.id is null or not (is_country_new or is_writer) then
    return null;
  end if;
  -- Step 2: only an account that has a last day.
  warning := public.age_warning_of(person.id);
  if warning.deadline is null then
    return null;
  end if;
  -- Step 3: the new country first, only where the law asks for the check.
  if is_country_new and warning.kind = 'seven_days_left' and warning.deadline > now()
     and public.account_state(person.id) = 'age_check_pending' then
    return 'new_country';
  end if;
  -- Step 4: then the last 7 days, once for each deadline. The warning stays due after the deadline: the
  -- account waits for it.
  if is_writer and person.age_warning_sent_for is distinct from warning.deadline
     and public.age_check_last_day(warning.deadline) - (now() at time zone 'UTC')::date <= 7 then
    return warning.kind;
  end if;
  return null;
end;
$$;

-- The claim, as S1-E2-31 built it. New: the last day of every kind of warning.
create or replace function public.age_check_email_claim(worker_key text, batch_size integer default 50) returns jsonb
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
      (public.age_warning_of(profiles.id)).deadline as deadline,
      public.age_proof_can_send(profiles) as can_send_proof
    from public.profiles
    join auth.users on users.id = profiles.id
    where public.age_check_email_due(profiles.id) is not null
      and (profiles.age_email_claimed_at is null
           or profiles.age_email_claimed_at < now() - interval '15 minutes')
    order by (public.age_warning_of(profiles.id)).deadline
    limit least(greatest(coalesce(batch_size, 50), 1), 50)
    for update of profiles skip locked
  loop
    -- Step 3: a warning that leaves late moves the last day, so it always names one 7 days away.
    if due.kind <> 'new_country' then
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

-- The mark, as S1-E2-31 built it. New: every kind of warning.
create or replace function public.age_check_email_mark_sent(worker_key text, target_user_id uuid, kind text) returns boolean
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
    age_warning_sent_for = case when kind <> 'new_country' then (public.age_warning_of(profiles.id)).deadline
      else profiles.age_warning_sent_for end,
    age_warning_sent_at = case when kind <> 'new_country' then now()
      else profiles.age_warning_sent_at end
  where profiles.id = target_user_id and profiles.deleted_at is null;
  return found;
end;
$$;

/**
 * age_warning_over_at: a deadline, or 7 whole days after the warning email when that is later.
 *
 * Inputs: the member's user ID; the deadline the email named. Returns: the deadline itself for someone
 * who wrote nothing, and null while the email to a writer hasn't left. Raises: nothing.
 * Internal: parental_consent_erasure_due_at() and age_proof_closing_due_at().
 */
create function public.age_warning_over_at(target_user_id uuid, deadline timestamptz)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when not public.has_own_writing(profiles.id) then age_warning_over_at.deadline
    when profiles.age_warning_sent_for = age_warning_over_at.deadline
      then greatest(age_warning_over_at.deadline, public.age_check_warning_end(profiles.age_warning_sent_at))
    end
  from public.profiles where profiles.id = target_user_id;
$$;
comment on function public.age_warning_over_at(uuid, timestamptz) is
  'Internal: a deadline about age, never sooner than 7 whole days after the warning email (S1-E2-32).';

/**
 * parental_consent_erasure_due_at: when the clean-up may delete an account without a parent's yes.
 *
 * Input: the member's user ID. Returns: the moment; null while a writer wasn't warned.
 * Internal: erase_unchecked_accounts().
 */
create function public.parental_consent_erasure_due_at(target_user_id uuid)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select public.age_warning_over_at(target_user_id, public.parental_consent_deadline(target_user_id));
$$;
comment on function public.parental_consent_erasure_due_at(uuid) is
  'Internal: when an account without a parent''s yes may be deleted, never without a warning when it holds writing (S1-E2-32).';

/**
 * age_proof_closing_due_at: from when staff may close an account because no proof came.
 *
 * Input: the member's user ID. Returns: the moment; null when the days don't run or a writer wasn't
 * warned. Internal: the staff list and the closing.
 */
create function public.age_proof_closing_due_at(target_user_id uuid)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select public.age_warning_over_at(target_user_id, public.age_proof_closing_at(target_user_id));
$$;
comment on function public.age_proof_closing_due_at(uuid) is
  'Internal: from when staff may close an account whose proof of age never came (S1-E2-32).';

-- The nightly clean-up, as S1-E2-31 built it. New: a writer who waits for a parent is warned first.
create or replace function public.erase_unchecked_accounts() returns integer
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
        -- No passed age check, the time to pass one or send proof is over, and writers were warned.
        (public.age_check_erasure_due_at(profiles.id) <= now()
          and public.account_state(profiles.id) in ('age_check_pending', 'age_check_failed'))
        -- No answer from a parent or guardian, and writers were warned; a withdrawn yes only makes the account read-only.
        or (public.parental_consent_erasure_due_at(profiles.id) <= now()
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



/* ---------- 4. The staff list ---------- */

/**
 * admin_age_decisions_waiting: the accounts where staff decide about a doubted date of birth.
 *
 * Only outside the countries whose law asks for the check. An account is in it when its check failed and
 * either the 14 days for the proof are over, or it has no open request. Proof that was sent shows with
 * the other manual checks instead (admin_manual_age_checks()).
 * Input: none. Returns: a JSON array, the earliest day first, of { user_id, handle, country_code,
 * asked_at, decide_by (yyyy-mm-dd, 14 days after the proof was due, after staff last decided, or after
 * the member's 7 days of warning), is_proof_missing (true when staff may close it for that) }.
 * Raises: insufficient_privilege for anyone but owner, admin and moderator.
 * Called by: src/features/staff/api/ageDecisions.ts.
 */
create function public.admin_age_decisions_waiting()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  days_to_decide interval := make_interval(days => public.keep_setting('age_decision_days', 14));
begin
  if not public.staff_may('users', 'act') then
    raise exception 'Only staff who handle accounts may see manual age checks.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  return (
    select coalesce(jsonb_agg(jsonb_build_object(
        'user_id', waiting.id, 'handle', waiting.handle, 'country_code', waiting.country_code,
        'asked_at', waiting.asked_at, 'is_proof_missing', coalesce(waiting.closing_due_at <= now(), false),
        'decide_by', ((waiting.counts_from + days_to_decide) at time zone 'Europe/Bucharest')::date)
      order by waiting.counts_from), '[]'::jsonb)
    from (
      select profiles.id, profiles.handle, profiles.country_code, request.created_at as asked_at,
        days.closing_at, days.closing_due_at, request.status as request_status,
        -- greatest() skips what is empty, so an account that was never asked counts from its check.
        greatest(days.closing_at, days.closing_due_at, request.decided_at, profiles.age_checked_at) as counts_from
      from public.profiles
      cross join lateral public.latest_age_proof_request(profiles.id) as request
      cross join lateral (select public.age_proof_closing_at(profiles.id) as closing_at,
                                 public.age_proof_closing_due_at(profiles.id) as closing_due_at) as days
      where profiles.age_check_result = 'failed' and profiles.deleted_at is null
        and not public.country_asks_for_age_check(profiles)
        and public.account_state(profiles.id) = 'age_check_failed') as waiting
    where waiting.closing_at <= now() or waiting.request_status is distinct from 'open');
end;
$$;
comment on function public.admin_age_decisions_waiting() is
  'Staff: the accounts with a doubted date of birth that wait for a decision, with its day (S1-E2-32).';


/* ---------- 5. Closing the account ---------- */

/**
 * age_closing_problem: why an account can't be closed for one of the reasons about age, if it can't.
 *
 * Inputs: the member's user ID; the reason. Returns: a hint, or null when it can be closed:
 * unknown_reason; not_yet (the switch banned_account_rights is off); proof_waiting (a document waits to be
 * read, so staff decide on it first); proof_not_due (no proof is missing, or its days aren't over).
 * Internal: admin_age_closing() and admin_close_account_for_age().
 */
create function public.age_closing_problem(target_user_id uuid, chosen_reason text)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when chosen_reason is null
      or chosen_reason not in ('date_false', 'proof_missing', 'below_joining_age', 'parent_missing') then 'unknown_reason'
    when not public.is_feature_enabled('banned_account_rights') then 'not_yet'
    when exists (select 1 from public.manual_age_checks as checks
                 join public.age_proof_files as files on files.manual_age_check_id = checks.id
                 where checks.user_id = target_user_id and checks.status = 'open') then 'proof_waiting'
    when chosen_reason = 'proof_missing'
      and coalesce(public.age_proof_closing_due_at(target_user_id) > now(), true) then 'proof_not_due'
  end;
$$;
comment on function public.age_closing_problem(uuid, text) is
  'Internal: why an account can''t be closed for a reason about age, or null (S1-E2-32).';

/**
 * admin_age_closing: what the form "Close because of age" needs.
 *
 * Input: the member's user ID. Returns: null while the switch banned_account_rights is off, or
 * { language, reasons: [{ reason, message (the setting age_closing_messages, in the language the member
 * reads), problem (age_closing_problem()) }] }.
 * Raises: insufficient_privilege for anyone who may not sanction accounts.
 * Called by: src/features/staff/api/ageDecisions.ts.
 */
create function public.admin_age_closing(target_user_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  member_language text;
begin
  if not public.staff_may('user_sanctions', 'act') then
    raise exception 'Only moderation staff can close an account.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  if not public.is_feature_enabled('banned_account_rights') then
    return null;
  end if;
  select public.written_language_for(profiles.locale) into member_language
  from public.profiles where profiles.id = target_user_id;
  return jsonb_build_object('language', member_language, 'reasons', (
    select jsonb_agg(jsonb_build_object('reason', reasons.reason,
        'message', public.setting_value('age_closing_messages') -> reasons.reason ->> member_language,
        'problem', public.age_closing_problem(target_user_id, reasons.reason)) order by reasons.position)
    from unnest(array['proof_missing', 'date_false', 'below_joining_age', 'parent_missing'])
      with ordinality as reasons(reason, position)));
end;
$$;
comment on function public.admin_age_closing(uuid) is
  'Staff: the reasons to close an account because of age, with the words for the member (S1-E2-32).';

/**
 * admin_close_account_for_age: closes an account because of age. It is a ban, with a reason about age.
 *
 * Inputs: the member's user ID; the reason (see the top of this file); note_text for the staff log;
 * message_to_person, the words the member reads in the email and the statement of reasons (DSA art. 17).
 * Returns: the ban's ID. An open request for proof ends with it, and so does its support ticket.
 * Raises: what admin_apply_sanction() raises, which checks the role, the note and the message; and
 * check_violation with age_closing_problem()'s hint.
 * Called by: src/features/staff/api/userManagement.ts.
 */
create function public.admin_close_account_for_age(
  target_user_id uuid, chosen_reason text, note_text text, message_to_person text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  problem text;
  ban_id uuid;
begin
  -- Step 1: the role first, so nobody else learns anything about the account.
  if not public.staff_may('user_sanctions', 'act') then
    raise exception 'Only moderation staff can close an account.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  problem := public.age_closing_problem(target_user_id, chosen_reason);
  if problem is not null then
    raise exception 'This account can''t be closed for this reason now.'
      using errcode = 'check_violation', hint = problem;
  end if;
  -- Step 2: the ban, with its email, its statement and its audit row, like every other ban.
  ban_id := public.admin_apply_sanction(target_user_id, 'ban', null, null, note_text, message_to_person);
  update public.sanctions set age_reason = chosen_reason where sanctions.id = ban_id;
  update public.statements_of_reasons set ground_key = 'age_rules'
  where statements_of_reasons.sanction_id = ban_id;
  -- Step 3: the request for proof is answered by this decision.
  update public.manual_age_checks
  set status = 'refused', decision_reason = left(btrim(note_text), 1000), decided_at = now()
  where manual_age_checks.user_id = target_user_id and manual_age_checks.status = 'open';
  update public.age_proof_guardian_links set status = 'replaced'
  where age_proof_guardian_links.user_id = target_user_id and age_proof_guardian_links.status = 'sent';
  update public.support_tickets set status = 'solved', solved_at = now()
  where support_tickets.id = public.open_age_check_ticket_of(target_user_id);
  perform public.log_staff_action('account.closed_for_age', 'sanctions', ban_id::text, target_user_id,
    btrim(note_text), null, jsonb_build_object('age_reason', chosen_reason));
  return ban_id;
end;
$$;
comment on function public.admin_close_account_for_age(uuid, text, text, text) is
  'Staff: closes an account because of age, as a ban with its own time limits (S1-E2-32).';


/* ---------- 6. How long things are kept ---------- */

/**
 * ban_content_ends_at: when the content of a closed account goes.
 *
 * Input: the ban. Returns: 30 days after it when the person is below the joining age or a parent hasn't
 * agreed, or else 12 months; never counted from before the switch banned_account_rights went on.
 * Internal: banned_content_terms() and ban_record_ends_at().
 */
create function public.ban_content_ends_at(ban public.sanctions)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(ban.starts_at, (public.setting_value('banned_account_rights_since') #>> '{}')::timestamptz)
    + case when ban.age_reason in ('below_joining_age', 'parent_missing')
        then make_interval(days => public.keep_setting('banned_young_content_keep_days', 30))
        else make_interval(months => public.keep_setting('banned_content_keep_months', 12)) end;
$$;
comment on function public.ban_content_ends_at(public.sanctions) is
  'Internal: when the content of a closed account goes, by the reason it closed (S1-E2-32).';

/**
 * is_short_age_closing: whether an account's live ban keeps its content for 30 days only.
 *
 * Input: the member's user ID. Returns: true or false. Internal: the letter and its plan.
 */
create function public.is_short_age_closing(target_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((public.active_sanction(target_user_id, 'ban')).age_reason
    in ('below_joining_age', 'parent_missing'), false);
$$;
comment on function public.is_short_age_closing(uuid) is
  'Internal: whether a closed account keeps its content for 30 days instead of 12 months (S1-E2-32).';

-- As S1-E13-12 built it. New: the end hangs on the reason.
create or replace function public.banned_content_terms() returns TABLE(user_id uuid, ends_at timestamp with time zone)
language sql
stable
security definer
set search_path = ''
as $$
  select bans.user_id,
    public.ban_content_ends_at(bans)
  from public.sanctions as bans
  where bans.kind = 'ban' and bans.lifted_at is null
    and public.is_feature_enabled('banned_account_rights')
    and public.setting_value('banned_account_rights_since') is not null
    and not exists (
      select 1 from public.account_deletions as deletions
      where deletions.user_id = bans.user_id and deletions.cancelled_at is null
        and (deletions.completed_at is not null or deletions.letter_queued_at is not null
             or deletions.reason = 'requested'));
$$;

-- As S1-E13-12 built it. New: a ban only for missing proof ends with the content, after 12 months.
create or replace function public.ban_record_ends_at(ban public.sanctions) returns timestamp with time zone
language sql
stable
security definer
set search_path = ''
as $$
  select case when ban.age_reason = 'proof_missing'
      and not exists (select 1 from public.child_image_cases_of(ban.user_id))
      and not exists (select 1 from public.abuse_image_evidence where abuse_image_evidence.user_id = ban.user_id)
    then public.ban_content_ends_at(ban)
  else greatest(ban.starts_at, (
      select max(appeals.decided_at) from public.appeals
      join public.statements_of_reasons as statements on statements.id = appeals.statement_id
      where statements.sanction_id = ban.id or statements.case_id = ban.case_id))
    + make_interval(years => case
        when exists (select 1 from public.child_image_cases_of(ban.user_id))
          or exists (select 1 from public.abuse_image_evidence where abuse_image_evidence.user_id = ban.user_id)
          then public.keep_setting('banned_child_image_keep_years', 5)
        else public.keep_setting('banned_record_keep_years', 3) end) end;
$$;

-- As S1-E13-12 built it. New: a 30-day account is deleted on its day, with the email the night after the ban.
create or replace function public.plan_ended_banned_accounts() returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  term record;
  link public.banned_account_copy_links;
  notice interval := make_interval(days => public.keep_setting('banned_content_notice_days', 30));
  planned integer := 0;
begin
  if public.setting_value('banned_content_deletion') is distinct from '"delete"'::jsonb then
    return 0;
  end if;
  for term in
    select terms.user_id,
      -- Thirty days in all for a child's account, so its email only has to leave the copy link its days.
      greatest(terms.ends_at, now() + case when public.is_short_age_closing(terms.user_id)
        then make_interval(days => public.keep_setting('banned_copy_link_days', 7)) else notice end) as deletes_at
    from public.banned_content_terms() as terms where terms.ends_at <= now() + notice
  loop
    -- Step 1: the email holds the copy link, so a copy that staff must check first waits for them.
    select * into link from public.banned_account_copy_links as links
    where links.sanction_id = (public.live_ban_with_copy(term.user_id)).id;
    continue when not public.banned_copy_may_go(term.user_id, link.checked_for, link.checked_at);
    -- Step 2: the date.
    update public.account_deletions set letter_queued_at = now(), delete_after = term.deletes_at
    where account_deletions.user_id = term.user_id and account_deletions.reason = 'unused'
      and account_deletions.cancelled_at is null and account_deletions.completed_at is null;
    if not found then
      insert into public.account_deletions (user_id, delete_after, reason, letter_queued_at)
      values (term.user_id, term.deletes_at, 'banned_term', now());
    end if;
    -- Step 3: the email.
    perform public.queue_banned_deletion_letter(term.user_id, 'account_deletion');
    planned := planned + 1;
  end loop;
  return planned;
end;
$$;

-- As S1-E13-11 built it. New: an appeal against a closing for age stops all of the deletion.
create or replace function public.delete_banned_accounts() returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  deletion public.account_deletions;
  link public.banned_account_copy_links;
  waits text[];
  deleted_count integer := 0;
begin
  perform public.plan_closing_banned_accounts();
  for deletion in
    select * from public.account_deletions
    where account_deletions.letter_queued_at is not null and account_deletions.delete_after <= now()
      and account_deletions.cancelled_at is null and account_deletions.completed_at is null
      and (public.live_ban_with_copy(account_deletions.user_id)).id is not null
    order by account_deletions.delete_after
    for update skip locked
  loop
    -- Step 1: the copy went first, and no letter is still on its way.
    select * into link from public.banned_account_copy_links as links
    where links.sanction_id = (public.live_ban_with_copy(deletion.user_id)).id;
    waits := public.banned_deletion_waits(deletion.user_id);
    continue when 'email' = any (waits);
    -- An appeal against a closing for age is about the whole account, so nothing goes before its decision.
    continue when 'appeal' = any (waits)
      and (public.live_ban_with_copy(deletion.user_id)).age_reason is not null;
    continue when deletion.content_deleted_at is null
      and (link.sent_at is null or link.sent_at < deletion.letter_queued_at
           or public.banned_copy_link_state(link) not in ('used', 'expired'));
    -- Step 2: the content. What is held stays, and goes on a later night.
    perform public.delete_banned_account_content(deletion.user_id);
    if deletion.content_deleted_at is null then
      deleted_count := deleted_count + 1;
    end if;
    -- Step 3: the sign-in address, once no outcome has to reach the person any more.
    if cardinality(waits) = 0 then
      perform public.erase_closed_account(deletion.user_id);
    end if;
    update public.account_deletions
    set content_deleted_at = coalesce(account_deletions.content_deleted_at, now()),
        completed_at = case when cardinality(waits) = 0 then now() end
    where account_deletions.id = deletion.id;
  end loop;
  return deleted_count;
end;
$$;

/**
 * banned_deletion_json: what the letter says about the deletion, as S1-E13-12 built it.
 *
 * New keys: kept_days instead of kept_months for a 30-day account; ban_ends_on (yyyy-mm-dd) when the ban
 * goes with the content; waits_fully when an open appeal stops everything. Internal.
 */
create or replace function public.banned_deletion_json(target_user_id uuid, is_for_parent boolean) returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'delete_on', (deletions.delete_after at time zone 'Europe/Bucharest')::date,
    'reference', (select data_requests.reference from public.data_requests
                  where data_requests.id = deletions.data_request_id),
    -- A parent's letter gives no number: five years would tell that there is a child image case (Nora, SAFETY).
    'keep_years', case when is_for_parent then null
      when 'evidence' = any (waiting.reasons) or exists (select 1 from public.child_image_cases_of(target_user_id))
        then public.keep_setting('banned_child_image_keep_years', 5)
      else public.keep_setting('banned_record_keep_years', 3) end,
    'waits', waiting.reasons && array['appeal', 'case', 'order'],
    'keeps_evidence', not is_for_parent and 'evidence' = any (waiting.reasons),
    'username', case when is_for_parent then
      (select profiles.handle from public.profiles where profiles.id = target_user_id) end)
    || case when deletions.reason in ('banned_term', 'unused')
      then case when public.is_short_age_closing(target_user_id)
        then jsonb_build_object('kept_days', public.keep_setting('banned_young_content_keep_days', 30))
        else jsonb_build_object('kept_months', public.keep_setting('banned_content_keep_months', 12)) end
      else '{}' end
    -- Closed only because no proof came: the ban ends with the content (S1-E2-32).
    || case when ban.age_reason = 'proof_missing'
      then jsonb_build_object('ban_ends_on', (public.ban_record_ends_at(ban) at time zone 'Europe/Bucharest')::date)
      else '{}' end
    || case when ban.age_reason is not null and 'appeal' = any (waiting.reasons)
      then jsonb_build_object('waits_fully', true) else '{}' end
  from public.account_deletions as deletions
  cross join lateral (select public.banned_deletion_waits(target_user_id) as reasons) as waiting
  left join lateral public.active_sanction(target_user_id, 'ban') as ban on true
  where deletions.user_id = target_user_id and deletions.letter_queued_at is not null
    and deletions.cancelled_at is null and deletions.completed_at is null;
$$;

/**
 * admin_account_sanctions: an account's sanctions, as S1-E13-12 built it. New: age_reason.
 */
drop function public.admin_account_sanctions(uuid);
create function public.admin_account_sanctions(target_user_id uuid) returns TABLE(id uuid, kind public.sanction_kind, starts_at timestamp with time zone, ends_at timestamp with time zone, lifted_at timestamp with time zone, note text, applied_by_handle text, case_reference text, is_live boolean, was_under_18 boolean, age_reason text)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.staff_may('user_sanctions', 'view') then
    raise exception 'Only moderation staff can see sanctions.' using errcode = 'insufficient_privilege';
  end if;
  return query
    select sanctions.id, sanctions.kind, sanctions.starts_at, sanctions.ends_at, sanctions.lifted_at,
           sanctions.note, staff.handle, cases.reference,
           -- A warning is a record, never "live"; the others are live until they end or are lifted.
           sanctions.kind <> 'warning' and sanctions.lifted_at is null
             and (sanctions.ends_at is null or sanctions.ends_at > now()),
           sanctions.was_under_18, sanctions.age_reason
    from public.sanctions
    join public.profiles as staff on staff.id = sanctions.applied_by_user_id
    left join public.cases on cases.id = sanctions.case_id
    where sanctions.user_id = target_user_id
    order by sanctions.starts_at desc;
end;
$$;
comment on function public.admin_account_sanctions(uuid) is
  'Staff: an account''s sanctions, newest first (S1-E10-06, S1-E13-12, S1-E2-32).';


/* ---------- 7. Who may call what ---------- */

revoke execute on function public.latest_age_proof_request(uuid) from public, anon, authenticated;
revoke execute on function public.age_proof_closing_at(uuid) from public, anon, authenticated;
revoke execute on function public.age_warning_of(uuid) from public, anon, authenticated;
revoke execute on function public.age_warning_over_at(uuid, timestamptz) from public, anon, authenticated;
revoke execute on function public.parental_consent_erasure_due_at(uuid) from public, anon, authenticated;
revoke execute on function public.age_proof_closing_due_at(uuid) from public, anon, authenticated;
revoke execute on function public.age_closing_problem(uuid, text) from public, anon, authenticated;
revoke execute on function public.ban_content_ends_at(public.sanctions) from public, anon, authenticated;
revoke execute on function public.is_short_age_closing(uuid) from public, anon, authenticated;
revoke execute on function public.admin_age_decisions_waiting() from public, anon;
grant execute on function public.admin_age_decisions_waiting() to authenticated;
revoke execute on function public.admin_age_closing(uuid) from public, anon;
grant execute on function public.admin_age_closing(uuid) to authenticated;
revoke execute on function public.admin_close_account_for_age(uuid, text, text, text) from public, anon;
grant execute on function public.admin_close_account_for_age(uuid, text, text, text) to authenticated;
revoke execute on function public.admin_account_sanctions(uuid) from public, anon;
grant execute on function public.admin_account_sanctions(uuid) to authenticated;
