/**
 * DIDIT-1: the Didit face age check in the UK, Australia and Brazil (Robert, 11 Dec 2026,
 * 11:18-11:28 UTC; ADR 0010, Didit section).
 *
 * Robert's rules:
 * - Every member still gives the full date of birth at sign-up. In the countries of the
 *   age_check_countries setting (GB, AU, BR) the face age estimate then judges that date; nowhere
 *   else is an age check needed (11:18 UTC: "only face age estimation for the 3 markets where that
 *   is mandatory").
 * - The server only passes Didit's estimate on, once and signed. The database works the age out
 *   again from the date of birth it holds and decides (11:23 UTC: "for Supabase to do it again").
 *   The estimate itself is never stored (CLAUDE.md rule 5).
 * - The date and the face match when they are at most age_check_face_margin years apart (3).
 *   Adult (18+) stories open when the face looks age_check_adult_face_age or over: 18, not 21
 *   (11:26 UTC: someone over 21 who looks young must not be shut out).
 * - A face below the country's own minimum age, or a face that doesn't match the date, makes the
 *   account read-only: never closed automatically. The database opens a manual age check and a
 *   support ticket at once, whose automatic message asks for proof of age and says how the
 *   document is handled under the GDPR (11:26 UTC). The proof upload itself is DIDIT-1b.
 *
 * What it changes:
 * - account_state() asks for the age check only in the age_check_countries once the
 *   date-of-birth rules are on (before, the old rule stays: every account waits for a check
 *   unless adults_only lets an adult in). Without this, switching adults_only off at the
 *   switch-over would have sent every member in the world to an age check.
 * - face_age_check_result(): the pure decision, so its rules are tested one by one.
 * - record_face_age_check(): the signed entry point the webhook calls with the estimate.
 * - open_age_proof_ticket(): the manual check plus the support ticket after a mismatch.
 * - support_ticket_messages.is_automatic: a reply the system wrote, the only staff reply with no
 *   author.
 * - Settings age_check_face_margin, age_check_adult_face_age, age_check_proof_ticket_subject and
 *   the canned reply "Age check: proof of age" (editable by staff in Support).
 * Who calls it: server/age-check.ts (the webhook) through the anon key, signed with
 * AGE_CHECK_SECRET. Tests: supabase/tests/database/501-didit1-face-age-check.test.sql.
 */

/* ---------- 1. Settings and the automatic message ---------- */

insert into public.settings (key, value, is_public, description) values
  ('age_check_face_margin', '3'::jsonb, false,
   'How many years Didit''s face age estimate may differ from the age the date of birth gives and still match (DIDIT-1; Robert, 11 Dec 2026).'),
  ('age_check_adult_face_age', '18'::jsonb, false,
   'The face age from which Adult (18+) stories open after a face age check: 18, not 21 (DIDIT-1; Robert, 11 Dec 2026, 11:26 UTC).'),
  ('age_check_proof_ticket_subject',
   '{"en": "Age check: proof of age needed", "ro": "Verificarea vârstei: e nevoie de o dovadă a vârstei"}'::jsonb, false,
   'The subject of the support ticket opened when a face age check doesn''t match the date of birth, per language (DIDIT-1).')
on conflict (key) do nothing;

-- The automatic message staff can edit in Support › Canned replies. Its id is fixed so the
-- database can find it again (open_age_proof_ticket).
insert into public.support_canned_replies (id, title, body_ro, body_en) values (
  '2cc63418-aefb-434d-aa47-d8ad153116a8',
  'Age check: proof of age',
  E'Bună, {{name}},\n\nVerificarea vârstei după chip nu s-a potrivit cu data nașterii din cont, așa că deocamdată contul poate citi, dar nu poate scrie. Nu s-a închis nimic.\n\nCa să-l deschidem din nou, avem nevoie de o dovadă a vârstei: un pașaport, o carte de identitate, un permis de conducere, un certificat de naștere sau o legitimație de școală pe care se vede data nașterii. O poți trimite din pagina Verificarea vârstei. Trimite documentul întreg, fără nimic acoperit, ca să putem verifica că e autentic.\n\nCum o folosim: conform GDPR, folosim documentul doar ca să confirmăm vârsta și îl ștergem imediat după ce decidem, cel târziu după 30 de zile. Păstrăm doar rezultatul.\n\nEchipa de suport',
  E'Hi {{name}},\n\nThe face age check didn''t match the date of birth on the account, so for now the account can read but not write. Nothing has been closed.\n\nTo open it again, we need proof of age: a passport, ID card, driving licence, birth certificate or school card that shows the date of birth. Send it from the Age check page. Send the whole document with nothing covered, so we can check it''s genuine.\n\nHow we use it: under the GDPR we use the document only to confirm the age, and we delete it as soon as we decide, after 30 days at the latest. We keep only the result.\n\nThe support team'
) on conflict (id) do nothing;

/* ---------- 2. An automatic reply has no author ---------- */

alter table public.support_ticket_messages
  add column is_automatic boolean not null default false;

comment on column public.support_ticket_messages.is_automatic is
  'A reply the system wrote by itself (DIDIT-1: the proof-of-age request), so it has no staff author.';

alter table public.support_ticket_messages
  drop constraint support_ticket_messages_staff_have_an_author;
alter table public.support_ticket_messages
  add constraint support_ticket_messages_staff_have_an_author check (
    kind = 'from_requester' or author_user_id is not null
    or (kind = 'staff_reply' and is_automatic));

/* ---------- 3. The age check is needed only where the law asks for it ---------- */

/**
 * account_state: why an account can or cannot write; only `active` may write.
 * Input: target_user_id. Returns: an account_status.
 * Change in DIDIT-1 (step 5): once date_of_birth_rules is on, `age_check_pending` applies only to
 * a profile whose country is in the age_check_countries setting (GB, AU, BR); elsewhere the date of
 * birth alone is enough (Robert, 11 Dec 2026). Every other step is as before.
 * Where it fits: is_active_member() and every write policy (architecture 1.7.8).
 */
create or replace function public.account_state(target_user_id uuid)
returns public.account_status
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  profile_row public.profiles;
  email_confirmed_on timestamptz;
  band public.age_band;
  adults_only boolean := public.is_feature_enabled('adults_only');
  today date := (now() at time zone 'Europe/Bucharest')::date;
begin
  -- Step 1: no live profile, no account.
  select * into profile_row from public.profiles where profiles.id = target_user_id;
  if not found or profile_row.deleted_at is not null then
    return 'deleted';
  end if;

  -- Step 2: the email must be confirmed (S1-E2-01).
  select users.email_confirmed_at into email_confirmed_on
  from auth.users where users.id = target_user_id;
  if email_confirmed_on is null then
    return 'email_unconfirmed';
  end if;

  -- Step 3: a ban or a suspension stops every write (S1-E10-06; DSA art. 23).
  if (public.active_sanction(target_user_id, 'ban')).id is not null then
    return 'banned';
  end if;
  if (public.active_sanction(target_user_id, 'suspension')).id is not null then
    return 'suspended';
  end if;

  -- Step 4: a staff account never writes as a member; a writer account stays separate (Q14a).
  -- An account on the staff domain counts too, role or not: on the main site it only reads
  -- (Robert, 1 Dec 2026; S1-E2-07c).
  if exists (select 1 from public.staff_roles where staff_roles.user_id = target_user_id)
     or public.is_staff_domain_account(target_user_id) then
    return 'staff_account';
  end if;

  -- Step 4b: still waiting for a place (WAITLIST-1).
  if public.is_on_waitlist(target_user_id) then
    return 'waitlisted';
  end if;

  -- Step 4c: no date of birth yet. Once the date-of-birth rules are on, a member who joined with a
  -- year gives the full date on the Finish account page before writing again; reading stays open
  -- (DOB-1; Robert, 9 Dec 2026).
  if public.is_feature_enabled('date_of_birth_rules') and profile_row.birth_date is null then
    return 'birth_date_missing';
  end if;

  -- Step 5: the age rules (S1-E2-02, S1-E2-08), the age check before a parent is asked. The age is
  -- exact from the date of birth when there is one (DOB-1), and a date below the country's own
  -- minimum age follows the same path as a sign-up would.
  if profile_row.age_check_result = 'failed' then
    return 'age_check_failed';
  end if;
  band := public.person_age_band(
    profile_row.birth_date,
    profile_row.birth_year,
    profile_row.birth_month,
    profile_row.age_check_result,
    today
  );
  if band = 'under_13' or (adults_only and band <> '18_plus') then
    return 'minor_not_admitted';
  end if;
  if profile_row.birth_date is not null
     and public.age_rule_outcome_for_age(public.age_on(profile_row.birth_date, today),
           profile_row.country_code, profile_row.legal_region_code) in ('blocked', 'under_minimum') then
    return 'minor_not_admitted';
  end if;
  -- The check waits only where it is needed: with the date-of-birth rules on, only in the
  -- age_check_countries, whose law doesn't accept a typed date (DIDIT-1; Robert, 11 Dec 2026).
  if profile_row.age_check_result = 'pending'
     and not (adults_only and band = '18_plus')
     and (not public.is_feature_enabled('date_of_birth_rules')
          or coalesce(public.setting_value('age_check_countries'), '[]'::jsonb)
             ? upper(coalesce(profile_row.country_code, ''))) then
    return 'age_check_pending';
  end if;

  -- Step 6: below the age the country's rule sets, a parent's or guardian's yes (S1-E2-03,
  -- MARKETS-1; GDPR art. 8 and local equivalents), after any grace the rules gave.
  if public.needs_country_consent(target_user_id)
     and coalesce(profile_row.consent_grace_until, '-infinity') <= now() then
    return 'awaiting_parental_consent';
  end if;

  -- Step 7: a username, so what the person writes can be shown with a name (S1-E2-04).
  if profile_row.handle is null then
    return 'handle_missing';
  end if;

  -- Step 8: a new important version of the terms or privacy notice must be accepted (S1-E14-01).
  if public.needs_legal_acceptance(target_user_id) then
    return 'legal_acceptance_required';
  end if;

  return 'active';
end;
$$;

comment on function public.account_state(uuid) is
  'Internal: why an account can or cannot write; only active may write (architecture 1.7.8).';

/* ---------- 4. The decision itself ---------- */

/**
 * face_age_check_result: what a face age estimate says about a date of birth.
 * Inputs: date_age (the age the date of birth gives today), face_age (Didit's estimate, whole
 * years), country_minimum (the country's own minimum age: 13, or 16 in Australia), margin (years
 * the two may differ), adult_face_age (the face age that opens Adult stories).
 * Returns: 18_or_over, 13_or_over or failed (failed = the face and the date don't match).
 * Rules (Robert, 11 Dec 2026): a face below the country's minimum never passes; an adult date
 * passes as 18 or over when the face looks adult_face_age or over, and as 13 or over (no Adult
 * stories) when the face is younger but within the margin; a date under 18 passes as 13 or over
 * when the face is within the margin either way.
 * Where it fits: record_face_age_check() calls it; nothing else does.
 */
create or replace function public.face_age_check_result(
  date_age integer,
  face_age integer,
  country_minimum integer,
  margin integer,
  adult_face_age integer
)
returns public.age_check_result
language plpgsql
immutable
set search_path = ''
as $$
begin
  -- Step 1: nothing to compare, or a face below the country's minimum age.
  if date_age is null or face_age is null or face_age < country_minimum then
    return 'failed';
  end if;
  -- Step 2: an adult date of birth.
  if date_age >= 18 then
    if face_age >= adult_face_age then
      return '18_or_over';
    end if;
    if date_age - face_age <= margin then
      return '13_or_over';
    end if;
    return 'failed';
  end if;
  -- Step 3: a date under 18 must be close to the face, older or younger.
  if abs(face_age - date_age) <= margin then
    return '13_or_over';
  end if;
  return 'failed';
end;
$$;

comment on function public.face_age_check_result(integer, integer, integer, integer, integer) is
  'Internal: what a face age estimate says about the age a date of birth gives (DIDIT-1; Robert, 11 Dec 2026).';

revoke all on function public.face_age_check_result(integer, integer, integer, integer, integer) from public, anon, authenticated;

/* ---------- 5. After a mismatch: a manual check and a ticket ---------- */

/**
 * open_age_proof_ticket: opens the manual age check and the support ticket asking for proof of
 * age, once (an open request or an open age-check ticket is reused).
 * Input: person_id. Returns: nothing.
 * The ticket's message is the canned reply "Age check: proof of age" in the member's language,
 * sent as an automatic staff reply, so the reply email goes out like any other.
 * Where it fits: record_face_age_check() after a face that doesn't match (Robert, 11 Dec 2026,
 * 11:26 UTC: "a ticket should be opened automatically asking them to provide proof of ID").
 */
create or replace function public.open_age_proof_ticket(person_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  ticket_language text;
  subject_text text;
  reply public.support_canned_replies;
  new_ticket public.support_tickets;
begin
  -- Step 1: the manual check staff decide, unless one is already open.
  if not exists (select 1 from public.manual_age_checks
                 where manual_age_checks.user_id = person_id and manual_age_checks.status = 'open') then
    insert into public.manual_age_checks (user_id) values (person_id);
  end if;
  -- Step 2: one open age-check ticket at a time.
  if exists (select 1 from public.support_tickets
             where support_tickets.requester_user_id = person_id
               and 'age-check' = any (support_tickets.tags)
               and support_tickets.status not in ('solved', 'closed')) then
    return;
  end if;
  -- Step 3: the ticket in the member's language, waiting on them, high priority.
  select public.written_language_for(profiles.locale) into ticket_language
  from public.profiles where profiles.id = person_id;
  ticket_language := coalesce(ticket_language, 'ro');
  subject_text := coalesce(public.setting_value('age_check_proof_ticket_subject') ->> ticket_language,
                           'Age check');
  insert into public.support_tickets (requester_user_id, language, subject, channel, status, priority,
    category, tags)
  values (person_id, ticket_language, subject_text, 'in_app', 'pending_on_user', 'high', 'account',
    array['age-check'])
  returning * into new_ticket;
  perform public.record_support_event(new_ticket.id, 'created', null,
    jsonb_build_object('channel', 'in_app', 'automatic', true));
  -- Step 4: the automatic message, from the canned reply staff can edit, greeting the member
  -- by {{name}} like every canned reply: the pen name they chose, or else @username, never a
  -- real name (Robert, 11 Dec 2026).
  select * into reply from public.support_canned_replies
  where support_canned_replies.id = '2cc63418-aefb-434d-aa47-d8ad153116a8'
    and support_canned_replies.deleted_at is null;
  if found then
    insert into public.support_ticket_messages (ticket_id, kind, author_user_id, body, channel, is_automatic)
    values (new_ticket.id, 'staff_reply', null,
      replace(case when ticket_language = 'en' then reply.body_en else reply.body_ro end, '{{name}}',
        (select coalesce(nullif(btrim(profiles.pen_name), ''), '@' || profiles.handle)
         from public.profiles where profiles.id = person_id)), 'in_app', true);
  end if;
end;
$$;

comment on function public.open_age_proof_ticket(uuid) is
  'Internal: after a face age check that doesn''t match, opens a manual age check and a ticket asking for proof of age (DIDIT-1).';

revoke all on function public.open_age_proof_ticket(uuid) from public, anon, authenticated;

/* ---------- 5b. The face check's lowest age for a person ---------- */

/**
 * face_check_minimum_age: the lowest age a face may look in the person's country, which is the
 * country's minimum age, or the age below which sign-up is blocked when that is higher (16 in
 * Australia, 13 in the UK and Brazil).
 * Input: person (a profiles row). Returns: the age in years.
 * Where it fits: my_age_check() hands it to our server, which picks the Didit workflow (13+ or
 * 16+, Robert, 11 Dec 2026, 11:34 UTC); record_face_age_check() judges with it again, so a wrong
 * workflow can never let a face through.
 */
create or replace function public.face_check_minimum_age(person public.profiles)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(coalesce(country_rule.minimum_age, 13), coalesce(country_rule.signup_blocked_below, 0))
  from public.age_rule_for(person.country_code, person.legal_region_code) as country_rule;
$$;

comment on function public.face_check_minimum_age(public.profiles) is
  'The lowest age a face may look in the person''s country: minimum age or sign-up block, whichever is higher (DIDIT-1).';

revoke all on function public.face_check_minimum_age(public.profiles) from public, anon, authenticated;

/* ---------- 6. The signed entry point ---------- */

/**
 * record_face_age_check: stores what a Didit face age check means for the person, decided here
 * from the date of birth on file.
 * Inputs: yoti_session_id (the service's session ID; the column keeps its first service's name),
 * estimated_age (Didit's estimate, whole years, used once and never stored), signature (our
 * server's HMAC of 'face|<session>|<age>' with the Vault secret age_check_secret).
 * Returns: { outcome: ok, result } or { outcome: not_found } for an unknown or expired session.
 * Errors: insufficient_privilege for an unsigned call; check_violation for an age outside 1-120.
 * Where it fits: Didit → /api/age-check/webhook (server/age-check.ts) → this function.
 */
create or replace function public.record_face_age_check(
  yoti_session_id text,
  estimated_age integer,
  signature text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  session_row public.age_check_sessions;
  person public.profiles;
  today date := (now() at time zone 'Europe/Bucharest')::date;
  date_age integer;
  judged public.age_check_result;
  stored public.age_check_result;
begin
  -- Step 1: only our server's signed payload counts.
  if not public.age_check_is_signed(
       'face|' || record_face_age_check.yoti_session_id || '|' || record_face_age_check.estimated_age,
       signature) then
    raise exception 'Only our server can record an age check.' using errcode = 'insufficient_privilege';
  end if;
  if estimated_age is null or estimated_age not between 1 and 120 then
    raise exception 'Unknown age.' using errcode = 'check_violation', hint = 'unknown_age';
  end if;
  -- Step 2: the session must be open; an expired one is simply forgotten.
  delete from public.age_check_sessions
  where age_check_sessions.yoti_session_id = record_face_age_check.yoti_session_id
  returning * into session_row;
  if not found or session_row.expires_at <= now() then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 3: the age the date of birth gives today; with only a year, the youngest it can be.
  select * into person from public.profiles where profiles.id = session_row.user_id for update;
  date_age := coalesce(public.age_on(person.birth_date, today),
                       extract(year from today)::integer - person.birth_year - 1);
  -- Step 4: the decision, with the country's own lowest joining age: its minimum age, or the age
  -- below which sign-up is blocked when that is higher (16 in Australia).
  judged := public.face_age_check_result(
    date_age,
    estimated_age,
    public.face_check_minimum_age(person),
    coalesce((public.setting_value('age_check_face_margin'))::integer, 3),
    coalesce((public.setting_value('age_check_adult_face_age'))::integer, 18));
  -- Step 5: only the result, its date and its method reach the profile (rule 5). A later
  -- mismatch doesn't undo an earlier pass, as with every other check.
  stored := case
    when judged = 'failed' and person.age_check_result in ('13_or_over', '18_or_over')
      then person.age_check_result
    else judged
  end;
  update public.profiles
  set age_check_result = stored, age_checked_at = now(), age_check_method = 'facial_estimation'
  where profiles.id = person.id;
  insert into public.age_check_attempts (user_id, threshold, outcome, method)
  values (person.id, session_row.threshold, case when judged = 'failed' then 'failed' else 'passed' end,
    'facial_estimation');
  -- Step 6: a mismatch keeps the account read-only and asks for proof (never closes it).
  if stored = 'failed' then
    perform public.open_age_proof_ticket(person.id);
  end if;
  return jsonb_build_object('outcome', 'ok', 'result', stored);
end;
$$;

comment on function public.record_face_age_check(text, integer, text) is
  'Our server passes on a Didit face age estimate once; the database judges it against the date of birth and stores only the result (DIDIT-1).';

revoke all on function public.record_face_age_check(text, integer, text) from public;
-- Callable without a sign-in, like record_age_check_result(): it acts only when signed.
grant execute on function public.record_face_age_check(text, integer, text) to anon, authenticated;


/* ---------- 7. my_age_check() names the face check's lowest age ---------- */

/**
 * my_age_check: as in S1-E2-08b, plus face_minimum_age, so our server starts the Didit workflow
 * that matches the member's country (13+ for the UK and Brazil, 16+ for Australia; Robert,
 * 11 Dec 2026, 11:34 UTC). Everything else is unchanged.
 * Returns: { outcome, result, checked_at, method, threshold, face_minimum_age, can_start,
 * is_checking, needs_check, can_ask_manual, manual_check } or { outcome: not_found }.
 * Errors: insufficient_privilege when nobody is signed in.
 * Where it fits: the Age check page and POST /api/age-check/start (server/age-check.ts).
 */
create or replace function public.my_age_check()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  person public.profiles;
  state public.account_status;
begin
  -- Step 1: signed in, with a live profile.
  if (select auth.uid()) is null then
    raise exception 'Sign in to check your age.' using errcode = 'insufficient_privilege';
  end if;
  select * into person from public.profiles
  where profiles.id = (select auth.uid()) and profiles.deleted_at is null;
  if not found then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: what the account state says about the check, and the manual route.
  state := public.account_state(person.id);
  return jsonb_build_object(
    'outcome', 'ok',
    'result', person.age_check_result,
    'checked_at', person.age_checked_at,
    'method', person.age_check_method,
    'threshold', public.age_check_threshold_for(person),
    'face_minimum_age', public.face_check_minimum_age(person),
    'can_start', public.age_check_can_start_for(person),
    'is_checking', exists (
      select 1 from public.age_check_sessions
      where age_check_sessions.user_id = person.id and age_check_sessions.expires_at > now()),
    'needs_check', state in ('age_check_pending', 'age_check_failed'),
    'can_ask_manual', public.age_check_can_ask_manual(person),
    'manual_check', public.latest_manual_age_check(person.id));
end;
$$;

/* ---------- 8. Brazil gets its own age rule ---------- */

-- Brazil used the default row until now. Lei 15.211/2025 (ECA Digital, in force March 2026) asks
-- that an under-16's account on a social network be linked to a parent or guardian, which is the
-- default's own parent step under 16; the row makes that explicit and puts it on the lawyer's
-- list. Staff change it in Staff › Settings › Age rules by country; an existing row stays.
insert into public.country_age_rules (country_code, region_code, name, region_name, minimum_age,
  parental_consent_below, signup_blocked_below, legal_basis, source, date_checked, confidence,
  status, notes)
values
  ('BR', '', 'Brazil', '', 13, 16, null,
   'Lei 15.211/2025 (ECA Digital); LGPD art. 14',
   'https://www.bakermckenzie.com/en/insight/publications/alerts/2025/09/brazil-digital-eca-sets-new-protections',
   '2026-12-11', 'medium', 'to_verify',
   'Under-16 accounts linked to a parent or guardian; face age check (Didit) from 13 (Robert, 11 Dec 2026). Lawyer to confirm')
on conflict (country_code, region_code) do nothing;
