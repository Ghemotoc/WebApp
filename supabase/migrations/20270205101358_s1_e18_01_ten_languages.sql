-- Migration: ten interface languages, five of them new and closed (story S1-E18-01).
--
-- What it does:
--   1. Adds German, French, Spanish, Italian and Portuguese as interface languages, closed. Staff
--      open one from Staff › Settings, and only with a moderator who reads it
--      (admin_set_language_status(), S1-E11-05). Nothing here opens one.
--   2. public.interface_language_codes() lists the ten in the order of the language menus, the twin
--      of src/schemas/interfaceLanguages.ts. written_language_for() needs no change: every language
--      except Romanian and English gets its emails in English until they are translated (S1-E18-03).
--   3. The language picked for a parent's or guardian's email may be any interface language that is
--      open. It was English or Romanian only, so a Swedish parent could never pick Swedish. A closed
--      language is refused by the two functions that store the request.
--   4. The version of the Terms and the Privacy notice a parent agrees to is recorded in the page's
--      language, or in English when the document has no text in that language, because English is what
--      the page showed (GDPR art. 7(1): we must be able to show what a person agreed to).
-- The functions in steps 3 and 4 are copied unchanged apart from the lines marked S1-E18-01.
--
-- Left as they are, English or Romanian only, because their texts exist only in those two:
-- support_tickets, public_notices and statements_of_reasons (S1-E18-03), comment_nudge_words and
-- username_word_lists (S1-E18-04).
-- Who decided: Robert, 23 Dec 2026, 06:45 UTC (the eight new languages; three of them were
-- already here, closed). Where it fits: the app reads the open languages from the languages table
-- (useOpenInterfaceLanguages()); set_my_locale() stores the one a member picks.

-- Step 1: the five new interface languages, closed. A code that is already there as a story
-- language keeps its status and becomes an interface language too.
insert into public.languages (code, status, is_interface)
values ('de', 'closed', true), ('fr', 'closed', true), ('es', 'closed', true),
  ('it', 'closed', true), ('pt', 'closed', true)
on conflict (code) do update set is_interface = true;

-- Step 2: the one list.

/**
 * interface_language_codes: every interface language the app knows, open or not.
 * Returns: text[] in the language menus' order. The twin of interfaceLanguages in
 * src/schemas/interfaceLanguages.ts: change both together.
 * Errors: none. Where it fits: is_interface_language(), the table checks and the name checks.
 */
create or replace function public.interface_language_codes()
returns text[]
language sql
immutable
set search_path = ''
as $$
  select array['en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt']::text[];
$$;

comment on function public.interface_language_codes() is
  'Every interface language the app knows, open or not: en, ro, sv, nb, da, de, fr, es, it, pt (S1-E18-01). The twin of src/schemas/interfaceLanguages.ts.';
comment on function public.written_language_for(text) is
  'ro or en: the language an email or statement is written in for a person''s language; every other interface language reads in English (MARKETS-2a, S1-E18-01).';

-- Step 3: the language of a parent's or guardian's email.
alter table public.parental_consents drop constraint parental_consents_language_is_known;
alter table public.parental_consents add constraint parental_consents_language_is_known
  check (public.is_interface_language(language));
alter table public.age_proof_guardian_links drop constraint age_proof_guardian_links_language_known;
alter table public.age_proof_guardian_links add constraint age_proof_guardian_links_language_known
  check (public.is_interface_language(language));

/**
 * begin_parental_consent: stores a new request to a parent or guardian (S1-E2-03).
 * Input: the parent's email, the email's language, the link token's hash and our server's signature.
 * Returns: jsonb, outcome ok (with the username and the deadline) or not_needed.
 * Errors: insufficient_privilege (not signed by our server); check_violation with the hint
 * unknown_language (not an open interface language), own_email or too_soon.
 * Where it fits: server/parent-consent.ts calls it as the member, then sends the email.
 */
create or replace function public.begin_parental_consent(parent_email text, language text, token_hash text, signature text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
  wanted_email text := lower(trim(begin_parental_consent.parent_email));
  waiting public.parental_consents;
begin
  -- Step 1: signed in, and the request came from our server.
  if me is null or not public.parental_consent_is_signed(
      'consent|' || me || '|' || wanted_email || '|' || begin_parental_consent.language || '|'
        || begin_parental_consent.token_hash, signature) then
    raise exception 'This request wasn''t signed by our server.' using errcode = 'insufficient_privilege';
  end if;
  -- S1-E18-01: the form offers only the languages that are open; a closed one is refused here too.
  if not public.is_open_interface_language(begin_parental_consent.language) then
    raise exception 'Unknown language.' using errcode = 'check_violation', hint = 'unknown_language';
  end if;
  -- Step 2: only while consent is needed and nobody withdrew it.
  if not coalesce((public.my_parental_consent() ->> 'can_send')::boolean, false) then
    return jsonb_build_object('outcome', 'not_needed');
  end if;
  -- Step 3: never the writer's own address, and no flood of emails to a parent.
  if exists (select 1 from auth.users where users.id = me and lower(users.email) = wanted_email) then
    raise exception 'That is your own email.' using errcode = 'check_violation', hint = 'own_email';
  end if;
  select * into waiting from public.parental_consents
  where parental_consents.user_id = me and parental_consents.status = 'waiting' for update;
  if waiting.created_at > now() - interval '1 minute' then
    raise exception 'Wait a minute before sending again.' using errcode = 'check_violation', hint = 'too_soon';
  end if;
  -- Step 4: the old link stops working, the new one counts.
  update public.parental_consents set status = 'replaced' where id = waiting.id;
  insert into public.parental_consents (user_id, parent_email, language, token_hash)
  values (me, wanted_email, begin_parental_consent.language, lower(begin_parental_consent.token_hash));
  return jsonb_build_object(
    'outcome', 'ok',
    'handle', (select handle from public.profiles where id = me),
    'deadline', public.parental_consent_deadline(me));
end;
$$;

/**
 * begin_guardian_age_proof: stores a new link for a parent or guardian to send a document
 * (DIDIT-1b, board H20b).
 * Input: the guardian's email, the email's language, the link token's hash and our server's signature.
 * Returns: jsonb, outcome ok with the name and the expiry the email writes.
 * Errors: insufficient_privilege (not signed by our server); check_violation with the hint
 * not_available, unknown_language (not an open interface language), bad_email, own_email or too_soon.
 * Where it fits: server/age-proof.ts calls it as the member, then sends the email.
 */
create or replace function public.begin_guardian_age_proof(guardian_email text, language text, token_hash text, signature text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
  wanted_email text := lower(btrim(coalesce(begin_guardian_age_proof.guardian_email, '')));
  person public.profiles;
  waiting public.age_proof_guardian_links;
  check_id uuid;
  new_link public.age_proof_guardian_links;
begin
  -- Step 1: signed in, and the request came from our server.
  if me is null or not public.age_check_is_signed(
      'guardian|' || me || '|' || wanted_email || '|' || coalesce(begin_guardian_age_proof.language, '')
        || '|' || coalesce(begin_guardian_age_proof.token_hash, ''), signature) then
    raise exception 'This request wasn''t signed by our server.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: only while proof is needed, with a language and an address that make sense.
  select * into person from public.profiles where profiles.id = me for update;
  if not public.age_proof_can_send(person) then
    raise exception 'Proof of age isn''t needed now.' using errcode = 'check_violation', hint = 'not_available';
  end if;
  -- S1-E18-01: any language that is open, where it was English or Romanian.
  if not public.is_open_interface_language(begin_guardian_age_proof.language) then
    raise exception 'Unknown language.' using errcode = 'check_violation', hint = 'unknown_language';
  end if;
  if char_length(wanted_email) not between 6 and 254 or wanted_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    raise exception 'Check the email.' using errcode = 'check_violation', hint = 'bad_email';
  end if;
  -- Step 3: never the account's own address, and no flood of emails (board H20b).
  if exists (select 1 from auth.users where users.id = me and lower(users.email) = wanted_email) then
    raise exception 'That''s the email of this account.' using errcode = 'check_violation', hint = 'own_email';
  end if;
  select * into waiting from public.age_proof_guardian_links
  where age_proof_guardian_links.user_id = me and age_proof_guardian_links.status = 'sent' for update;
  if waiting.created_at > now() - interval '1 minute' then
    raise exception 'Wait a minute before sending again.' using errcode = 'check_violation', hint = 'too_soon';
  end if;
  -- Step 4: the old link stops working; the new one goes to the open manual check.
  update public.age_proof_guardian_links set status = 'replaced' where age_proof_guardian_links.id = waiting.id;
  check_id := public.open_manual_age_check_for_proof(me);
  insert into public.age_proof_guardian_links (user_id, manual_age_check_id, guardian_email, language,
    token_hash, expires_at)
  values (me, check_id, wanted_email, begin_guardian_age_proof.language,
    lower(begin_guardian_age_proof.token_hash),
    now() + make_interval(days => public.keep_setting('age_proof_link_days', 14)))
  returning * into new_link;
  return jsonb_build_object(
    'outcome', 'ok',
    'handle', person.handle,
    'display_name', coalesce(nullif(btrim(person.pen_name), ''), '@' || person.handle),
    'expires_at', new_link.expires_at);
end;
$$;

-- Step 4: the legal text a parent agreed to.

/**
 * latest_legal_version: the live version of a legal document that a page in one language shows.
 * Input: the document's slug and the page's language.
 * Returns: the version's id in that language, or in English when the document has no text in it
 * (S1-E18-01); null when the document isn't published.
 * Errors: none. Where it fits: parental_consent_agree() and parental_consent_request().
 */
create or replace function public.latest_legal_version(document_slug text, wanted_language text)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select versions.id from public.legal_document_versions as versions
  join public.legal_documents as documents on documents.id = versions.document_id
  where documents.slug = document_slug and versions.published_at <= now()
    and versions.language in (wanted_language, 'en')
  order by (versions.language = wanted_language) desc, versions.published_at desc
  limit 1;
$$;
