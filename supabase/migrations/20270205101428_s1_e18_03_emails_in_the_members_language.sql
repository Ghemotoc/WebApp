-- Emails, messages and decisions reach a person in the language they use on the site (S1-E18-03; Robert,
-- 23 Dec 2026, 06:45 UTC: ten languages; Laura, LEGAL, 23 Dec 2026: decisions, a parent's or guardian's
-- consent, the age check, data requests and account deletion in the member's language).
--
-- Until now the database turned every language except Romanian into English before it stored a ticket or a
-- decision, so a translation could never be used. Now it keeps the person's own language. Our server and
-- the functions below use that language's words when they exist, and English when they don't, never
-- Romanian. Nothing changes for anyone today: only English and Romanian are open.
--
-- It also fixes a fault members have now. Supabase Auth's own emails (a new password, a log-in link, a
-- changed email address) take the language given at sign-up, so a member who changed the language in
-- Settings still got them in the old one. A trigger now keeps the two the same.
--
-- Where a language's words go when it is ready: src/locales/<code>/ for the emails (server/email-texts.ts),
-- and the settings and canned replies named below for what the database writes itself.


/* ---------- 1. The person's own language ---------- */

/**
 * written_language_for: the language to write to a person in: their own when it is one of the site's
 * languages, else English (S1-E18-03; before it, Swedish and the rest were turned into English here).
 * Whoever writes the words falls back to English while that language has none (words_in_language()).
 * Input: a language code, or null. Returns: a language code, never null.
 */
create or replace function public.written_language_for(code text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case when public.is_interface_language(code) then code else 'en' end;
$$;
comment on function public.written_language_for(text) is
  'The language to write to a person in: their own when the site knows it, else English (MARKETS-2a, S1-E18-03).';

alter table public.support_tickets drop constraint support_tickets_language_is_known,
  add constraint support_tickets_language_is_known check (public.is_interface_language(language));
alter table public.public_notices drop constraint public_notices_language_is_known,
  add constraint public_notices_language_is_known check (public.is_interface_language(language));
alter table public.statements_of_reasons drop constraint statements_of_reasons_language_is_known,
  add constraint statements_of_reasons_language_is_known check (public.is_interface_language(language));

/**
 * words_in_language: one language's words out of a text kept per language, or the English ones.
 * Inputs: { en: …, ro: …, sv: … } and the language wanted. Returns: that language's value. Internal.
 */
create function public.words_in_language(texts jsonb, wanted_language text)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select coalesce(texts -> wanted_language, texts -> 'en');
$$;
revoke execute on function public.words_in_language(jsonb, text) from public, anon, authenticated;
comment on function public.words_in_language(jsonb, text) is
  'Internal: a text''s words in one language, or in English while it has none (S1-E18-03).';


/* ---------- 2. Auth's emails follow the language in Settings ---------- */

/**
 * keep_auth_email_language: copies a member's language to their log-in record, where Supabase Auth's emails
 * take it from (server/send-email.ts). Trigger function on profiles; it changes nothing else.
 */
create function public.keep_auth_email_language()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update auth.users
  set raw_user_meta_data = coalesce(users.raw_user_meta_data, '{}'::jsonb) || jsonb_build_object('locale', new.locale)
  where users.id = new.id and users.raw_user_meta_data ->> 'locale' is distinct from new.locale;
  return null;
end;
$$;
revoke execute on function public.keep_auth_email_language() from public, anon, authenticated;
comment on function public.keep_auth_email_language() is
  'Trigger: Supabase Auth''s emails use the language the member chose in Settings (S1-E18-03).';
create trigger profiles_keep_auth_email_language
  after update of locale on public.profiles
  for each row when (new.locale is distinct from old.locale and new.deleted_at is null)
  execute function public.keep_auth_email_language();

-- The members who changed their language before today.
update auth.users
set raw_user_meta_data = coalesce(users.raw_user_meta_data, '{}'::jsonb) || jsonb_build_object('locale', profiles.locale)
from public.profiles
where profiles.id = users.id and profiles.deleted_at is null
  and users.raw_user_meta_data ->> 'locale' is distinct from profiles.locale;


/* ---------- 3. The words the database writes itself ---------- */

insert into public.settings (key, value, is_public, description) values
  ('contact_topic_subjects', jsonb_build_object(
    'en', jsonb_build_object('question', 'Question', 'account', 'Account problem', 'data_request', 'Data request',
      'bug_report', 'Bug report', 'other', 'Other'),
    'ro', jsonb_build_object('question', 'Întrebare', 'account', 'Problemă cu contul', 'data_request',
      'Cerere privind datele', 'bug_report', 'Raport de eroare', 'other', 'Altceva')), false,
   'The subject of a Contact us ticket by topic, per language (S1-E11-13, S1-E18-03).'),
  ('adult_work_closed_words', jsonb_build_object(
    'en', jsonb_build_object(
      'chapter', 'Only you can see this chapter now. It is rated 18+ (Adult), and only members of 18 and over can publish Adult chapters (Terms, Ratings). The site did this automatically, from the date of birth or the age check on the account. Nothing was deleted. To share the chapter again, change what makes it Adult and then its rating. If this is wrong, you can appeal for six months.',
      'story', 'Only you can see this story now. It is rated 18+ (Adult), and only members of 18 and over can publish Adult stories (Terms, Ratings). The site did this automatically, from the date of birth or the age check on the account. Nothing was deleted. To share the story again, change what makes it Adult and then its rating. If this is wrong, you can appeal for six months.'),
    'ro', jsonb_build_object(
      'chapter', 'Doar tu mai vezi capitolul acesta. E clasificat 18+ (Adulți), iar astfel de capitole pot publica doar membrii de la 18 ani în sus (Termeni, Clasificări). Site-ul a făcut asta automat, după data nașterii sau verificarea vârstei din cont. Nu s-a șters nimic. Ca să-l distribui din nou, schimbă ce îl face pentru Adulți, apoi clasificarea. Dacă e o greșeală, poți contesta timp de șase luni.',
      'story', 'Doar tu mai vezi povestea aceasta. E clasificată 18+ (Adulți), iar astfel de povești pot publica doar membrii de la 18 ani în sus (Termeni, Clasificări). Site-ul a făcut asta automat, după data nașterii sau verificarea vârstei din cont. Nu s-a șters nimic. Ca s-o distribui din nou, schimbă ce o face pentru Adulți, apoi clasificarea. Dacă e o greșeală, poți contesta timp de șase luni.')), false,
   'The statement a writer under 18 gets when the site closes their Adult work, per language (ADULT-18b, S1-E18-03). Laura (LEGAL) approves a change.');

alter table public.support_canned_replies add column other_languages jsonb not null default '{}'::jsonb,
  add constraint support_canned_replies_other_languages_known check (public.other_names_are_valid(other_languages, 4000));
comment on column public.support_canned_replies.other_languages is
  'The words in the languages besides English and Romanian, by language code, for the answers the site sends by itself. Emptied when the English words change (S1-E18-03).';

/**
 * canned_reply_body: a canned reply's words in one language, or in English while it has none.
 * Inputs: the reply and the language. Returns: the words, with their placeholders. Internal.
 */
create function public.canned_reply_body(reply public.support_canned_replies, wanted_language text)
returns text
language sql
immutable
set search_path = ''
as $$
  select public.words_in_language(
    reply.other_languages || jsonb_build_object('en', reply.body_en, 'ro', reply.body_ro), wanted_language) #>> '{}';
$$;
revoke execute on function public.canned_reply_body(public.support_canned_replies, text) from public, anon, authenticated;
comment on function public.canned_reply_body(public.support_canned_replies, text) is
  'Internal: a canned reply''s words in a language, or in English while it has none (S1-E18-03).';


/**
 * contact_topic_subject: a Contact us ticket's subject from its topic, in the sender's language, or in
 * English while that language has no words yet (S1-E11-13, S1-E18-03). The words are a setting, so a
 * language adds its own without a new function.
 * Inputs: the topic and the language. Returns: the subject. Internal; submit_contact_ticket() calls it.
 */
create or replace function public.contact_topic_subject(topic text, language text)
returns text
language sql
stable
set search_path = ''
as $$
  select coalesce(words.own ->> topic, words.own ->> 'other')
  from (select public.words_in_language(public.setting_value('contact_topic_subjects'), language) as own) as words;
$$;

/**
 * adult_work_closed_words: the words of the statement about Adult work closed under 18 (ADULT-18b), in the
 * writer's language, or in English while that language has no words yet (S1-E18-03).
 * Inputs: the language, and true for a chapter. Returns: the words. Internal.
 */
create or replace function public.adult_work_closed_words(language text, is_chapter boolean)
returns text
language sql
stable
set search_path = ''
as $$
  select public.words_in_language(public.setting_value('adult_work_closed_words'), language)
    ->> case when is_chapter then 'chapter' else 'story' end;
$$;

/**
 * open_age_proof_ticket: opens the manual age check and its ticket, with the automatic message in the member's
 * language (DIDIT-1, S1-E2-28); S1-E18-03: in English while that language has no words yet.
 * Inputs: the member, and true for a wrong date of birth. Returns: nothing. Internal.
 */
create or replace function public.open_age_proof_ticket(person_id uuid, is_for_birth_date boolean default false) returns void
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
  subject_text := coalesce(public.words_in_language(public.setting_value(case when is_for_birth_date
    then 'birth_date_ticket_subject' else 'age_check_proof_ticket_subject' end), ticket_language) #>> '{}',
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
      replace(public.canned_reply_body(reply, ticket_language), '{{name}}',
        (select coalesce(nullif(btrim(profiles.pen_name), ''), '@' || profiles.handle)
         from public.profiles where profiles.id = person_id)), 'in_app', true);
  end if;
end;
$$;

/**
 * answer_age_check_ticket: writes staff's answer about proof of age on the member's ticket, in the ticket's
 * language (DIDIT-1b, S1-E2-28); S1-E18-03: in English while that language has no words yet.
 * Inputs: the member, the decision, the reason, the day the file was deleted, and true for a wrong date of birth.
 * Returns: nothing. Internal.
 */
create or replace function public.answer_age_check_ticket(person_id uuid, decision text, reason text, deleted_on timestamp with time zone, is_for_birth_date boolean default false) returns void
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
    body := public.canned_reply_body(reply, ticket.language);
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

/**
 * admin_save_canned_reply: support staff add or change a canned reply (S1-E11-13); logged. S1-E18-03: new
 * English words drop the other languages' words, so nobody gets the old answer in their own language.
 * Inputs: the reply (null for a new one), its title and its words. Returns: its ID.
 * Errors: 42501 for anyone else; P0002 when there is no such reply.
 */
create or replace function public.admin_save_canned_reply(reply_id uuid, title text, body_ro text, body_en text) returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  before_row public.support_canned_replies;
  saved public.support_canned_replies;
begin
  -- Step 1: support staff only.
  if not public.staff_may('support_tickets', 'act') then
    raise exception 'Only support staff can change canned replies.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: a new reply, or the change to one that exists.
  if reply_id is null then
    insert into public.support_canned_replies (title, body_ro, body_en, updated_by_user_id)
    values (btrim(title), btrim(body_ro), btrim(body_en), (select auth.uid()))
    returning * into saved;
  else
    select * into before_row from public.support_canned_replies
    where support_canned_replies.id = reply_id and deleted_at is null for update;
    if before_row.id is null then
      raise exception 'There is no such canned reply.' using errcode = 'no_data_found';
    end if;
    update public.support_canned_replies set title = btrim(admin_save_canned_reply.title),
      body_ro = btrim(admin_save_canned_reply.body_ro), body_en = btrim(admin_save_canned_reply.body_en),
      other_languages = case when support_canned_replies.body_en = btrim(admin_save_canned_reply.body_en)
        then support_canned_replies.other_languages else '{}'::jsonb end,
      updated_by_user_id = (select auth.uid())
    where id = reply_id returning * into saved;
  end if;
  -- Step 3: the audit log keeps what changed.
  perform public.log_staff_action('support_canned_reply.saved', 'support_canned_replies', saved.id::text, null, null,
    case when before_row.id is null then null
         else jsonb_build_object('title', before_row.title, 'body_ro', before_row.body_ro, 'body_en', before_row.body_en) end,
    jsonb_build_object('title', saved.title, 'body_ro', saved.body_ro, 'body_en', saved.body_en));
  return saved.id;
end;
$$;

/**
 * admin_age_closing: the reasons for closing an account about its age, with the message in the member's
 * language (S1-E2-32); S1-E18-03: in English while that language has no words yet.
 * Input: the member. Returns: { language, reasons }, or null while the switch is off. Errors: 42501.
 */
create or replace function public.admin_age_closing(target_user_id uuid) returns jsonb
language plpgsql stable security definer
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
        'message', public.words_in_language(public.setting_value('age_closing_messages') -> reasons.reason,
          member_language) #>> '{}',
        'problem', public.age_closing_problem(target_user_id, reasons.reason)) order by reasons.position)
    from unnest(array['proof_missing', 'date_false', 'below_joining_age', 'parent_missing'])
      with ordinality as reasons(reason, position)));
end;
$$;

/**
 * abuse_image_reversal_text: the message about a reversed picture decision, in the member's language
 * (S1-E10-29); S1-E18-03: in English while that language has no words yet.
 * Input: the reversal. Returns: the message. Internal.
 */
create or replace function public.abuse_image_reversal_text(reversal public.abuse_image_reversals) returns text
language sql stable security definer
set search_path = ''
as $$
  with words as (
    select public.words_in_language(texts.value, public.written_language_for(profiles.locale)) as own
    from public.profiles, public.settings as texts
    where profiles.id = reversal.user_id and texts.key = 'abuse_image_reversal_texts')
  select concat_ws(E'\n\n',
    words.own ->> reversal.outcome,
    case when reversal.outcome = 'not_abuse_image'
      then words.own ->> case when reversal.picture_returned then 'picture_returned' else 'picture_gone' end end,
    words.own ->> case when reversal.account_opened then 'account_opened'
      when not reversal.account_opened then 'account_stays_closed' end,
    case when reversal.outcome = 'other_uploader' then words.own ->> 'change_password' end)
  from words;
$$;

/**
 * tell_member_about_reversal: tells the member about a reversed picture decision, in the answer to their
 * appeal or in a message of its own (S1-E10-29); S1-E18-03: the subject in the member's language too.
 * Input: the reversal. Returns: nothing. Internal.
 */
create or replace function public.tell_member_about_reversal(reversal public.abuse_image_reversals) returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  member_text text := public.abuse_image_reversal_text(reversal);
  member_subject text;
  new_thread_id uuid;
begin
  delete from public.abuse_image_notices where case_id = reversal.case_id and sent_at is null;
  if public.answer_reversed_appeals(reversal, member_text) > 0 then
    return;
  end if;
  select public.words_in_language(texts.value, public.written_language_for(profiles.locale)) ->> 'subject'
    into member_subject
    from public.profiles, public.settings as texts
    where profiles.id = reversal.user_id and texts.key = 'abuse_image_reversal_texts';
  insert into public.moderator_mail_threads (reference, user_id, subject, status, statement_id)
  values ('M-' || lpad(nextval('public.moderator_mail_reference_seq')::text, 6, '0'), reversal.user_id,
    member_subject, 'waiting', (select statements_of_reasons.id from public.statements_of_reasons
      where statements_of_reasons.case_id = reversal.case_id
      order by statements_of_reasons.issued_at desc limit 1))
  returning id into new_thread_id;
  insert into public.moderator_mail_messages (thread_id, user_id, body, from_team)
  values (new_thread_id, (select auth.uid()), member_text, true);
  perform public.notify(reversal.user_id, 'moderator_mail_reply', null,
    jsonb_build_object('mail_thread_id', new_thread_id));
end;
$$;

/**
 * write_contest_certificate: writes a contest's certificate, with the programme's name in the writer's
 * language (S1-E11-15); S1-E18-03: every language except Romanian gets the English name.
 * Inputs: the contest and the entry. Returns: the certificate's ID, or null when nothing changed. Internal.
 */
create or replace function public.write_contest_certificate(contest public.contests, entry public.contest_entries) returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  wanted_result public.certificate_result := coalesce(entry.award, 'participant')::public.certificate_result;
  programme text;
  written_id uuid;
begin
  -- Step 1: the programme's name in the writer's own language, for the public check page.
  select case when profiles.locale = 'ro' then contest.name_ro else contest.name_en end into programme
  from public.profiles where profiles.id = entry.user_id;
  -- Step 2: one certificate per writer and contest; a second run only changes the result.
  insert into public.certificates (user_id, contest_id, programme_name, result, code)
  values (entry.user_id, contest.id, left(coalesce(programme, contest.name_ro), 120), wanted_result,
    public.new_certificate_code())
  on conflict (user_id, contest_id) where contest_id is not null do update
    set result = excluded.result, signed_at = now()
    where certificates.revoked_at is null and certificates.result is distinct from excluded.result
  returning certificates.id into written_id;
  return written_id;
end;
$$;

/**
 * create_profile_from_sign_up: makes the profile of a new account from what the sign-up form sent.
 * S1-E18-03 changes one word: an account whose language isn't known, such as one made with Google, starts
 * in English, the site's default (Robert, 17 Dec 2026, LANG-1), and no longer in Romanian.
 * Inputs: the account and the form's answers. Returns: nothing. Internal; handle_new_user() calls it.
 */
create or replace function public.create_profile_from_sign_up(new_user_id uuid, sign_up_data jsonb) returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  chosen_locale text := sign_up_data ->> 'locale';
  place jsonb := public.sign_up_country(sign_up_data);
  birth record;
  country text;
  region text;
  chosen_handle text;
  outcome text;
  waits_for_market boolean := false;
  invite_skips_market boolean := false;
begin
  -- Step 0: a staff address never becomes a member account (Robert, 1 Dec 2026; S1-E2-07c).
  if public.is_staff_email((select users.email from auth.users where users.id = new_user_id)) then
    raise exception 'Sign-up refused by the staff rules: staff sign in on the staff site.'
      using errcode = 'check_violation';
  end if;

  -- Step 1: the date of birth (DOB-1; the year and month while its rules are off) and the
  -- product's own age rules (S1-E2-02).
  select * into birth from public.sign_up_age(sign_up_data);

  -- Step 2: the country: the person's own answer, else the connection's (S1-E2-10), and its rules.
  -- DOB-1 (Robert, 10 Dec 2026): sign-up from the UK, Australia and Brazil waits for the age check.
  -- INVITE-MARKET (Robert, 26 Nov 2026): a working invite lets the person in from a country that
  -- isn't open yet; the country's own age rule still applies. Otherwise (MARKETS-2b) a closed or
  -- unknown market waits on the list while it is on.
  country := coalesce(place ->> 'country', public.verified_signup_country(sign_up_data ->> 'signup_context'));
  -- REGION-1: the province or state of the connection, so a region's own ages apply (Quebec,
  -- Florida); 'ZZ', the strictest ages of the country, when it can't be read there.
  region := coalesce(nullif(place ->> 'region', ''),
    public.sign_up_region(country, sign_up_data ->> 'signup_region'));
  if public.is_age_check_country_closed(country) then
    raise exception 'Sign-up refused by the market rules: age_check_country_closed.'
      using errcode = 'check_violation';
  end if;
  outcome := public.sign_up_market_outcome_for_age(country, birth.age, region);
  if outcome = 'market_closed' and public.invite_opens_closed_market(sign_up_data ->> 'invite_code') then
    invite_skips_market := true;
    outcome := public.closed_market_age_outcome_for_age(country, birth.age, region);
  end if;
  if outcome = 'market_closed' and public.is_feature_enabled('waitlist') then
    waits_for_market := true;
  elsif outcome <> 'ok' then
    raise exception 'Sign-up refused by the market rules: %.', outcome using errcode = 'check_violation';
  end if;

  -- Step 3: the username (S1-E2-04).
  chosen_handle := public.sign_up_handle(sign_up_data);

  -- Step 4: the profile, with the date (or year) of birth, the form's language, the country (and
  -- region) and the username.
  insert into public.profiles (id, birth_date, birth_year, birth_month, locale, country_code,
    legal_region_code, country_chosen_at, handle)
  values (
    new_user_id,
    birth.birth_date,
    birth.birth_year,
    birth.birth_month,
    -- MARKETS-2a: any open interface language (sv, da, nb once staff open them), else Romanian.
    case when public.is_open_interface_language(chosen_locale) then chosen_locale else 'en' end,
    country,
    region,
    case when place ->> 'country' is not null then now() end,
    chosen_handle
  );

  -- Step 5: the waiting list (WAITLIST-1), else the invite while sign-up is by invitation only
  -- (S1-E11-17), after the profile so the invite's audit row can name the new account. A class
  -- link counts too, and joins the class (IDEAS-3c). INVITE-MARKET: a working invite that let the
  -- person in from a closed market is always used, so it takes one of its places. OPEN-SIGNUP
  -- (Robert, 2 Dec 2026): with sign-up open, a working code from a link is still used (it joins
  -- a class, and an invite link earns 24 months of Pro), and a code that no longer works is
  -- ignored, because nobody needs one to join.
  if waits_for_market then
    perform public.join_waitlist_at_sign_up(new_user_id, sign_up_data - 'invite_code');
  elsif public.is_feature_enabled('waitlist') then
    perform public.join_waitlist_at_sign_up(new_user_id, sign_up_data);
  elsif public.is_feature_enabled('invite_only') or invite_skips_market then
    perform public.use_sign_up_invite(sign_up_data ->> 'invite_code', new_user_id);
  else
    perform public.use_sign_up_invite_if_working(sign_up_data ->> 'invite_code', new_user_id);
  end if;

  -- Step 5b: Pro for the first members (OPEN-SIGNUP; Robert, 2 Dec 2026): 24 months after an
  -- invite link, else 12 months for anyone who joins by 31 Dec 2026.
  perform public.grant_sign_up_pro(new_user_id);

  -- Step 6: which terms and privacy notice the person accepted, and when (Q15).
  perform public.record_sign_up_consent(new_user_id, 'terms', sign_up_data ->> 'accepted_terms_version_id');
  perform public.record_sign_up_consent(new_user_id, 'privacy', sign_up_data ->> 'accepted_privacy_version_id');

  -- Step 7: the scrambled IP, and a moderator's case if it matches an account banned in the
  -- last 30 days (part f2). Never a refusal: schools share addresses, so a person decides.
  perform public.record_sign_up_ips(new_user_id, sign_up_data ->> 'signup_ip');

  -- Step 8: the region token leaves the login's sign-up data (GDPR art. 5(1)(c)): a province or
  -- state without its own ages is never kept (REGION-1). auth_users_drop_sign_up_sketch cleans
  -- the copy Supabase Auth writes back.
  update auth.users set raw_user_meta_data = users.raw_user_meta_data - 'signup_region'
  where users.id = new_user_id and users.raw_user_meta_data ? 'signup_region';
end;
$$;
