-- S1-E10-19, FORM-LIMIT-1: a limit on how often the Contact us form and the public report form can
-- be sent (Robert's night plan of 23 Dec 2026; the check points come from the security review).
--
-- Why: both forms send a receipt to whatever email address is typed. Without a limit, a script could
-- fill a stranger's inbox through us. DSA art. 16 asks that anyone can always report illegal
-- content, so a report is never refused here: past the limit it is saved and only the receipt to
-- the typed address stops. A removal order (Regulation (EU) 2021/784) is saved and the person on call
-- alerted whatever the count says.
--
-- What it adds:
--   settings                  four numbers: an hour's and a day's limit per address and per sender
--   public_form_sends         one row per message that counted: which form, when, two hashes
--   public_form_inbox()       one spelling for every way to write the same inbox
--   public_form_address_key() the keyed hash of an address
--   take_public_form_send()   says whether one more may leave, and counts it
--   purge_public_form_sends() the nightly clean-up (pg_cron)
-- What it changes:
--   submit_contact_ticket()   refuses with 54000 past the limit, before anything is saved
--   submit_public_notice()    also answers receipt_allowed; the notice itself is always saved
--
-- There is no total for all visitors together: a total would let one script close the forms for
-- everyone.
-- Who calls it: server/contact.ts and server/notice.ts, through the two functions they already call.
-- Personal data: two keyed hashes and a time, gone within two days (docs/retention.md). Never the
-- address or the IP address (CLAUDE.md rule 12).

/* ---------- 1. Settings (proposals; staff change them in Settings, under Abuse) ---------- */

insert into public.settings (key, value, is_public, description) values
  ('public_form_hourly_limit_address', '5'::jsonb, false,
   'Messages an hour one email address may get a receipt for, on each public form (S1-E10-19).'),
  ('public_form_daily_limit_address', '10'::jsonb, false,
   'Messages in 24 hours one email address may get a receipt for, on each public form (S1-E10-19).'),
  ('public_form_hourly_limit_sender', '20'::jsonb, false,
   'Messages an hour from one connection, on each public form; a school shares one connection (S1-E10-19).'),
  ('public_form_daily_limit_sender', '60'::jsonb, false,
   'Messages in 24 hours from one connection, on each public form (S1-E10-19).');

/* ---------- 2. The table ---------- */

create table public.public_form_sends (
  id uuid primary key default gen_random_uuid(),
  -- Which form: Contact us or the public report form. Each has its own count.
  form_name text not null,
  -- HMAC-SHA256 of the typed address, under the form's own secret; never the address.
  address_key text not null,
  -- The connection's scrambled value from server/form-sender.ts; empty when the server has none.
  sender_key text,
  created_at timestamptz not null default now(),
  constraint public_form_sends_form_known check (form_name in ('contact', 'report')),
  constraint public_form_sends_address_shape check (address_key ~ '^[0-9a-f]{64}$'),
  constraint public_form_sends_sender_shape check (sender_key ~ '^[0-9a-f]{64}$')
);

-- No user_id on purpose: a visitor has no account, and the row must not say whose address it is.
comment on table public.public_form_sends is
  'kind: platform
One row per message that counted towards the public forms'' limit: the form, the time and two keyed hashes, never an address or an IP address; removed within two days (S1-E10-19).';

create index public_form_sends_address_idx on public.public_form_sends (form_name, address_key, created_at);
create index public_form_sends_sender_idx on public.public_form_sends (form_name, sender_key, created_at);
create index public_form_sends_created_idx on public.public_form_sends (created_at);

alter table public.public_form_sends enable row level security;

/**
 * Policy public_form_sends_select_service: only the service role reads the rows.
 * Why: nobody needs to see them, staff included; the functions below do the counting. Visitors and
 * members have no policy and no table privilege, so the Data API refuses them outright.
 */
create policy public_form_sends_select_service
  on public.public_form_sends
  for select
  to service_role
  using (true);

comment on policy public_form_sends_select_service on public.public_form_sends is
  'Allows only the service role to read the counts; visitors, members and staff have no access (S1-E10-19).';

revoke all on public.public_form_sends from anon, authenticated;
grant select on public.public_form_sends to service_role;  -- public_form_sends_select_service

/* ---------- 3. Counting ---------- */

/**
 * public_form_inbox: the inbox an address reaches, so its spellings count as one.
 * Input: email as typed. Returns: the address in lower case, without "+anything" before the "@". For
 *   Gmail also without the dots, because Gmail ignores them, and with its second name written as
 *   gmail.com. Only for counting: the receipt goes to the address as typed.
 * Called by public_form_address_key().
 */
create function public.public_form_inbox(email text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
      when parts.domain in ('gmail.com', 'googlemail.com')
        then replace(parts.name, '.', '') || '@gmail.com'
      else parts.name || '@' || parts.domain
    end
  from (
    select split_part(split_part(lower(btrim(email)), '@', 1), '+', 1) as name,
           split_part(lower(btrim(email)), '@', 2) as domain
  ) as parts;
$$;

comment on function public.public_form_inbox(text) is
  'Internal: one spelling for every way to write the same inbox, only for counting (S1-E10-19).';
revoke execute on function public.public_form_inbox(text) from public, anon, authenticated;

/**
 * public_form_address_key: the value an address is counted under.
 * Inputs: form_name ('contact' or 'report'); email as typed.
 * Returns: HMAC-SHA256 in hex of the address's inbox (public_form_inbox()), under the secret
 *   that already signs that form (Vault). Null when the secret isn't set, but then the form's
 *   signature check has already refused the message.
 * Why keyed: a plain hash of an address can be guessed by trying addresses; this one can't.
 */
create function public.public_form_address_key(form_name text, email text)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select encode(extensions.hmac('form-address:' || public.public_form_inbox(email), secrets.decrypted_secret, 'sha256'), 'hex')
  from vault.decrypted_secrets as secrets
  where secrets.name = case form_name when 'contact' then 'support_ticket_secret' else 'public_notice_secret' end
    and secrets.decrypted_secret <> '';
$$;

comment on function public.public_form_address_key(text, text) is
  'Internal: the keyed hash a public form counts an address under, never the address (S1-E10-19).';
revoke execute on function public.public_form_address_key(text, text) from public, anon, authenticated;

/**
 * take_public_form_send: may one more message from this form send its receipt? Counts it if so.
 * Inputs: form_name ('contact' or 'report'); email, the address the receipt would go to; sender_key,
 *   the connection's scrambled value from our server's signed payload, or null when it has none
 *   (then only the address counts).
 * Returns: true and one new row when both are under their limits; false, with nothing recorded, when
 *   either is full. So the form opens again by itself as the older rows leave the window.
 * Where it fits: called only by submit_contact_ticket() and submit_public_notice(), after they
 *   checked the signature, so a caller can't choose these values.
 */
create function public.take_public_form_send(form_name text, email text, sender_key text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  this_address text := public.public_form_address_key(take_public_form_send.form_name, email);
  -- A value of the wrong shape counts as none: the address limit still holds.
  this_sender text := substring(take_public_form_send.sender_key from '^[0-9a-f]{64}$');
  last_hour timestamptz := now() - interval '1 hour';
  address_hour integer;
  address_day integer;
  sender_hour integer;
  sender_day integer;
begin
  -- Step 1: one message at a time per address and per connection, so two at the same moment can't
  -- both read the count before either is written. Everyone locks the address first, then the
  -- connection, so two messages never wait for each other. The locks go when the message is saved.
  perform pg_advisory_xact_lock(hashtextextended('form-address:' || form_name || this_address, 0));
  if this_sender is not null then
    perform pg_advisory_xact_lock(hashtextextended('form-sender:' || form_name || this_sender, 0));
  end if;
  -- Step 2: what this address got in the last hour and the last 24 hours.
  select count(*) filter (where sends.created_at > last_hour), count(*) into address_hour, address_day
  from public.public_form_sends as sends
  where sends.form_name = take_public_form_send.form_name and sends.address_key = this_address
    and sends.created_at > now() - interval '24 hours';
  -- Step 3: the same for the connection; without one nothing matches and the counts are 0.
  select count(*) filter (where sends.created_at > last_hour), count(*) into sender_hour, sender_day
  from public.public_form_sends as sends
  where sends.form_name = take_public_form_send.form_name and sends.sender_key = this_sender
    and sends.created_at > now() - interval '24 hours';
  -- Step 4: any full count says no.
  if address_hour >= public.keep_setting('public_form_hourly_limit_address', 5)
    or address_day >= public.keep_setting('public_form_daily_limit_address', 10)
    or sender_hour >= public.keep_setting('public_form_hourly_limit_sender', 20)
    or sender_day >= public.keep_setting('public_form_daily_limit_sender', 60) then
    return false;
  end if;
  -- Step 5: count this one.
  insert into public.public_form_sends (form_name, address_key, sender_key)
  values (take_public_form_send.form_name, this_address, this_sender);
  return true;
end;
$$;

comment on function public.take_public_form_send(text, text, text) is
  'Internal: counts one message from a public form and says whether its receipt may leave (S1-E10-19).';
revoke execute on function public.take_public_form_send(text, text, text) from public, anon, authenticated;

/* ---------- 4. Contact us ---------- */

/**
 * submit_contact_ticket: saves a Contact us message or a bug report as a support ticket.
 * Changed by S1-E10-19: step 2b counts the message and refuses it past the limit with
 *   program_limit_exceeded (54000), which server/contact.ts turns into a 429 and no email. The rest
 *   is as S1-E11-13 and TRIAL-1 left it.
 * Inputs: payload, the fields our server signed; signature. Returns: the ticket's number.
 */
create or replace function public.submit_contact_ticket(payload text, signature text) returns bigint
language plpgsql security definer
set search_path = ''
as $$
declare
  fields jsonb;
  sender_email text;
  sender_language text;
  sender_account_id uuid;
  new_ticket public.support_tickets;
begin
  -- Step 1: only a fresh payload our server signed.
  if not public.support_payload_is_signed(payload, signature) then
    raise exception 'This message didn''t come through the form.' using errcode = 'insufficient_privilege';
  end if;
  fields := payload::jsonb;
  if (fields ->> 'sentAt')::timestamptz < now() - interval '15 minutes' then
    raise exception 'This message is too old to save.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: who wrote, and in which language (MARKETS-2a: sv, da, nb read in English).
  sender_email := btrim(fields ->> 'email');
  -- Step 2b (FORM-LIMIT-1): past the limit nothing is saved, so our server sends no email either.
  if not public.take_public_form_send('contact', sender_email, fields ->> 'senderKey') then
    raise exception 'Too many messages in a short time.' using errcode = 'program_limit_exceeded';
  end if;
  sender_language := public.written_language_for(fields ->> 'language');
  sender_account_id := public.account_for_email(sender_email);
  -- Step 3: the ticket, its first message and the first history line.
  insert into public.support_tickets (requester_user_id, requester_email, language, subject, channel, category)
  values (sender_account_id, sender_email, sender_language,
    public.contact_topic_subject(fields ->> 'topic', sender_language), 'contact_form',
    -- TRIAL-1: a bug report goes under Bug, so staff can filter the trial's reports.
    case fields ->> 'topic'
      when 'account' then 'account'::public.support_ticket_category
      when 'bug_report' then 'bug'::public.support_ticket_category
      else 'other'::public.support_ticket_category end)
  returning * into new_ticket;
  insert into public.support_ticket_messages (ticket_id, kind, author_user_id, body, channel)
  values (new_ticket.id, 'from_requester', sender_account_id, public.clean_mail_text(fields ->> 'message', 4000), 'contact_form');
  perform public.record_support_event(new_ticket.id, 'created', null,
    jsonb_build_object('channel', 'contact_form', 'topic', fields ->> 'topic'));
  return new_ticket.number;
end;
$$;

/* ---------- 5. The public report form ---------- */

/**
 * submit_public_notice: saves a notice or an authority's removal order.
 * Changed by S1-E10-19: it also answers receipt_allowed, false when the typed address or the
 *   connection is past the limit. The notice, its case and the on-call alert are saved either way.
 *   The rest is as S1-E10-02 left it. A new column in the answer needs a drop first.
 * Inputs: payload, the fields our server signed; signature.
 * Returns: the reference, the time of receipt and whether the receipt may be emailed.
 */
drop function public.submit_public_notice(text, text);
create function public.submit_public_notice(payload text, signature text) returns table (notice_reference text, received_at timestamptz, receipt_allowed boolean)
language plpgsql security definer
set search_path = ''
as $$
declare
  fields jsonb;
  notice_kind text;
  matched record;
  new_notice public.public_notices;
  new_case_id uuid;
  may_send_receipt boolean := true;
begin
  -- Step 1: only a payload our server signed.
  if not public.public_notice_payload_is_signed(payload, signature) then
    raise exception 'This notice didn''t come through the form.' using errcode = 'insufficient_privilege';
  end if;
  fields := payload::jsonb;
  notice_kind := fields ->> 'kind';
  -- Step 2: what the address points to, if anything.
  select * into matched from public.item_for_public_address(fields ->> 'contentUrl') limit 1;
  -- Step 3: the row; the table's constraints refuse a notice missing what DSA art. 16 asks for.
  insert into public.public_notices (kind, reason, content_url, item_type, item_id, owner_user_id,
    explanation, notifier_name, notifier_email, good_faith_confirmed, authority_name, order_reference,
    copy_source_title, copy_source_author, copy_source_reference, copy_source_passage,
    language, reference)
  values (
    notice_kind,
    case when notice_kind = 'notice' then (fields ->> 'reason')::public.report_reason end,
    btrim(fields ->> 'contentUrl'),
    matched.item_type, matched.item_id, matched.owner_user_id,
    btrim(fields ->> 'explanation'),
    nullif(btrim(fields ->> 'notifierName'), ''),
    nullif(lower(btrim(fields ->> 'notifierEmail')), ''),
    coalesce((fields ->> 'goodFaith')::boolean, false),
    nullif(btrim(fields ->> 'authorityName'), ''),
    nullif(btrim(fields ->> 'orderReference'), ''),
    nullif(btrim(fields -> 'copySource' ->> 'title'), ''),
    nullif(btrim(fields -> 'copySource' ->> 'author'), ''),
    nullif(btrim(fields -> 'copySource' ->> 'reference'), ''),
    nullif(btrim(fields -> 'copySource' ->> 'passage'), ''),
    coalesce(fields ->> 'language', 'ro'),
    public.next_notice_reference(notice_kind))
  returning * into new_notice;
  -- Step 4: the case, when the address matched something we host.
  if new_notice.item_id is not null then
    new_case_id := public.attach_notice_to_case(new_notice);
    update public.public_notices set case_id = new_case_id where id = new_notice.id;
  end if;
  -- Step 5: an order alerts whoever is on call at once (logged; the phone comes with S1-E10-09).
  if notice_kind = 'removal_order' then
    insert into public.on_call_alerts (kind, case_id, notice_id) values ('removal_order', new_case_id, new_notice.id);
  end if;
  -- Step 6 (FORM-LIMIT-1): the notice is saved whatever the count says (DSA art. 16; Regulation (EU)
  -- 2021/784 art. 15). Only the receipt to the typed address stops past the limit.
  if new_notice.notifier_email is not null then
    -- A count that breaks must never undo the notice, so its error only stops the receipt. The
    -- warning goes to the database log, with the error's code and nothing personal.
    begin
      may_send_receipt := public.take_public_form_send('report', new_notice.notifier_email, fields ->> 'senderKey');
    exception when others then
      raise warning 'The form limit could not count a notice (%).', sqlstate;
      may_send_receipt := false;
    end;
  end if;
  return query select new_notice.reference, new_notice.received_at, may_send_receipt;
end;
$$;

comment on function public.submit_public_notice(text, text) is
  'Saves a notice or an authority removal order from the public form, always, and says whether its receipt may be emailed; only a payload signed by our server (S1-E10-02; S1-E10-19).';
revoke all on function public.submit_public_notice(text, text) from public;
grant execute on function public.submit_public_notice(text, text) to anon, authenticated;

/* ---------- 6. The nightly clean-up ---------- */

/**
 * purge_public_form_sends: deletes rows older than a day. The limits look back 24 hours, so nothing
 * older is needed (GDPR art. 5(1)(c)); with one run a night a row is gone within two days.
 * Returns: how many rows went. Called by pg_cron every night at 03:42.
 */
create function public.purge_public_form_sends()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  removed integer;
begin
  delete from public.public_form_sends where created_at < now() - interval '24 hours';
  get diagnostics removed = row_count;
  return removed;
end;
$$;

comment on function public.purge_public_form_sends() is
  'Deletes the public forms'' counts older than 24 hours; pg_cron runs it nightly (S1-E10-19).';
revoke execute on function public.purge_public_form_sends() from public, anon, authenticated;

-- Naming the job makes this safe to run again: cron.schedule replaces a job of the same name.
select cron.schedule('purge-public-form-sends', '42 3 * * *', 'select public.purge_public_form_sends()');
