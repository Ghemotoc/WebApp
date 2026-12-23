/**
 * S1-E2-28: staff correct a wrong date of birth, the year included (Laura, LEGAL, 23 Dec 2026; the
 * Terms promise it in section 2; GDPR art. 16). It replaces the rule of 25 Oct 2026 that the year
 * given at sign-up never changes. Members still can't change their date of birth.
 *
 * The rules:
 * - A later date (the member is younger) needs no document. The rules of that age apply at once: the
 *   joining age, a parent's or guardian's yes, and Adult work that closes.
 * - An earlier date (the member is older) needs proof of age that staff accepted since the last
 *   correction, while the date on the account says under 18. Someone who is 18 or over on that date
 *   needs none: no rule changes above 18, so an ID would be collected for nothing (GDPR art. 5(1)(c);
 *   Vera, PRIVACY, 23 Dec 2026).
 * - Staff ask for the document with admin_ask_birth_date_proof(). It opens a manual age check, so the
 *   member can send proof in every country, and a support ticket that says what to send. The account
 *   stays as it is meanwhile.
 * - Staff save the date in the same step as the decision on the document, which is deleted then.
 *
 * What it changes:
 * - manual_age_checks.is_for_birth_date, three canned replies and a ticket subject staff can edit;
 * - new: admin_ask_birth_date_proof(), admin_check_birth_date_of_proof(), birth_date_needs_proof(),
 *   check_birth_date_of_proof(),
 *   write_corrected_birth_date() and reopen_adult_story_of();
 * - replaced: the trigger function keep_birth_year_with_birth_date(), admin_set_birth_date(),
 *   admin_decide_manual_age_check(), admin_manual_age_checks(), open_age_proof_ticket(),
 *   answer_age_check_ticket() and undo_decision_for_appeal().
 * Who calls it: src/features/staff (Users › the account, and Users › Manual age checks).
 * Tests: supabase/tests/database/607-correct-a-wrong-date-of-birth.test.sql.
 */

/* ---------- 1. A check opened for a wrong date of birth, and its words ---------- */

alter table public.manual_age_checks add column is_for_birth_date boolean not null default false;
comment on column public.manual_age_checks.is_for_birth_date is
  'True when staff asked for the document to correct a wrong date of birth, so the account itself waits for nothing (S1-E2-28).';

insert into public.settings (key, value, is_public, description) values
  ('birth_date_ticket_subject',
   '{"en": "Wrong date of birth: one document needed", "ro": "Dată a nașterii greșită: e nevoie de un document"}'::jsonb, false,
   'The subject of the support ticket opened when staff ask for proof to correct a date of birth, per language (S1-E2-28).')
on conflict (key) do nothing;

-- The messages staff can edit in Support › Canned replies, with fixed ids so the database finds them.
insert into public.support_canned_replies (id, title, body_ro, body_en) values
  ('6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e03', 'Date of birth: proof needed',
   E'Bună, {{name}},\n\nCa să corectăm data nașterii din cont, avem nevoie de un document oficial pe care se vede: un pașaport, o carte de identitate, un permis de conducere sau un certificat de naștere. Trimite documentul întreg, fără nimic acoperit, ca să putem verifica că e autentic.\n\nButonul pentru trimitere apare în partea de sus a site-ului după conectare. Contul rămâne așa cum este până răspundem.\n\nFolosim documentul doar ca să confirmăm data nașterii. Îl ștergem imediat după ce decidem, cel târziu după 30 de zile.\n\nEchipa de suport',
   E'Hi {{name}},\n\nTo correct the date of birth on the account, we need an official document that shows it: a passport, ID card, driver''s license or birth certificate. Send the whole document with nothing covered, so we can check it''s genuine.\n\nThe button to send it is at the top of the site after you log in. The account stays as it is until we answer.\n\nWe use the document only to confirm the date of birth. We delete it as soon as we decide, after 30 days at the latest.\n\nThe support team'),
  ('6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e04', 'Date of birth: corrected',
   E'Bună, {{name}},\n\nAm corectat data nașterii din cont. Regulile pentru vârsta corectă se aplică de acum.\n\n{{reason}}\n\nDocumentul a fost șters pe {{deleted_on}}.\n\nEchipa de suport',
   E'Hi {{name}},\n\nWe corrected the date of birth on the account. The rules for the correct age apply from now on.\n\n{{reason}}\n\nThe document was deleted on {{deleted_on}}.\n\nThe support team'),
  ('6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e05', 'Date of birth: not corrected',
   E'Bună, {{name}},\n\nNu am putut corecta data nașterii. Data din cont rămâne aceeași.\n\n{{reason}}\n\nDocumentul a fost șters pe {{deleted_on}}. Pentru o nouă încercare, răspunde aici.\n\nEchipa de suport',
   E'Hi {{name}},\n\nWe couldn''t correct the date of birth. The date on the account stays the same.\n\n{{reason}}\n\nThe document was deleted on {{deleted_on}}. To try again, reply here.\n\nThe support team')
on conflict (id) do nothing;

/* ---------- 2. The year follows a correction by staff ---------- */

/**
 * Trigger on profiles (before the date of birth is written): refuses a future date and one that
 * disagrees with the year and month given at sign-up, then keeps both in step with the date. Only
 * write_corrected_birth_date() may move the year: it names the account in the transaction's
 * app.birth_date_correction, as a space's hand-over does (IDEAS-3e).
 */
create or replace function public.keep_birth_year_with_birth_date()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.birth_date is null then
    return new;
  end if;
  -- Step 1: a day that hasn't come yet can't be a date of birth (Romanian time, like every age rule).
  if new.birth_date > (now() at time zone 'Europe/Bucharest')::date then
    raise exception 'A date of birth must be a day in the past.'
      using errcode = 'check_violation', hint = 'not_a_past_day';
  end if;
  -- Step 2: the year of birth set at sign-up, and a month given with it, change only through staff
  -- (S1-E2-28; Laura, LEGAL, 23 Dec 2026; Terms, section 2; GDPR art. 16), so any other full date
  -- must agree with them. profiles_birth_year_never_changes only fires when a statement names
  -- birth_year, so the check is repeated here for a statement that names only birth_date.
  if tg_op = 'UPDATE' and old.birth_year is not null
     and coalesce(current_setting('app.birth_date_correction', true), '') <> old.id::text and (
       extract(year from new.birth_date)::smallint <> old.birth_year
       or (old.birth_month is not null and extract(month from new.birth_date)::smallint <> old.birth_month)) then
    raise exception 'The date of birth must match the year of birth given at sign-up.'
      using errcode = 'check_violation', hint = 'birth_year_fixed';
  end if;
  -- Step 3: the year and month follow the date.
  new.birth_year := extract(year from new.birth_date)::smallint;
  new.birth_month := extract(month from new.birth_date)::smallint;
  return new;
end;
$$;

comment on function public.keep_birth_year_with_birth_date() is
  'Trigger: refuses a future date of birth, or one that disagrees with the year (and month) given at sign-up unless staff correct it (S1-E2-28), and keeps birth_year and birth_month in step with birth_date (DOB-1).';

comment on column public.profiles.birth_year is
  'Year of birth from sign-up. Only a correction by staff changes it (S1-E2-28). Empty once the account is deleted (S1-E2-02, S1-E2-08).';

/* ---------- 3. When a correction needs proof ---------- */

/**
 * Whether a new date of birth needs an accepted proof of age first: it makes a member who
 * is under 18 on the date we hold older, and staff accepted no document that fits it since the last correction.
 *
 * @param target_user_id - the account
 * @param new_birth_date - the date staff want to save
 * @returns true when staff must ask for proof first
 * Called by: admin_set_birth_date().
 */
create or replace function public.birth_date_needs_proof(target_user_id uuid, new_birth_date date)
returns boolean
language plpgsql stable security definer
set search_path = ''
as $$
declare
  today date := (now() at time zone 'Europe/Bucharest')::date;
  person public.profiles;
  earliest_now date;
  accepted text;
begin
  -- Step 1: the date on the account; with only a year (and month), its first possible day.
  select * into person from public.profiles where profiles.id = target_user_id;
  earliest_now := coalesce(person.birth_date,
    make_date(person.birth_year::integer, coalesce(person.birth_month, 1)::integer, 1));
  -- Step 2: the same age or younger: no document (GDPR art. 5(1)(c), no more data than needed).
  if earliest_now is null or new_birth_date >= earliest_now then
    return false;
  end if;
  -- Step 3: 18 or over on the date we hold: no rule changes above 18 (Vera, 23 Dec 2026). With only
  -- a year, the youngest age it can mean (born on its last day).
  if public.person_age(person.birth_date, person.birth_year, person.birth_month, today) >= 18 then
    return false;
  end if;
  -- Step 4: the latest document staff accepted since the date last changed. One that showed under 18
  -- opens nothing: it may show 14 while the new date says 17, which would skip a parent's yes (Nora,
  -- SAFETY, 23 Dec 2026). Staff then ask again and save the date together with the decision.
  select checks.status into accepted from public.manual_age_checks as checks
  where checks.user_id = target_user_id and checks.status in ('passed_13', 'passed_18')
    and checks.proof_sent_at is not null
    and checks.decided_at > coalesce((
      select max(changes.created_at) from public.profile_staff_changes as changes
      where changes.user_id = target_user_id and changes.detail = 'birth_date'), '-infinity')
  order by checks.decided_at desc
  limit 1;
  return accepted is distinct from 'passed_18';
end;
$$;
comment on function public.birth_date_needs_proof(uuid, date) is
  'Internal: whether a corrected date of birth makes a member under 18 older without an accepted proof of age (S1-E2-28).';
revoke execute on function public.birth_date_needs_proof(uuid, date) from public, anon, authenticated;

/**
 * Checks the date staff read on a document against their decision, before anything is saved.
 *
 * @param request - the manual age check being decided
 * @param decision - passed_13, passed_18 or refused
 * @param corrected_birth_date - the date on the document, or null
 * @param reason_given - the reason, for the shared account checks
 * Errors: check_violation (date_with_refusal, date_needed, not_a_past_day, unchanged, proof_needed,
 *   date_does_not_fit), or what require_account_action_allowed() raises.
 * Called by: admin_decide_manual_age_check().
 */
create or replace function public.check_birth_date_of_proof(
  request public.manual_age_checks, decision text, corrected_birth_date date, reason_given text)
returns void
language plpgsql stable security definer
set search_path = ''
as $$
declare
  new_age integer;
begin
  -- Step 1: a refusal changes no date; accepting a document sent for a wrong date needs the date.
  if decision = 'refused' then
    if corrected_birth_date is not null then
      raise exception 'A refused document can''t correct the date of birth.'
        using errcode = 'check_violation', hint = 'date_with_refusal';
    end if;
    return;
  end if;
  if corrected_birth_date is null then
    raise exception 'Type the date of birth the document shows.' using errcode = 'check_violation', hint = 'date_needed';
  end if;
  -- Step 2: who may act on this account, and a real past day that is new.
  perform public.require_account_action_allowed(request.user_id, reason_given);
  if public.birth_date_problem(corrected_birth_date) is not null then
    raise exception 'A date of birth must be a day in the past.' using errcode = 'check_violation', hint = 'not_a_past_day';
  end if;
  if exists (select 1 from public.profiles
             where profiles.id = request.user_id and profiles.birth_date = corrected_birth_date) then
    raise exception 'That is already the account''s date of birth.' using errcode = 'check_violation', hint = 'unchanged';
  end if;
  -- Step 3: the document itself, and an age that fits the decision.
  if request.proof_sent_at is null then
    raise exception 'The member hasn''t sent a document yet.' using errcode = 'check_violation', hint = 'proof_needed';
  end if;
  new_age := public.age_on(corrected_birth_date, (now() at time zone 'Europe/Bucharest')::date);
  if (decision = 'passed_18') <> (new_age >= 18) or new_age < 13 then
    raise exception 'The date doesn''t fit the decision.' using errcode = 'check_violation', hint = 'date_does_not_fit';
  end if;
end;
$$;
comment on function public.check_birth_date_of_proof(public.manual_age_checks, text, date, text) is
  'Internal: checks the date of birth staff read on a document before the decision is saved (S1-E2-28).';
revoke execute on function public.check_birth_date_of_proof(public.manual_age_checks, text, date, text)
  from public, anon, authenticated;

/* ---------- 4. Saving a corrected date ---------- */

/**
 * Saves a corrected date of birth, with the record, the audit row and the member's notice. The
 * caller has already checked who may do it and whether proof is needed.
 *
 * @param target_user_id - the account
 * @param new_birth_date - the correct date
 * @param reason_given - the reason, which the member reads
 * Called by: admin_set_birth_date() and admin_decide_manual_age_check().
 */
create or replace function public.write_corrected_birth_date(target_user_id uuid, new_birth_date date, reason_given text)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  old_date date;
  needed_consent boolean := coalesce(public.needs_country_consent(target_user_id), false);
  change_id uuid;
begin
  -- Step 1: the date; the trigger brings the year and month along for this one account. Adult work
  -- closes through profiles_close_adult_work when the writer is now under 18.
  select profiles.birth_date into old_date from public.profiles where profiles.id = target_user_id for update;
  perform set_config('app.birth_date_correction', target_user_id::text, true);
  update public.profiles set birth_date = new_birth_date where profiles.id = target_user_id;
  perform set_config('app.birth_date_correction', '', true);
  -- Step 2: a parent's yes this age newly needs is needed at once. The 14 days to get it count from
  -- today: without this, tonight's clean-up would delete an account that joined longer ago.
  if public.needs_country_consent(target_user_id) and not needed_consent then
    update public.profiles set consent_grace_until = now() where profiles.id = target_user_id;
  end if;
  -- Step 3: the record, the audit row and the notice, in the same transaction. The record that
  -- other staff and the member's notice read keeps no dates (staff see the age group only,
  -- architecture 1.8.3); the dates stay in the append-only audit log, which only admins read.
  insert into public.profile_staff_changes (user_id, changed_by_user_id, detail, reason_text, before_value, after_value)
  values (target_user_id, (select auth.uid()), 'birth_date', btrim(reason_given), null, null)
  returning id into change_id;
  perform public.log_staff_action(
    'account.birth_date_changed_by_staff', 'profiles', target_user_id::text, target_user_id, btrim(reason_given),
    jsonb_build_object('birth_date', old_date), jsonb_build_object('birth_date', new_birth_date));
  insert into public.notifications (user_id, kind, profile_change_id, is_required)
  values (target_user_id, 'profile_changed_by_staff', change_id, true);
end;
$$;
comment on function public.write_corrected_birth_date(uuid, date, text) is
  'Internal: saves a date of birth staff corrected, year included, with its record, audit row and notice (S1-E2-28).';
revoke execute on function public.write_corrected_birth_date(uuid, date, text) from public, anon, authenticated;

/**
 * Staff correct a member's date of birth, with a reason (DOB-1; the year too since S1-E2-28).
 *
 * @param target_user_id - the account
 * @param new_birth_date - the correct date
 * @param reason_given - the reason: audit log, change record and the member's notice
 * @returns the date saved
 * Errors: those of require_account_action_allowed(); check_violation (not_a_past_day, unchanged,
 *   proof_needed).
 */
create or replace function public.admin_set_birth_date(target_user_id uuid, new_birth_date date, reason_given text)
returns date
language plpgsql security definer
set search_path = ''
as $$
declare
  old_date date;
begin
  -- Step 1: the shared checks: a staff role that may act on accounts, not their own, a reason,
  -- a live account.
  perform public.require_account_action_allowed(target_user_id, reason_given);
  -- Step 2: a real past day, and a real change.
  if public.birth_date_problem(new_birth_date) is not null then
    raise exception 'A date of birth must be a day in the past.'
      using errcode = 'check_violation', hint = 'not_a_past_day';
  end if;
  select profiles.birth_date into old_date from public.profiles
  where profiles.id = target_user_id for update;
  if old_date is not distinct from new_birth_date then
    raise exception 'That is already the account''s date of birth.'
      using errcode = 'check_violation', hint = 'unchanged';
  end if;
  -- Step 3: a date that makes the member older needs an accepted proof of age.
  if public.birth_date_needs_proof(target_user_id, new_birth_date) then
    raise exception 'A date of birth that makes the member older needs proof of age first.'
      using errcode = 'check_violation', hint = 'proof_needed';
  end if;
  -- Step 4: save it, with the record, the audit row and the member's notice.
  perform public.write_corrected_birth_date(target_user_id, new_birth_date, reason_given);
  return new_birth_date;
end;
$$;

comment on function public.admin_set_birth_date(uuid, date, text) is
  'Staff correct a member''s date of birth with a reason; a date that makes the member older needs an accepted proof of age (DOB-1; S1-E2-28).';

/* ---------- 5. Asking for the document ---------- */

drop function public.open_age_proof_ticket(uuid);
/**
 * Opens a manual age check, so the member may send proof, and the support ticket that asks for it.
 *
 * @param person_id - the account
 * @param is_for_birth_date - true when staff ask in order to correct a date of birth (S1-E2-28);
 *   false after a face check that didn't match (DIDIT-1)
 * Called by: record_face_age_check() and admin_ask_birth_date_proof().
 */
create or replace function public.open_age_proof_ticket(person_id uuid, is_for_birth_date boolean default false)
returns void
language plpgsql security definer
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
    insert into public.manual_age_checks (user_id, is_for_birth_date)
    values (person_id, open_age_proof_ticket.is_for_birth_date);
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
  subject_text := coalesce(public.setting_value(case when is_for_birth_date then 'birth_date_ticket_subject'
    else 'age_check_proof_ticket_subject' end) ->> ticket_language,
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
  where support_canned_replies.id = case when is_for_birth_date
      then '6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e03'::uuid else '2cc63418-aefb-434d-aa47-d8ad153116a8'::uuid end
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

comment on function public.open_age_proof_ticket(uuid, boolean) is
  'Internal: the manual age check and the support ticket that ask for proof of age, after a face check that didn''t match (DIDIT-1) or to correct a date of birth (S1-E2-28).';
revoke execute on function public.open_age_proof_ticket(uuid, boolean) from public, anon, authenticated;

/**
 * Staff ask a member for a document, to correct a wrong date of birth.
 *
 * @param target_user_id - the account
 * @param reason_given - why, for the audit log
 * @returns true
 * Errors: those of require_account_action_allowed(); check_violation (already_asked) while a manual
 *   age check is open, or (proof_not_needed) when the account already says 18 or over, so nobody
 *   sends an ID for nothing (GDPR art. 5(1)(c)).
 */
create or replace function public.admin_ask_birth_date_proof(target_user_id uuid, reason_given text)
returns boolean
language plpgsql security definer
set search_path = ''
as $$
begin
  -- Step 1: a staff role that may act on accounts, a reason and a live account.
  perform public.require_account_action_allowed(target_user_id, reason_given);
  -- Step 2: one open check at a time.
  if exists (select 1 from public.manual_age_checks
             where manual_age_checks.user_id = target_user_id and manual_age_checks.status = 'open') then
    raise exception 'This member can already send proof of age.'
      using errcode = 'check_violation', hint = 'already_asked';
  end if;
  -- Step 3: only for a member who is under 18 on the date we hold.
  if exists (select 1 from public.profiles where profiles.id = target_user_id
             and public.person_age(profiles.birth_date, profiles.birth_year, profiles.birth_month,
               (now() at time zone 'Europe/Bucharest')::date) >= 18) then
    raise exception 'The account already says 18 or over, so no document is needed.'
      using errcode = 'check_violation', hint = 'proof_not_needed';
  end if;
  -- Step 4: the check, the ticket and the audit row.
  perform public.open_age_proof_ticket(target_user_id, true);
  perform public.log_staff_action('account.birth_date_proof_asked', 'profiles', target_user_id::text,
    target_user_id, btrim(reason_given));
  return true;
end;
$$;
comment on function public.admin_ask_birth_date_proof(uuid, text) is
  'Staff ask a member for one document so a wrong date of birth can be corrected (S1-E2-28).';
revoke execute on function public.admin_ask_birth_date_proof(uuid, text) from public, anon;
grant execute on function public.admin_ask_birth_date_proof(uuid, text) to authenticated;

/* ---------- 6. Deciding on the document ---------- */

drop function public.answer_age_check_ticket(uuid, text, text, timestamptz);
/**
 * Writes staff's decision on a proof of age into the member's open age-check ticket.
 *
 * @param is_for_birth_date - true when the document was asked for to correct a date of birth, which
 *   has replies of its own and always ends the ticket (S1-E2-28)
 * Called by: admin_decide_manual_age_check().
 */
create or replace function public.answer_age_check_ticket(person_id uuid, decision text, reason text, deleted_on timestamptz,
  is_for_birth_date boolean default false)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  ticket public.support_tickets;
  reply public.support_canned_replies;
  body text;
  result_words text;
begin
  -- Step 1: the open age-check ticket, if the member has one.
  select * into ticket from public.support_tickets
  where support_tickets.id = public.open_age_check_ticket_of(person_id) for update;
  if not found then
    return;
  end if;
  -- Step 2: the canned reply in the ticket's language, filled in.
  select * into reply from public.support_canned_replies
  where support_canned_replies.id = case
      when is_for_birth_date and decision = 'refused' then '6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e05'::uuid
      when is_for_birth_date then '6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e04'::uuid
      when decision = 'refused' then '6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e02'::uuid
      else '6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e01'::uuid end
    and support_canned_replies.deleted_at is null;
  if found then
    result_words := case when decision = 'passed_18' then '18+' else '13+' end;
    body := case when ticket.language = 'en' then reply.body_en else reply.body_ro end;
    body := replace(replace(replace(body, '{{result}}', result_words), '{{reason}}', coalesce(reason, '')),
      '{{deleted_on}}', to_char(coalesce(deleted_on, now()) at time zone 'Europe/Bucharest', 'YYYY-MM-DD'));
    -- Like every canned reply, it greets the member by {{name}}: the pen name they chose, or else
    -- @username, never a real name (Robert, 11 Dec 2026).
    body := replace(body, '{{name}}', coalesce((select coalesce(nullif(btrim(profiles.pen_name), ''), '@' || profiles.handle)
      from public.profiles where profiles.id = person_id), ''));
    insert into public.support_ticket_messages (ticket_id, kind, author_user_id, body, channel, is_automatic)
    values (ticket.id, 'staff_reply', null, body, 'in_app', true);
  end if;
  -- Step 3: a pass ends the ticket, and so does any answer about a wrong date of birth: that account
  -- waits for nothing. Another refusal leaves the ticket waiting on the member.
  if decision <> 'refused' or is_for_birth_date then
    update public.support_tickets set status = 'solved', solved_at = now(), last_message_at = now()
    where support_tickets.id = ticket.id;
    perform public.record_support_event(ticket.id, 'status', to_jsonb(ticket.status), to_jsonb('solved'::text));
  else
    update public.support_tickets set status = 'pending_on_user', last_message_at = now()
    where support_tickets.id = ticket.id;
  end if;
end;
$$;

comment on function public.answer_age_check_ticket(uuid, text, text, timestamptz, boolean) is
  'Internal: answers the member''s open age-check ticket with the decision on their proof (DIDIT-1b; S1-E2-28).';
revoke execute on function public.answer_age_check_ticket(uuid, text, text, timestamptz, boolean)
  from public, anon, authenticated;

drop function public.admin_decide_manual_age_check(uuid, text, text);
/**
 * Staff decide one manual age check, and correct the date of birth in the same step when the
 * document shows another one (S1-E2-28).
 *
 * @param request_id - the check
 * @param decision - passed_13, passed_18 or refused
 * @param reason - the reason the member reads
 * @param corrected_birth_date - the date the document shows, when the account's is wrong
 * @returns the outcome and the result on the account
 * Errors: not_allowed; check_violation (unknown_decision, reason_needed, not_open,
 *   proof_not_deleted and those of check_birth_date_of_proof()).
 */
create or replace function public.admin_decide_manual_age_check(request_id uuid, decision text, reason text, corrected_birth_date date default null)
returns jsonb
language plpgsql security definer
set search_path = ''
as $$
declare
  request public.manual_age_checks;
  before_result public.age_check_result;
  after_result public.age_check_result;
  clean_reason text := btrim(coalesce(reason, ''));
  deleted_on timestamptz;
begin
  -- Step 1: who may decide, and a decision with a reason (canvas 2.3, board S12).
  if not public.staff_may('users', 'act') then
    raise exception 'Only staff who handle accounts may decide manual age checks.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  if decision is null or decision not in ('passed_13', 'passed_18', 'refused') then
    raise exception 'Unknown decision.' using errcode = 'check_violation', hint = 'unknown_decision';
  end if;
  if char_length(clean_reason) not between 1 and 1000 then
    raise exception 'Write a reason (up to 1,000 characters).'
      using errcode = 'check_violation', hint = 'reason_needed';
  end if;
  -- Step 2: the request must still be open, and its proof files already deleted.
  select * into request from public.manual_age_checks
  where manual_age_checks.id = request_id and manual_age_checks.status = 'open'
  for update;
  if not found then
    raise exception 'This manual check is already decided.' using errcode = 'check_violation', hint = 'not_open';
  end if;
  if exists (select 1 from public.age_proof_files
             join storage.objects on objects.bucket_id = 'age-proofs' and objects.name = age_proof_files.object_name
             where age_proof_files.manual_age_check_id = request.id) then
    raise exception 'Delete the proof first.' using errcode = 'check_violation', hint = 'proof_not_deleted';
  end if;
  if corrected_birth_date is not null or request.is_for_birth_date then
    perform public.check_birth_date_of_proof(request, decision, corrected_birth_date, clean_reason);
  end if;
  -- Step 3: the decision on the request, and the proof's rows go with their deletion date.
  deleted_on := case when request.proof_sent_at is null then null
                     else coalesce(request.proof_deleted_at, now()) end;
  perform public.drop_waiting_proof_files(request.id);
  update public.manual_age_checks
  set status = decision, decision_reason = clean_reason, decided_at = now(), proof_deleted_at = deleted_on
  where manual_age_checks.id = request.id;
  update public.age_proof_guardian_links set status = 'replaced'
  where age_proof_guardian_links.manual_age_check_id = request.id and age_proof_guardian_links.status = 'sent';
  -- Step 4: the result on the profile (a pass is stored as a manual check).
  select age_check_result into before_result from public.profiles where profiles.id = request.user_id;
  after_result := public.manual_decision_result(decision, before_result);
  if decision <> 'refused' then
    update public.profiles
    set age_check_result = after_result, age_checked_at = now(), age_check_method = 'manual'
    where profiles.id = request.user_id;
  end if;
  -- Step 4b: the date of birth the document shows (S1-E2-28).
  if corrected_birth_date is not null then
    perform public.write_corrected_birth_date(request.user_id, corrected_birth_date, clean_reason);
  end if;
  -- Step 5: the audit log, the ticket's answer and the member's notification.
  perform public.log_staff_action('manual_age_check.decided', 'manual_age_checks', request.id::text,
    request.user_id, clean_reason, jsonb_build_object('age_check_result', before_result),
    jsonb_build_object('age_check_result', after_result, 'decision', decision,
      'proof_route', request.proof_route));
  perform public.answer_age_check_ticket(request.user_id, decision, clean_reason, deleted_on,
    request.is_for_birth_date);
  perform public.notify(request.user_id, 'age_check_decided', null, '{}'::jsonb);
  return jsonb_build_object('outcome', 'ok', 'result', after_result);
end;
$$;

comment on function public.admin_decide_manual_age_check(uuid, text, text, date) is
  'Staff decide a manual age check with a reason, and may correct the date of birth from the document (S1-E2-08b, DIDIT-1b, S1-E2-28).';
revoke execute on function public.admin_decide_manual_age_check(uuid, text, text, date) from public, anon;
grant execute on function public.admin_decide_manual_age_check(uuid, text, text, date) to authenticated;

drop function public.admin_manual_age_checks();
/**
 * The open manual age checks, for staff who handle accounts. Each year of birth shown is logged.
 *
 * @returns one row per check; is_for_birth_date says staff asked for it to correct a date (S1-E2-28)
 * Errors: insufficient_privilege (not_allowed).
 */
create or replace function public.admin_manual_age_checks()
returns TABLE(request_id uuid, handle text, birth_year integer, birth_month integer, age_band public.age_band, age_check_result public.age_check_result, requested_at timestamptz, answer_by date, attempts jsonb, has_proof boolean, proof_expired boolean, is_for_birth_date boolean)
language plpgsql security definer
set search_path = ''
as $$
declare
  request record;
begin
  -- Step 1: owner, admin or moderator, in a staff session (architecture 1.8.3).
  if not public.staff_may('users', 'act') then
    raise exception 'Only staff who handle accounts may see manual age checks.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  -- Step 2: each open request, the ones whose proof ran out first, then the oldest.
  for request in
    select manual_age_checks.id, manual_age_checks.user_id, manual_age_checks.created_at,
      manual_age_checks.proof_deleted_at, manual_age_checks.is_for_birth_date, profiles.handle, profiles.birth_year, profiles.birth_month,
      profiles.age_check_result,
      exists (select 1 from public.age_proof_files
              where age_proof_files.manual_age_check_id = manual_age_checks.id) as holds_proof
    from public.manual_age_checks
    join public.profiles on profiles.id = manual_age_checks.user_id and profiles.deleted_at is null
    where manual_age_checks.status = 'open'
    order by (manual_age_checks.proof_deleted_at is not null) desc, manual_age_checks.created_at
  loop
    -- Seeing the year of birth is a sensitive read, logged per account.
    perform public.log_staff_action('sensitive_read.manual_age_check', 'manual_age_checks',
      request.id::text, request.user_id);
    request_id := request.id;
    handle := request.handle;
    birth_year := request.birth_year;
    birth_month := request.birth_month;
    age_band := public.age_band_from_birth(request.birth_year, request.birth_month, 'pending',
      (now() at time zone 'Europe/Bucharest')::date);
    age_check_result := request.age_check_result;
    requested_at := request.created_at;
    answer_by := public.working_days_after(request.created_at, 5);
    attempts := public.age_check_attempt_history(request.user_id);
    has_proof := request.holds_proof;
    proof_expired := request.proof_deleted_at is not null;
    is_for_birth_date := request.is_for_birth_date;
    return next;
  end loop;
end;
$$;

comment on function public.admin_manual_age_checks() is
  'The open manual age checks for staff, with each year of birth logged as a sensitive read (S1-E2-08b, DIDIT-1b, S1-E2-28).';
revoke execute on function public.admin_manual_age_checks() from public, anon;
grant execute on function public.admin_manual_age_checks() to authenticated;

/**
 * Checks a decision with a date of birth without saving anything. The decision screen asks this
 * before it deletes the document, because staff can't read the date again once it is gone.
 *
 * @param request_id, decision, reason, corrected_birth_date - as admin_decide_manual_age_check()
 * @returns true when the decision can be saved
 * Errors: insufficient_privilege (not_allowed); check_violation (not_open, and those of
 *   check_birth_date_of_proof()).
 */
create or replace function public.admin_check_birth_date_of_proof(
  request_id uuid, decision text, reason text, corrected_birth_date date default null)
returns boolean
language plpgsql stable security definer
set search_path = ''
as $$
declare
  request public.manual_age_checks;
begin
  -- Step 1: the same people who may decide.
  if not public.staff_may('users', 'act') then
    raise exception 'Only staff who handle accounts may decide manual age checks.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  -- Step 2: an open request, and a date that fits it when one is given or needed.
  select * into request from public.manual_age_checks
  where manual_age_checks.id = request_id and manual_age_checks.status = 'open';
  if not found then
    raise exception 'This manual check is already decided.' using errcode = 'check_violation', hint = 'not_open';
  end if;
  if corrected_birth_date is not null or request.is_for_birth_date then
    perform public.check_birth_date_of_proof(request, decision, corrected_birth_date, btrim(coalesce(reason, '')));
  end if;
  return true;
end;
$$;
comment on function public.admin_check_birth_date_of_proof(uuid, text, text, date) is
  'Staff check a decision with a date of birth before the document is deleted; saves nothing (S1-E2-28).';
revoke execute on function public.admin_check_birth_date_of_proof(uuid, text, text, date) from public, anon;
grant execute on function public.admin_check_birth_date_of_proof(uuid, text, text, date) to authenticated;

/* ---------- 7. An appeal opens the story again ---------- */

/**
 * Opens a story again that the site closed because its writer seemed to be under 18 (S1-E10-17),
 * with the visibility it had. A chapter needs nothing: it opens by itself with the right age.
 *
 * @param statement - the statement of reasons the appeal is about
 * Errors: check_violation (still_under_18) while the account's date of birth says under 18, so staff
 *   correct the date before they decide the appeal.
 * Called by: undo_decision_for_appeal().
 */
create or replace function public.reopen_adult_story_of(statement public.statements_of_reasons)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  earlier_visibility text;
begin
  -- Step 1: the record of the closing, written in the same transaction as the statement.
  select audit_log.before_values ->> 'visibility' into earlier_visibility from public.audit_log
  where audit_log.action in ('story.adult_closed_under_18', 'chapter.adult_closed_under_18')
    and audit_log.target_user_id = statement.user_id and audit_log.created_at = statement.created_at
    and (audit_log.target_id = statement.story_id::text or statement.item_type = 'chapter')
  limit 1;
  if not found then
    return;
  end if;
  -- Step 2: the rule itself has no exception (Robert, 22 Dec 2026), so the date comes first.
  if public.writer_is_known_under_18(statement.user_id) then
    raise exception 'The account still says under 18. Correct the date of birth first.'
      using errcode = 'check_violation', hint = 'still_under_18';
  end if;
  -- Step 3: the story as it was, unless the writer or staff changed it since.
  if statement.item_type = 'story' then
    update public.stories set visibility = earlier_visibility::public.story_visibility
    where stories.id = statement.story_id and stories.visibility = 'private' and stories.deleted_at is null;
  end if;
end;
$$;
comment on function public.reopen_adult_story_of(public.statements_of_reasons) is
  'Internal: a won appeal opens a story the site closed because of a wrong date of birth (S1-E2-28; S1-E10-17).';
revoke execute on function public.reopen_adult_story_of(public.statements_of_reasons) from public, anon, authenticated;

/**
 * Undoes the decision an appeal overturned: items, sanctions, pictures, contest entries, story
 * restrictions and, since S1-E2-28, a story closed because of a wrong date of birth.
 *
 * @param statement - the statement of reasons the appeal is about
 * @param appeal_reference - the appeal's reference, for the reasons in the audit log
 * Called by: admin_decide_appeal().
 */
create or replace function public.undo_decision_for_appeal(statement public.statements_of_reasons, appeal_reference text)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  reason_given text := format('Appeal %s overturned the decision.', appeal_reference);
  item_id uuid;
  sanction_id uuid;
  picture public.picture_checks;
begin
  -- Step 1: the items the case hid or removed come back.
  for item_id in
    select moderated_items.id from public.moderated_items
    where moderated_items.case_id = statement.case_id and moderated_items.restored_at is null
  loop
    perform public.admin_restore_item(item_id, reason_given);
  end loop;
  -- Step 2: the case's sanctions, or the statement's own sanction, are lifted.
  for sanction_id in
    select sanctions.id from public.sanctions
    where (sanctions.case_id = statement.case_id or sanctions.id = statement.sanction_id)
      and sanctions.lifted_at is null
  loop
    perform public.admin_lift_sanction(sanction_id, reason_given);
  end loop;
  -- Step 3: a removed picture is approved and shows again (S1-E10-05).
  update public.picture_checks set status = 'approved'
  where picture_checks.case_id = statement.case_id and picture_checks.status = 'removed'
  returning * into picture;
  if picture.id is not null then
    perform public.show_passed_avatar(picture);
  end if;
  -- Step 4: a disqualified contest entry is valid again (S1-E11-15).
  update public.contest_entries
  set status = 'valid', disqualified_at = null, disqualified_by_user_id = null
  where contest_entries.statement_id = statement.id and contest_entries.status = 'disqualified';
  -- Step 5: a story the case restricted shows in lists again (QA-9). A story has at most one live
  -- restriction, so the story's live one is the case's.
  if statement.action = 'restrict' then
    update public.story_restrictions
    set lifted_at = now(), lifted_by_user_id = (select auth.uid())
    where story_restrictions.story_id = (select cases.item_id from public.cases
                                         where cases.id = statement.case_id and cases.item_type = 'story')
      and story_restrictions.lifted_at is null;
  end if;
  -- Step 6: a story the site closed because the date of birth was wrong opens as it was (S1-E2-28).
  if statement.automated_decision and statement.ground_key = 'rating_rules' then
    perform public.reopen_adult_story_of(statement);
  end if;
end;
$$;
