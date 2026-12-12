-- PARENTNAME-1: the parent or guardian emails and pages call the member by their pen name, or
-- @username when they chose none, never by a real name.
--
-- Story: S1-E2-03 (parental consent), S1-E2-03b (suggestions consent) and S1-E11-09 (data
--   requests that go to a parent). Who calls it: our server (server/parent-consent.ts,
--   server/parent-consent/spotlight.ts, server/data-request-parent.ts) for the emails, and the
--   parent pages (src/features/parent-consent, src/features/data-requests/components/parent).
-- Decision: Robert, 11 Dec 2026, 11:53-11:54 UTC: we never know real names, so a member is called
--   by the pen name they chose, otherwise by @username, in boards, emails, notices and the parent or
--   guardian pages (H11 to H14). Before this migration those emails and pages always said
--   "@username", even for a member with a pen name.
-- What it does: adds called_name(), and gives the eight functions that feed those emails and pages
--   a "name" key beside "handle". "handle" stays, so an admin override of an email that still uses
--   {{handle}} keeps working.
-- Bodies copied from the live schema (supabase/schema.sql at main 1cb33e8); only the returned JSON
--   changes. No queued migration redefines them (checked: 101048 rising_writers, 101049 deletion
--   rules).
-- Personal data: none new; the pen name is already public.

-- 1. The one place the rule lives.

/**
 * called_name(person_id): what we call a member in text other people read: the pen name when
 * they chose one, otherwise @username. Internal: only security definer functions call it.
 * Returns null when there is no such account.
 */
create or replace function public.called_name(person_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(nullif(btrim(profiles.pen_name), ''), '@' || profiles.handle)
  from public.profiles where profiles.id = person_id;
$$;

comment on function public.called_name(uuid) is
  'Internal: the pen name, or @username without one; never a real name (Robert, 11 Dec 2026; PARENTNAME-1).';

revoke execute on function public.called_name(uuid) from public, anon, authenticated;

-- 2. The consent request email (begin_parental_consent): adds "name".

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
  -- Step 5: what the email needs; "name" is the pen name or @username (PARENTNAME-1).
  return jsonb_build_object(
    'outcome', 'ok',
    'handle', (select handle from public.profiles where id = me),
    'name', public.called_name(me),
    'deadline', public.parental_consent_deadline(me));
end;
$$;

-- 3. The parent's answer and the emails after it (answer_parental_consent): adds "name".

create or replace function public.answer_parental_consent(token text, decision text, page_language text, signature text, allow_spotlight boolean default false)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  request public.parental_consents;
  answer jsonb;
  -- The box counts only with a yes (GDPR art. 7: a separate, specific consent).
  wants_spotlight boolean := coalesce(allow_spotlight, false) and decision = 'agree';
  signed_message text;
begin
  -- Step 1: the request came through our server; a ticked box is part of what it signed.
  signed_message := 'answer|' || encode(extensions.digest(coalesce(token, ''), 'sha256'), 'hex')
    || '|' || decision;
  if wants_spotlight then
    signed_message := signed_message || '|spotlight';
  end if;
  if not public.parental_consent_is_signed(signed_message, signature) then
    raise exception 'This answer wasn''t signed by our server.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: a live request; agree and refuse need a waiting one, withdraw an agreed one.
  request := public.parental_consent_by_token(token);
  if request.id is null or request.status = 'replaced'
     or exists (select 1 from public.profiles where id = request.user_id and deleted_at is not null) then
    return jsonb_build_object('outcome', 'gone');
  end if;
  if (decision in ('agree', 'refuse') and request.status <> 'waiting')
     or (decision = 'withdraw' and request.status <> 'agreed')
     or decision not in ('agree', 'refuse', 'withdraw') then
    return jsonb_build_object('outcome', 'already_answered', 'status', request.status);
  end if;
  -- Step 3: who to write to, read before a refusal erases the writer's address; "name" is the
  -- pen name or @username (PARENTNAME-1).
  select jsonb_build_object('outcome', 'ok', 'decision', decision, 'writer_email', users.email,
      'writer_language', coalesce(profiles.locale, 'ro'), 'handle', profiles.handle,
      'name', coalesce(nullif(btrim(profiles.pen_name), ''), '@' || profiles.handle),
      'parent_email', request.parent_email, 'parent_language', request.language,
      'allow_spotlight', wants_spotlight)
    into answer
  from public.profiles join auth.users on users.id = profiles.id
  where profiles.id = request.user_id;
  -- Step 4: the answer itself.
  if decision = 'agree' then
    perform public.parental_consent_agree(request, coalesce(nullif(page_language, ''), request.language));
    if wants_spotlight then
      update public.parental_consents
      set spotlight_agreed_at = now(), spotlight_withdrawn_at = null
      where id = request.id;
    end if;
  elsif decision = 'refuse' then
    update public.parental_consents set status = 'refused', decided_at = now() where id = request.id;
    perform public.erase_unchecked_account(request.user_id);
  else
    update public.parental_consents
    set status = 'withdrawn', withdrawn_at = now(), withdrawn_by = 'parent',
        spotlight_withdrawn_at = case when spotlight_agreed_at is not null then now() end
    where id = request.id;
    perform public.notify(request.user_id, 'parental_consent_withdrawn', null, '{}'::jsonb);
  end if;
  return answer;
end;
$$;

-- 4. The parent's consent page (parental_consent_request): adds "name".

create or replace function public.parental_consent_request(token text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  request public.parental_consents;
  writer public.profiles;
begin
  -- Step 1: the request, unless it was replaced or the account is gone.
  select * into request from public.parental_consents
  where token_hash = encode(extensions.digest(coalesce(token, ''), 'sha256'), 'hex');
  select * into writer from public.profiles where id = request.user_id and deleted_at is null;
  if request.id is null or request.status = 'replaced' or writer.id is null then
    return jsonb_build_object('outcome', 'gone');
  end if;
  -- Step 2: what the parent needs to decide (board H12); "name" is the pen name or @username.
  return jsonb_build_object(
    'outcome', 'ok',
    'status', request.status,
    'language', request.language,
    'writer_email', (select email from auth.users where id = writer.id),
    'handle', writer.handle,
    'name', coalesce(nullif(btrim(writer.pen_name), ''), '@' || writer.handle),
    'birth_year', writer.birth_year,
    'age_check_passed', writer.age_check_result in ('13_or_over', '18_or_over'),
    'deadline', public.parental_consent_deadline(writer.id),
    'decided_at', request.decided_at,
    'privacy_version', (select version_label from public.legal_document_versions
      where id = public.latest_legal_version('privacy', request.language)),
    'terms_version', (select version_label from public.legal_document_versions
      where id = public.latest_legal_version('terms', request.language)));
end;
$$;

-- 5. The "may we suggest them?" email (begin_spotlight_request): adds "name".

create or replace function public.begin_spotlight_request(token_hash text, signature text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
  consent public.parental_consents;
begin
  -- Step 1: signed in, and the link came from our server.
  if me is null or not public.parental_consent_is_signed(
      'spotlight|' || me || '|' || begin_spotlight_request.token_hash, signature) then
    raise exception 'This request wasn''t signed by our server.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: only for a 13 to 15-year-old with an agreed consent, the switch on, no yes yet.
  select * into consent from public.parental_consents
  where parental_consents.user_id = me and parental_consents.status = 'agreed' for update;
  if consent.id is null or public.age_band_of(me) <> '13_to_15'
     or not coalesce(public.suggests_me(me), false) or public.has_spotlight_consent(me) then
    return jsonb_build_object('outcome', 'not_needed');
  end if;
  -- Step 3: no flood of emails to a parent.
  if consent.spotlight_requested_at > now() - interval '1 hour' then
    raise exception 'Wait an hour before asking again.' using errcode = 'check_violation', hint = 'too_soon';
  end if;
  -- Step 4: the new link counts; an older one stops working.
  update public.parental_consents
  set spotlight_token_hash = lower(begin_spotlight_request.token_hash), spotlight_requested_at = now()
  where id = consent.id;
  -- Step 5: what the email needs; "name" is the pen name or @username (PARENTNAME-1).
  return jsonb_build_object('outcome', 'ok', 'parent_email', consent.parent_email,
    'language', consent.language, 'handle', (select handle from public.profiles where id = me),
    'name', public.called_name(me));
end;
$$;

-- 6. The parent's answer about suggestions (answer_spotlight_consent): adds "name".

create or replace function public.answer_spotlight_consent(token text, decision text, signature text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  consent public.parental_consents := public.spotlight_consent_by_token(token);
  is_agreed boolean := consent.spotlight_agreed_at is not null and consent.spotlight_withdrawn_at is null;
begin
  -- Step 1: the answer came through our server.
  if not public.parental_consent_is_signed('spotlight-answer|'
      || encode(extensions.digest(coalesce(token, ''), 'sha256'), 'hex') || '|' || decision, signature) then
    raise exception 'This answer wasn''t signed by our server.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: a live link, and an answer that changes something.
  if consent.id is null or exists (select 1 from public.profiles
                                   where id = consent.user_id and deleted_at is not null) then
    return jsonb_build_object('outcome', 'gone');
  end if;
  if decision not in ('agree', 'withdraw') or (decision = 'agree') = is_agreed then
    return jsonb_build_object('outcome', 'already_answered');
  end if;
  -- Step 3: the answer, then the writer is told.
  if decision = 'agree' then
    update public.parental_consents set spotlight_agreed_at = now(), spotlight_withdrawn_at = null
    where id = consent.id;
    perform public.notify(consent.user_id, 'spotlight_consent_agreed', null, '{}'::jsonb);
  else
    update public.parental_consents set spotlight_withdrawn_at = now() where id = consent.id;
    perform public.notify(consent.user_id, 'spotlight_consent_withdrawn', null, '{}'::jsonb);
  end if;
  -- Step 4: what the confirmation email needs; "name" is the pen name or @username.
  return jsonb_build_object('outcome', 'ok', 'decision', decision, 'parent_email', consent.parent_email,
    'language', consent.language, 'handle', (select handle from public.profiles where id = consent.user_id),
    'name', public.called_name(consent.user_id));
end;
$$;

-- 7. The parent's one-question suggestions page (parental_spotlight_request): adds "name".

create or replace function public.parental_spotlight_request(token text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  consent public.parental_consents := public.spotlight_consent_by_token(token);
  writer_handle text;
begin
  select profiles.handle into writer_handle from public.profiles
  where profiles.id = consent.user_id and profiles.deleted_at is null;
  if consent.id is null or writer_handle is null then
    return jsonb_build_object('outcome', 'gone');
  end if;
  -- "name" is the pen name or @username (PARENTNAME-1).
  return jsonb_build_object('outcome', 'ok', 'handle', writer_handle,
    'name', public.called_name(consent.user_id), 'language', consent.language,
    'is_agreed', consent.spotlight_agreed_at is not null and consent.spotlight_withdrawn_at is null);
end;
$$;

-- 8. The data request emails to a parent (data_request_parent_email): adds "name".

create or replace function public.data_request_parent_email(request public.data_requests, consent public.parental_consents)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'parent_email', consent.parent_email,
    'language', consent.language,
    'handle', (select profiles.handle from public.profiles where profiles.id = request.user_id),
    'name', public.called_name(request.user_id),
    'reference', request.reference,
    'request_type', request.request_type);
$$;

-- 9. The parent's data request page (data_request_parent_link): adds "name".

create or replace function public.data_request_parent_link(token text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  hash text := encode(extensions.digest(coalesce(token, ''), 'sha256'), 'hex');
  request public.data_requests;
  base jsonb;
begin
  -- Step 1: the request, and the language the parent agreed in.
  select * into request from public.data_requests
  where goes_to_parent and hash in (parent_check_token_hash, parent_copy_token_hash);
  if request.id is null or (hash = request.parent_check_token_hash and request.state = 'closed') then
    return jsonb_build_object('outcome', 'gone');
  end if;
  -- "name" is the pen name or @username (PARENTNAME-1).
  base := jsonb_build_object('outcome', 'ok',
    'language', coalesce((public.data_request_parent_consent(request.user_id)).language, 'ro'),
    'handle', (select profiles.handle from public.profiles where profiles.id = request.user_id),
    'name', public.called_name(request.user_id),
    'reference', request.reference);
  -- Step 2: the check link asks "did you ask for this?"; the copy link offers the files.
  if hash = request.parent_check_token_hash then
    return base || jsonb_build_object('link', 'check', 'request_type', request.request_type,
      'received_on', request.received_on, 'identity', request.identity);
  end if;
  return base || jsonb_build_object('link', 'copy',
    'state', public.data_request_parent_copy_state(request),
    'open_until', request.parent_copy_opened_at + interval '1 hour',
    'expires_at', (select max(exports.expires_at) from public.exports
                   where exports.data_request_id = request.id and exports.state = 'ready'));
end;
$$;
