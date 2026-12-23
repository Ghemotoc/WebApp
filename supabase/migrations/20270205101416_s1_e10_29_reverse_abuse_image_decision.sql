/*
 * S1-E10-29: a decision about a suspected sexual image of a child is reversed in one step (Laura, LEGAL,
 * and Nora, SAFETY, 23 Dec 2026; GDPR art. 5(1)(d) and (e), 17(1) and 19).
 *
 * Why: until now each part had its own way back. Restoring the picture deleted the addresses, lifting the
 * ban opened the account, and the record of the suspicion stayed. Staff without the safeguarding
 * permission could do it too. Now one step puts everything right, or nothing changes.
 *
 * The two reasons (abuse_image_reversals.outcome):
 * - 'not_abuse_image': the picture was not a sexual image of a child. The record, its three addresses and
 *   the file's fingerprint are deleted at once. The picture shows again only when its file still exists.
 * - 'other_uploader': it was one, but someone else used the account. The record stays, marked, with its
 *   addresses for their 12 months. The picture stays removed.
 * In both, the ban goes and the account opens, unless another record about the account still stands.
 * The second waits until the police have the report and no longer ask us to wait: the person who uploaded
 * the picture may still read the account, and the member's answer would warn them (Nora, 23 Dec 2026).
 * A police request on a legal hold, made in time, keeps the record of the first kind, marked as reversed,
 * until staff lift the hold.
 *
 * What it does:
 * 1. abuse_image_reversals: who asked, who confirmed, why, and whether the police must be told.
 * 2. Guards: while a record stands, the database refuses to restore its picture, to lift the account's ban
 *    or to accept an appeal about it in the usual places. They are triggers, so no way in is forgotten.
 *    They replace the two triggers of S1-E10-23 that deleted the addresses.
 * 3. admin_reverse_abuse_image_decision(), admin_confirm_…, admin_withdraw_… and
 *    admin_log_reversal_told_police(), for safeguarding staff; admin_abuse_image_reversal() for the case
 *    page and admin_open_abuse_image_reversals() for Today.
 * 4. The nightly storage sweep leaves the file of a cleared picture alone.
 * 5. The staff log no longer holds the description of an image. It can't be changed later, so a reversal
 *    could never take the words back.
 * Test: supabase/tests/database/635-reverse-abuse-image-decision.test.sql.
 */

/* ---------- 1. The reversal, and the mark on the record ---------- */

create table public.abuse_image_reversals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  case_id uuid not null unique references public.cases (id) on delete cascade,
  outcome text not null check (outcome in ('not_abuse_image', 'other_uploader')),
  reason text not null check (btrim(reason) <> '' and char_length(reason) <= 1000),
  asked_by_user_id uuid not null references public.profiles (id),
  asked_at timestamptz not null default now(),
  confirmed_by_user_id uuid references public.profiles (id),
  confirmed_at timestamptz,
  confirmed_alone boolean not null default false,
  picture_returned boolean not null default false,
  account_opened boolean,
  police_to_tell boolean not null default false,
  police_told_on date,
  police_told_by_user_id uuid references public.profiles (id),
  police_wait_until date,
  police_wait_name text,
  police_wait_reference text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint abuse_image_reversals_confirmed_whole check ((confirmed_at is null) = (confirmed_by_user_id is null)),
  constraint abuse_image_reversals_wait_whole check ((police_wait_until is null) = (police_wait_name is null)
    and (police_wait_until is null) = (police_wait_reference is null)),
  constraint abuse_image_reversals_told_whole check ((police_told_on is null) = (police_told_by_user_id is null))
);
comment on table public.abuse_image_reversals is 'kind: staff
A reversed decision about a suspected sexual image of a child: which reason, who asked, who confirmed and whether the police were told of the change. Goes with its case (S1-E10-29).';

comment on column public.abuse_image_reversals.account_opened is
  'Whether the account works again: false while another decision keeps it closed, null when it was never closed.';

comment on column public.abuse_image_reversals.police_wait_until is
  'The day until which the police had asked us to wait, copied with their name and reference from the notice that never left, because that row is deleted.';

create trigger abuse_image_reversals_set_updated_at
  before update on public.abuse_image_reversals
  for each row execute function public.set_updated_at();
create trigger abuse_image_reversals_refuse_user_id_change
  before update on public.abuse_image_reversals
  for each row execute function public.refuse_user_id_change('user_id');

alter table public.abuse_image_reversals enable row level security;
grant select on public.abuse_image_reversals to authenticated;
-- Safeguarding staff read the reversals; every change goes through the functions below, which log it.
create policy abuse_image_reversals_select_safeguarding
  on public.abuse_image_reversals for select to authenticated
  using ((select public.staff_may('safeguarding', 'view')));
comment on policy abuse_image_reversals_select_safeguarding on public.abuse_image_reversals is
  'Allows staff with the safeguarding permission, who reverse and check these decisions (S1-E10-29).';

alter table public.abuse_image_evidence
  add column reversal_outcome text check (reversal_outcome in ('not_abuse_image', 'other_uploader')),
  add column reversed_at timestamptz,
  add constraint abuse_image_evidence_reversal_whole check ((reversal_outcome is null) = (reversed_at is null));
comment on column public.abuse_image_evidence.reversal_outcome is
  'Why the decision was reversed; null while it stands. A record that stands keeps the picture removed and the account closed (S1-E10-29).';

insert into public.settings (key, value, is_public, description) values
  ('abuse_image_reversal_texts', jsonb_build_object(
    'en', jsonb_build_object(
      'subject', 'We changed a decision about this account',
      'not_abuse_image', 'We looked again at our decision about a picture on this account. The picture was not a sexual image of a child. Our decision was wrong and we reversed it. We are sorry.',
      'other_uploader', 'We looked again at our decision about this account. The picture was uploaded by someone else who used the account. We reversed the decision about the account. The picture stays removed.',
      'picture_returned', 'The picture shows again.',
      'picture_gone', 'The file was already deleted, so the picture can’t come back. It can be uploaded again.',
      'account_opened', 'The account works again.',
      'account_stays_closed', 'The account stays closed because of another decision.',
      'change_password', 'Change the password now, so that nobody else can use the account.'),
    'ro', jsonb_build_object(
      'subject', 'Am schimbat o decizie despre acest cont',
      'not_abuse_image', 'Am verificat din nou decizia noastră despre o imagine din acest cont. Imaginea nu era o imagine sexuală cu un copil. Decizia noastră a fost greșită și am anulat-o. Ne pare rău.',
      'other_uploader', 'Am verificat din nou decizia noastră despre acest cont. Imaginea a fost încărcată de altcineva, care a folosit contul. Am anulat decizia despre cont. Imaginea rămâne ștearsă.',
      'picture_returned', 'Imaginea apare din nou.',
      'picture_gone', 'Fișierul era deja șters, așa că imaginea nu mai poate reveni. Poate fi încărcată din nou.',
      'account_opened', 'Contul funcționează din nou.',
      'account_stays_closed', 'Contul rămâne închis din cauza altei decizii.',
      'change_password', 'Schimbă parola acum, ca nimeni altcineva să nu mai poată folosi contul.')),
   false,
   'What the member reads when staff reverse a decision about a suspected sexual image of a child, in sentences per language. It never says whether the police were told (S1-E10-29).')
on conflict (key) do nothing;


/* ---------- 2. While a record stands, only the reversal changes the decision ---------- */

/**
 * refuse_reversal_elsewhere: stops a change that would undo a part of the decision.
 *
 * Input: the case of the record that stands; null when none does, and then nothing happens.
 * Raises: check_violation. Staff with the safeguarding permission get the hint 'abuse_image_reversal_needed'
 * and the case ID as its detail, so the page can link to "Reverse the decision". Anyone else gets the hint
 * 'other_staff_decide' and nothing about the case: only safeguarding staff may know what it is about (Q6).
 * Internal: the four triggers below.
 */
create function public.refuse_reversal_elsewhere(standing_case_id uuid)
returns void
language plpgsql
set search_path = ''
as $$
begin
  if standing_case_id is null then
    return;
  end if;
  if not public.staff_may('safeguarding', 'view') then
    raise exception 'Another staff member decides this.'
      using errcode = 'check_violation', hint = 'other_staff_decide';
  end if;
  raise exception 'Safeguarding staff reverse this decision on its case page.'
    using errcode = 'check_violation', hint = 'abuse_image_reversal_needed', detail = standing_case_id::text;
end;
$$;
revoke execute on function public.refuse_reversal_elsewhere(uuid) from public, anon, authenticated;
comment on function public.refuse_reversal_elsewhere(uuid) is
  'Internal: refuses a change that would undo a part of a standing decision (S1-E10-29).';

/**
 * keep_abuse_image_removed: a removed picture with a standing record isn't restored elsewhere.
 * Trigger on moderated_items. A quick hide that gives way to the removal is no restore, and neither is a
 * profile that comes back with a lifted ban. Raises: see refuse_reversal_elsewhere().
 */
create function public.keep_abuse_image_removed()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.refuse_reversal_elsewhere(coalesce(evidence.case_id, evidence.id))
  from public.abuse_image_evidence as evidence
  where evidence.picture_id = new.item_id and evidence.reversal_outcome is null;
  return new;
end;
$$;
revoke execute on function public.keep_abuse_image_removed() from public, anon, authenticated;
comment on function public.keep_abuse_image_removed() is
  'Trigger: a picture with a standing record comes back only through the reversal (S1-E10-29).';

/**
 * keep_abuse_image_status: the same for the picture's own status, which an accepted appeal and "no action"
 * on a case set. Trigger on picture_checks. Raises: see refuse_reversal_elsewhere().
 */
create function public.keep_abuse_image_status()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.refuse_reversal_elsewhere(coalesce(evidence.case_id, evidence.id))
  from public.abuse_image_evidence as evidence
  where evidence.picture_id = new.id and evidence.reversal_outcome is null;
  return new;
end;
$$;
revoke execute on function public.keep_abuse_image_status() from public, anon, authenticated;
comment on function public.keep_abuse_image_status() is
  'Trigger: a picture with a standing record is approved only through the reversal (S1-E10-29).';

/**
 * keep_abuse_image_ban: no ban of an account with a standing record is lifted elsewhere, whatever the ban
 * was for: the account would open while the record says it may not. Trigger on sanctions.
 * Raises: see refuse_reversal_elsewhere().
 */
create function public.keep_abuse_image_ban()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.refuse_reversal_elsewhere(coalesce(evidence.case_id, evidence.id))
  from public.abuse_image_evidence as evidence
  where evidence.user_id = new.user_id and evidence.reversal_outcome is null
  order by (evidence.case_id is not distinct from new.case_id) desc
  limit 1;
  return new;
end;
$$;
revoke execute on function public.keep_abuse_image_ban() from public, anon, authenticated;
comment on function public.keep_abuse_image_ban() is
  'Trigger: an account with a standing record opens only through the reversal (S1-E10-29).';

/**
 * keep_abuse_image_appeal: an appeal about a standing decision is accepted only through the reversal, which
 * decides it itself. Keeping the decision works as for every appeal. Trigger on appeals.
 * Raises: see refuse_reversal_elsewhere().
 */
create function public.keep_abuse_image_appeal()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.refuse_reversal_elsewhere(evidence.case_id)
  from public.abuse_image_evidence as evidence
  join public.statements_of_reasons on statements_of_reasons.case_id = evidence.case_id
  where statements_of_reasons.id = new.statement_id and evidence.reversal_outcome is null;
  return new;
end;
$$;
revoke execute on function public.keep_abuse_image_appeal() from public, anon, authenticated;
comment on function public.keep_abuse_image_appeal() is
  'Trigger: an appeal about a standing decision is accepted only through the reversal (S1-E10-29).';

create trigger moderated_items_keep_abuse_image_removed
  before update of restored_at on public.moderated_items
  for each row when (new.item_type = 'picture' and old.state = 'removed'
    and old.restored_at is null and new.restored_at is not null)
  execute function public.keep_abuse_image_removed();
create trigger picture_checks_keep_abuse_image_status
  before update of status on public.picture_checks
  for each row when (old.status not in ('passed', 'approved') and new.status in ('passed', 'approved'))
  execute function public.keep_abuse_image_status();
create trigger sanctions_keep_abuse_image_ban
  before update of lifted_at on public.sanctions
  for each row when (new.kind = 'ban' and old.lifted_at is null and new.lifted_at is not null)
  execute function public.keep_abuse_image_ban();
create trigger appeals_keep_abuse_image_decision
  before update of status on public.appeals
  for each row when (old.status = 'open' and new.status = 'overturned')
  execute function public.keep_abuse_image_appeal();

-- The two triggers of S1-E10-23: they deleted the addresses after half a reversal.
drop trigger moderated_items_drop_abuse_image_addresses on public.moderated_items;
drop trigger sanctions_drop_abuse_image_addresses on public.sanctions;
drop function public.drop_addresses_on_restored_picture();
drop function public.drop_addresses_on_lifted_ban();


/* ---------- 3. The reversal itself, internal steps ---------- */

/**
 * is_first_abuse_image_decider: whether this person made the decision that the record stands on.
 * Input: the case and the person. Returns: true for whoever described the image, decided the case or closed
 * the account from it. Internal: the reversal and its page.
 */
create function public.is_first_abuse_image_decider(target_case_id uuid, person_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.abuse_image_evidence as evidence
                 where evidence.case_id = target_case_id and evidence.described_by_user_id = person_id)
    or exists (select 1 from public.cases where cases.id = target_case_id and cases.decided_by_user_id = person_id)
    or exists (select 1 from public.sanctions where sanctions.case_id = target_case_id
                 and sanctions.kind = 'ban' and sanctions.applied_by_user_id = person_id);
$$;
revoke execute on function public.is_first_abuse_image_decider(uuid, uuid) from public, anon, authenticated;
comment on function public.is_first_abuse_image_decider(uuid, uuid) is
  'Internal: whether a person made the first decision about a suspected abuse image (S1-E10-29).';

/**
 * other_safeguarding_person_exists: whether someone else can confirm a reversal.
 * Input: the person who asks. Returns: true when another account has a role that acts on safeguarding and
 * the permission, isn't deleted and isn't suspended or banned. Internal: the reversal and its page.
 */
create function public.other_safeguarding_person_exists(person_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.staff_roles as roles
    join public.profiles on profiles.id = roles.user_id and profiles.deleted_at is null
    join public.staff_role_areas as areas
      on areas.role = roles.role and areas.area = 'safeguarding' and areas.access = 'act'
    where roles.user_id <> person_id
      and (areas.required_permission is null or exists (
        select 1 from public.staff_permissions as permissions
        where permissions.user_id = roles.user_id and permissions.permission = areas.required_permission))
      and (public.active_sanction(roles.user_id, 'ban')).id is null
      and (public.active_sanction(roles.user_id, 'suspension')).id is null);
$$;
revoke execute on function public.other_safeguarding_person_exists(uuid) from public, anon, authenticated;
comment on function public.other_safeguarding_person_exists(uuid) is
  'Internal: whether another active person has the safeguarding permission (S1-E10-29).';

/**
 * clear_abuse_image_record: deletes everything about an image that was no sexual image of a child.
 *
 * Input: the record. Does nothing unless it was reversed for that reason, and nothing while a police
 * request made in time holds it (abuse_image_addresses_held()). The three addresses, the description and
 * both copies of the fingerprint go. Returns: whether it was deleted. Internal: the reversal, and
 * admin_set_evidence_hold() when the hold is lifted.
 */
create function public.clear_abuse_image_record(target_evidence_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  found public.abuse_image_evidence;
begin
  select * into found from public.abuse_image_evidence where id = target_evidence_id for update;
  if found.reversal_outcome is distinct from 'not_abuse_image' or public.abuse_image_addresses_held(found) then
    return false;
  end if;
  update public.picture_checks
    set file_sha256 = null, uploader_ip_scrambled = null, uploader_ip_period = null
    where id = found.picture_id;
  -- The two copied addresses go with their record (on delete cascade).
  delete from public.abuse_image_evidence where id = found.id;
  return true;
end;
$$;
revoke execute on function public.clear_abuse_image_record(uuid) from public, anon, authenticated;
comment on function public.clear_abuse_image_record(uuid) is
  'Internal: deletes the record of an image that was no sexual image of a child (S1-E10-29).';

/**
 * return_cleared_picture: shows the picture again when its file still exists.
 *
 * Inputs: the picture, the reason for the staff log. Returns: whether it shows again. Without a file the
 * removal stays as it is, because there is nothing to show; the person may upload the picture again.
 * Internal: carry_out_abuse_image_reversal().
 */
create function public.return_cleared_picture(target_picture_id uuid, reason_given text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  picture public.picture_checks;
begin
  select * into picture from public.picture_checks where id = target_picture_id for update;
  if picture.id is null or not exists (select 1 from storage.objects
      where objects.bucket_id = picture.bucket and objects.name = picture.path) then
    -- "No action" on an open case may just have shown it: no page points at a missing file.
    update public.picture_checks set status = 'removed' where id = target_picture_id;
    update public.profiles set avatar_picture_id = null where avatar_picture_id = target_picture_id;
    return false;
  end if;
  update public.moderated_items
    set restored_at = now(), restored_by_user_id = (select auth.uid()), restore_reason = reason_given
    where item_type = 'picture' and item_id = picture.id and restored_at is null;
  update public.picture_checks set status = 'approved' where id = picture.id returning * into picture;
  perform public.show_passed_avatar(picture);
  return true;
end;
$$;
revoke execute on function public.return_cleared_picture(uuid, text) from public, anon, authenticated;
comment on function public.return_cleared_picture(uuid, text) is
  'Internal: shows a cleared picture again when its file still exists (S1-E10-29).';

/**
 * open_account_after_reversal: lifts the bans that came from reversed records.
 *
 * Inputs: the member, the reason for the staff log. Returns: whether the account works again, null when it
 * was never closed (a match by the picture check that nobody decided yet). Nothing is lifted while another record about the account stands; its own reversal then lifts this ban too. A ban for
 * something else stays. The scrambled email address goes with its ban.
 * Internal: carry_out_abuse_image_reversal().
 */
create function public.open_account_after_reversal(target_user_id uuid, reason_given text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  lifted_ids uuid[];
begin
  if (public.active_sanction(target_user_id, 'ban')).id is null then
    return null;
  end if;
  if exists (select 1 from public.abuse_image_evidence
             where user_id = target_user_id and reversal_outcome is null) then
    return false;
  end if;
  with lifted as (
    update public.sanctions
      set lifted_at = now(), lifted_by_user_id = (select auth.uid()), lift_reason = reason_given
      where user_id = target_user_id and kind = 'ban' and lifted_at is null
        and case_id in (select reversals.case_id from public.abuse_image_reversals as reversals
                        where reversals.user_id = target_user_id)
      returning id)
  select array_agg(id) into lifted_ids from lifted;
  delete from public.banned_email_hashes where sanction_id = any (lifted_ids);
  if (public.active_sanction(target_user_id, 'ban')).id is not null then
    return false;
  end if;
  update auth.users set banned_until = null where users.id = target_user_id;
  return true;
end;
$$;
revoke execute on function public.open_account_after_reversal(uuid, text) from public, anon, authenticated;
comment on function public.open_account_after_reversal(uuid, text) is
  'Internal: lifts the bans that came from reversed records about abuse images (S1-E10-29).';

/**
 * abuse_image_reversal_text: what the member reads, in Romanian or English (written_language_for()).
 *
 * Input: the reversal, once it is carried out. Returns: the sentences that fit, one paragraph each. It
 * never says whether the police were told (Nora, 23 Dec 2026). Internal: tell_member_about_reversal().
 */
create function public.abuse_image_reversal_text(reversal public.abuse_image_reversals)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  with words as (
    select (texts.value -> coalesce(public.written_language_for(profiles.locale), 'ro')) as own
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
revoke execute on function public.abuse_image_reversal_text(public.abuse_image_reversals) from public, anon, authenticated;
comment on function public.abuse_image_reversal_text(public.abuse_image_reversals) is
  'Internal: what the member reads about a reversed decision, in their language (S1-E10-29).';

/**
 * answer_reversed_appeals: accepts the open appeals about the case with the member's text.
 *
 * Inputs: the reversal, the text. Returns: how many were open. A person who can't sign in gets the answer by
 * email, as for every appeal (S1-E10-30). Internal: tell_member_about_reversal().
 */
create function public.answer_reversed_appeals(reversal public.abuse_image_reversals, member_text text)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  appeal public.appeals;
  answered integer := 0;
begin
  for appeal in
    select appeals.* from public.appeals
    join public.statements_of_reasons on statements_of_reasons.id = appeals.statement_id
    where statements_of_reasons.case_id = reversal.case_id and appeals.status = 'open'
    for update of appeals
  loop
    update public.appeals set status = 'overturned', decided_by_user_id = (select auth.uid()), decided_at = now(),
      decision_note = 'The decision was reversed on the case page.', message_to_person = member_text,
      decided_by_original_decider = coalesce(appeal.original_decider_user_id = (select auth.uid()), false)
    where id = appeal.id;
    perform public.notify(appeal.user_id, 'appeal_decided', null,
      jsonb_build_object('appeal_id', appeal.id, 'statement_id', appeal.statement_id));
    -- The account may still be closed for something else, so the answer also goes by email then.
    if appeal.recorded_by_user_id is not null or reversal.account_opened is false then
      perform public.queue_appeal_outcome(appeal);
    end if;
    answered := answered + 1;
  end loop;
  return answered;
end;
$$;
revoke execute on function public.answer_reversed_appeals(public.abuse_image_reversals, text) from public, anon, authenticated;
comment on function public.answer_reversed_appeals(public.abuse_image_reversals, text) is
  'Internal: accepts the open appeals about a reversed decision (S1-E10-29; DSA art. 20).';

/**
 * tell_member_about_reversal: the member's answer.
 *
 * Input: the reversal, once it is carried out. An open appeal gets it as its answer. Without one, the same
 * words arrive as a message from the moderation team, which the member can answer (S1-E10-11). A notice
 * about the first decision that hasn't left yet never leaves (GDPR art. 5(1)(d)).
 * Internal: carry_out_abuse_image_reversal().
 */
create function public.tell_member_about_reversal(reversal public.abuse_image_reversals)
returns void
language plpgsql
security definer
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
  select (texts.value -> coalesce(public.written_language_for(profiles.locale), 'ro')) ->> 'subject'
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
revoke execute on function public.tell_member_about_reversal(public.abuse_image_reversals) from public, anon, authenticated;
comment on function public.tell_member_about_reversal(public.abuse_image_reversals) is
  'Internal: tells the member that a decision about an abuse image was reversed (S1-E10-29).';

/**
 * police_wait_runs_until: the day until which the police asked us to tell the member nothing.
 * Input: the case. Returns: the day, that day included; null when no request runs. Internal: the reversal
 * and its page.
 */
create function public.police_wait_runs_until(target_case_id uuid)
returns date
language sql
stable
security definer
set search_path = ''
as $$
  select notices.police_hold_until from public.abuse_image_notices as notices
  where notices.case_id = target_case_id and notices.sent_at is null
    and notices.police_hold_until >= (now() at time zone 'Europe/Bucharest')::date;
$$;
revoke execute on function public.police_wait_runs_until(uuid) from public, anon, authenticated;
comment on function public.police_wait_runs_until(uuid) is
  'Internal: until when the police asked us to wait with the notice about a suspected abuse image (S1-E10-29).';

/**
 * refuse_reversal_before_police: "someone else used the account" waits for the police.
 *
 * Inputs: the case and the outcome. The picture is then still a case for the police, and its uploader may
 * read the account, so the member's answer leaves only when the report is logged and no request to wait
 * runs (Nora, SAFETY, 23 Dec 2026). The other outcome is never refused: there was no crime.
 * Raises: check_violation with the hint 'police_first'. Internal: asking for a reversal and carrying it
 * out, so a request that waited for its confirmation is checked again.
 */
create function public.refuse_reversal_before_police(target_case_id uuid, outcome text)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if outcome = 'other_uploader' and (not public.is_reported_to_police(target_case_id)
      or public.police_wait_runs_until(target_case_id) is not null) then
    raise exception 'The police come first.' using errcode = 'check_violation', hint = 'police_first';
  end if;
end;
$$;
revoke execute on function public.refuse_reversal_before_police(uuid, text) from public, anon, authenticated;
comment on function public.refuse_reversal_before_police(uuid, text) is
  'Internal: a reversal because someone else used the account waits for the police report (S1-E10-29).';

/**
 * carry_out_abuse_image_reversal: does everything in one transaction, or nothing.
 *
 * Inputs: the reversal, already checked and locked; whether the first decider confirms alone.
 * Raises: insufficient_privilege (not_picture_reviewer) for a case that is still open, when the person may
 * not decide pictures: a match by the picture check that nobody decided yet is decided here too; and
 * check_violation (police_first), see refuse_reversal_before_police().
 * Internal: the two functions staff call.
 */
create function public.carry_out_abuse_image_reversal(reversal public.abuse_image_reversals, is_alone boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- Fixed words: the log can't be changed later, so it never repeats what staff typed.
  log_reason constant text := 'The decision about the picture was reversed.';
  found public.abuse_image_evidence;
  target public.cases;
begin
  -- Step 0: the police come first. A request to wait can't be written while this runs.
  perform 1 from public.abuse_image_notices where case_id = reversal.case_id for update;
  perform public.refuse_reversal_before_police(reversal.case_id, reversal.outcome);
  update public.abuse_image_reversals set (police_wait_until, police_wait_name, police_wait_reference) =
    (select notices.police_hold_until, notices.police_hold_name, notices.police_hold_reference
     from public.abuse_image_notices as notices where notices.case_id = reversal.case_id)
  where id = reversal.id;
  -- Step 1: the mark comes first, so the guards let the next steps through.
  update public.abuse_image_evidence set reversal_outcome = reversal.outcome, reversed_at = now()
    where case_id = reversal.case_id returning * into found;
  select * into target from public.cases where id = reversal.case_id for update;
  if target.status = 'open' then
    perform public.decide_case(target,
      case when reversal.outcome = 'not_abuse_image' then 'no_action' else 'remove' end::public.moderation_action,
      log_reason, null, null, false);
  end if;
  -- Step 2: the picture, the account and the record.
  update public.abuse_image_reversals set
    confirmed_by_user_id = (select auth.uid()), confirmed_at = now(), confirmed_alone = is_alone,
    picture_returned = reversal.outcome = 'not_abuse_image'
      and public.return_cleared_picture(found.picture_id, log_reason),
    account_opened = public.open_account_after_reversal(reversal.user_id, log_reason),
    -- A request to wait means that they know the case, also when nobody ticked the report.
    police_to_tell = public.is_reported_to_police(reversal.case_id) or police_wait_until is not null
  where id = reversal.id returning * into reversal;
  perform public.clear_abuse_image_record(found.id);
  -- Step 3: the member, then the staff log: who, when and which case.
  perform public.tell_member_about_reversal(reversal);
  perform public.log_staff_action('safeguarding.decision_reversed', 'cases', reversal.case_id::text,
    reversal.user_id, log_reason, null,
    jsonb_build_object('case_reference', target.reference, 'outcome', reversal.outcome,
      'asked_by', reversal.asked_by_user_id, 'confirmed_alone', is_alone,
      'account_opened', reversal.account_opened, 'police_to_tell', reversal.police_to_tell));
end;
$$;
revoke execute on function public.carry_out_abuse_image_reversal(public.abuse_image_reversals, boolean) from public, anon, authenticated;
comment on function public.carry_out_abuse_image_reversal(public.abuse_image_reversals, boolean) is
  'Internal: carries out a reversal in one transaction (S1-E10-29).';


/* ---------- 4. What safeguarding staff call ---------- */

/** require_safeguarding: refuses anyone without the safeguarding permission. Internal: the functions below. */
create function public.require_safeguarding()
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.staff_may('safeguarding', 'act') then
    raise exception 'Only safeguarding staff can do this.' using errcode = 'insufficient_privilege';
  end if;
end;
$$;
revoke execute on function public.require_safeguarding() from public, anon, authenticated;
comment on function public.require_safeguarding() is 'Internal: refuses anyone without the safeguarding permission (S1-E10-29).';

/**
 * admin_reverse_abuse_image_decision: asks for the reversal, and carries it out when no one must confirm.
 *
 * Inputs: the case, the outcome ('not_abuse_image' or 'other_uploader') and the reason, up to 1,000
 * characters. Returns: 'done', or 'waiting' when the caller made the first decision and another active
 * person with the permission exists: that person confirms.
 * Raises: insufficient_privilege without the permission; no_data_found without a standing record;
 * check_violation for a missing outcome or reason, when a request already waits, and with the hint
 * 'police_first' while the police come first (refuse_reversal_before_police()).
 * Called by: the case page (AbuseImageReversal).
 */
create function public.admin_reverse_abuse_image_decision(target_case_id uuid, outcome text, reason_given text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  found public.abuse_image_evidence;
  reversal public.abuse_image_reversals;
  is_first_decider boolean;
begin
  -- Step 1: who may, a record that stands, and both answers.
  perform public.require_safeguarding();
  select * into found from public.abuse_image_evidence as evidence
    where evidence.case_id = target_case_id and evidence.reversal_outcome is null for update;
  if found.id is null then
    raise exception 'This case has no decision to reverse.' using errcode = 'no_data_found';
  end if;
  if admin_reverse_abuse_image_decision.outcome is null
     or admin_reverse_abuse_image_decision.outcome not in ('not_abuse_image', 'other_uploader')
     or btrim(coalesce(reason_given, '')) = '' or char_length(reason_given) > 1000 then
    raise exception 'Choose what was wrong and write why.' using errcode = 'check_violation';
  end if;
  if exists (select 1 from public.abuse_image_reversals where case_id = target_case_id) then
    raise exception 'A reversal of this decision already waits.' using errcode = 'check_violation';
  end if;
  perform public.refuse_reversal_before_police(target_case_id, admin_reverse_abuse_image_decision.outcome);
  insert into public.abuse_image_reversals (user_id, case_id, outcome, reason, asked_by_user_id)
  values (found.user_id, target_case_id, admin_reverse_abuse_image_decision.outcome, btrim(reason_given), caller_id)
  returning * into reversal;
  -- Step 2: the first decider never confirms alone while someone else could (Nora, 23 Dec 2026).
  is_first_decider := public.is_first_abuse_image_decider(target_case_id, caller_id);
  if is_first_decider and public.other_safeguarding_person_exists(caller_id) then
    perform public.log_staff_action('safeguarding.reversal_asked', 'cases', target_case_id::text, found.user_id,
      'A reversal of the decision waits for another person.', null,
      jsonb_build_object('case_reference', found.case_reference, 'outcome', reversal.outcome));
    return 'waiting';
  end if;
  -- Step 3: nobody has to confirm.
  perform public.carry_out_abuse_image_reversal(reversal, is_first_decider);
  return 'done';
end;
$$;
revoke execute on function public.admin_reverse_abuse_image_decision(uuid, text, text) from public, anon;
grant execute on function public.admin_reverse_abuse_image_decision(uuid, text, text) to authenticated;
comment on function public.admin_reverse_abuse_image_decision(uuid, text, text) is
  'Safeguarding staff: reverses a decision about a suspected sexual image of a child, or asks another person to confirm (S1-E10-29).';

/**
 * waiting_abuse_image_reversal: the request that waits for a case, locked.
 * Input: the case. Returns: the request. Raises: insufficient_privilege without the permission,
 * no_data_found when none waits. Internal: confirm and withdraw.
 */
create function public.waiting_abuse_image_reversal(target_case_id uuid)
returns public.abuse_image_reversals
language plpgsql
security definer
set search_path = ''
as $$
declare
  reversal public.abuse_image_reversals;
begin
  perform public.require_safeguarding();
  select * into reversal from public.abuse_image_reversals
    where case_id = target_case_id and confirmed_at is null for update;
  if reversal.id is null then
    raise exception 'No reversal waits for this case.' using errcode = 'no_data_found';
  end if;
  return reversal;
end;
$$;
revoke execute on function public.waiting_abuse_image_reversal(uuid) from public, anon, authenticated;
comment on function public.waiting_abuse_image_reversal(uuid) is
  'Internal: the reversal that waits for a case (S1-E10-29).';

/**
 * admin_confirm_abuse_image_reversal: another person confirms the reversal, and it happens.
 *
 * Input: the case. Returns: true. Raises: insufficient_privilege without the permission, and with the hint
 * 'other_person_confirms' for the person who asked, while someone else could; no_data_found when none
 * waits; check_violation with the hint 'police_first' while the police come first. When nobody else is left, the person who asked confirms alone and the log says so.
 * Called by: the case page (AbuseImageReversal).
 */
create function public.admin_confirm_abuse_image_reversal(target_case_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  reversal public.abuse_image_reversals := public.waiting_abuse_image_reversal(target_case_id);
begin
  if reversal.asked_by_user_id = caller_id and public.other_safeguarding_person_exists(caller_id) then
    raise exception 'Another person confirms this reversal.' using errcode = 'insufficient_privilege',
      hint = 'other_person_confirms';
  end if;
  perform public.carry_out_abuse_image_reversal(reversal, reversal.asked_by_user_id = caller_id);
  return true;
end;
$$;
revoke execute on function public.admin_confirm_abuse_image_reversal(uuid) from public, anon;
grant execute on function public.admin_confirm_abuse_image_reversal(uuid) to authenticated;
comment on function public.admin_confirm_abuse_image_reversal(uuid) is
  'Safeguarding staff: confirms a reversal that someone else asked for (S1-E10-29).';

/**
 * admin_withdraw_abuse_image_reversal: the request goes and the first decision stands.
 *
 * Input: the case. Returns: true. Either person may do it; the staff log keeps that it was asked and
 * withdrawn. Raises: as waiting_abuse_image_reversal(). Called by: the case page (AbuseImageReversal).
 */
create function public.admin_withdraw_abuse_image_reversal(target_case_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  reversal public.abuse_image_reversals := public.waiting_abuse_image_reversal(target_case_id);
begin
  delete from public.abuse_image_reversals where id = reversal.id;
  perform public.log_staff_action('safeguarding.reversal_withdrawn', 'cases', target_case_id::text,
    reversal.user_id, 'The decision stands.', null, jsonb_build_object('outcome', reversal.outcome));
  return true;
end;
$$;
revoke execute on function public.admin_withdraw_abuse_image_reversal(uuid) from public, anon;
grant execute on function public.admin_withdraw_abuse_image_reversal(uuid) to authenticated;
comment on function public.admin_withdraw_abuse_image_reversal(uuid) is
  'Safeguarding staff: keeps the first decision and drops a waiting reversal (S1-E10-29).';

/**
 * admin_log_reversal_told_police: the day staff told the police that the decision changed (GDPR art. 19).
 *
 * Inputs: the case and the day, today or earlier, never before the reversal. Returns: true.
 * Raises: insufficient_privilege without the permission; check_violation for a wrong day or when there is
 * nothing to tell. Called by: the case page (AbuseImageReversal).
 */
create function public.admin_log_reversal_told_police(target_case_id uuid, told_on date)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  reversal public.abuse_image_reversals;
begin
  perform public.require_safeguarding();
  select * into reversal from public.abuse_image_reversals
    where case_id = target_case_id and police_to_tell and police_told_on is null for update;
  if reversal.id is null then
    raise exception 'There is nothing to tell the police.' using errcode = 'check_violation';
  end if;
  if told_on is null or told_on > (now() at time zone 'Europe/Bucharest')::date
     or told_on < (reversal.confirmed_at at time zone 'Europe/Bucharest')::date then
    raise exception 'Write the day the police were told.' using errcode = 'check_violation',
      hint = 'police_told_day_wrong';
  end if;
  update public.abuse_image_reversals
    set police_told_on = told_on, police_told_by_user_id = (select auth.uid()) where id = reversal.id;
  perform public.log_staff_action('safeguarding.police_told_of_reversal', 'cases', target_case_id::text,
    reversal.user_id, null, null, jsonb_build_object('told_on', told_on));
  return true;
end;
$$;
revoke execute on function public.admin_log_reversal_told_police(uuid, date) from public, anon;
grant execute on function public.admin_log_reversal_told_police(uuid, date) to authenticated;
comment on function public.admin_log_reversal_told_police(uuid, date) is
  'Safeguarding staff: logs the day the police were told that a decision changed (S1-E10-29).';

/**
 * admin_abuse_image_reversal: what the case page shows about reversing the decision.
 *
 * Input: the case. Returns: null for a case that never had a record; else state ('standing', 'waiting' or
 * 'done'), needsOtherPerson (the caller made the first decision and someone else must confirm), mayConfirm,
 * otherCases (references of other records that stand about the account), outcome, reason, askedBy, askedAt,
 * confirmedBy, confirmedAt, confirmedAlone, pictureReturned, accountOpened, keptForPolice (the record waits
 * for the end of a hold), policeToTell, policeToldOn, reportedToPolice, policeWaitUntil (the police ask us to
 * wait today), and policeWaited (after a reversal: until, name and reference of the request to wait that the
 * notice carried, or null).
 * Raises: insufficient_privilege without the safeguarding permission.
 * Called by: the case page (AbuseImageReversal).
 */
create function public.admin_abuse_image_reversal(target_case_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  target public.cases;
  found public.abuse_image_evidence;
  reversal public.abuse_image_reversals;
begin
  if not public.staff_may('safeguarding', 'view') then
    raise exception 'Only safeguarding staff can see this.' using errcode = 'insufficient_privilege';
  end if;
  select * into target from public.cases where id = target_case_id;
  select * into found from public.abuse_image_evidence where case_id = target_case_id;
  select * into reversal from public.abuse_image_reversals where case_id = target_case_id;
  if found.id is null and reversal.id is null then
    return null;
  end if;
  return jsonb_build_object(
    'state', case when reversal.id is null then 'standing' when reversal.confirmed_at is null then 'waiting' else 'done' end,
    'needsOtherPerson', public.is_first_abuse_image_decider(target_case_id, caller_id)
      and public.other_safeguarding_person_exists(caller_id),
    'mayConfirm', reversal.id is not null and reversal.confirmed_at is null
      and (reversal.asked_by_user_id <> caller_id or not public.other_safeguarding_person_exists(caller_id)),
    'otherCases', (select coalesce(jsonb_agg(other.case_reference order by other.reported_at), '[]'::jsonb)
      from public.abuse_image_evidence as other
      where other.user_id = target.user_id and other.reversal_outcome is null
        and other.case_id is distinct from target_case_id),
    'outcome', reversal.outcome, 'reason', reversal.reason,
    'askedBy', (select handle from public.profiles where id = reversal.asked_by_user_id),
    'askedAt', reversal.asked_at,
    'confirmedBy', (select handle from public.profiles where id = reversal.confirmed_by_user_id),
    'confirmedAt', reversal.confirmed_at, 'confirmedAlone', coalesce(reversal.confirmed_alone, false),
    'pictureReturned', coalesce(reversal.picture_returned, false),
    'accountOpened', reversal.account_opened,
    'keptForPolice', coalesce(found.reversal_outcome = 'not_abuse_image', false),
    'policeToTell', coalesce(reversal.police_to_tell, false), 'policeToldOn', reversal.police_told_on,
    'reportedToPolice', public.is_reported_to_police(target_case_id),
    'policeWaitUntil', public.police_wait_runs_until(target_case_id),
    'policeWaited', case when reversal.police_wait_until is not null then jsonb_build_object('until',
      reversal.police_wait_until, 'name', reversal.police_wait_name, 'reference', reversal.police_wait_reference) end);
end;
$$;
revoke execute on function public.admin_abuse_image_reversal(uuid) from public, anon;
grant execute on function public.admin_abuse_image_reversal(uuid) to authenticated;
comment on function public.admin_abuse_image_reversal(uuid) is
  'Safeguarding staff: what the case page shows about reversing a decision (S1-E10-29).';

/**
 * admin_open_abuse_image_reversals: what waits on Today: a reversal to confirm, or the police to tell.
 *
 * Returns: one row for each, oldest first, with task ('confirm', 'wait' for the person who asked, or
 * 'police'). Raises: insufficient_privilege without the safeguarding permission; Today asks for every staff
 * member and then shows nothing. Called by: Today in the staff area (OpenReversals).
 */
create function public.admin_open_abuse_image_reversals()
returns table (case_id uuid, case_reference text, task text)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not coalesce(public.staff_may('safeguarding', 'view'), false) then
    raise exception 'Only staff with the safeguarding permission see this.' using errcode = 'insufficient_privilege';
  end if;
  return query
  select reversals.case_id, cases.reference,
    case when reversals.confirmed_at is not null then 'police'
         when reversals.asked_by_user_id = (select auth.uid())
           and public.other_safeguarding_person_exists((select auth.uid())) then 'wait'
         else 'confirm' end
  from public.abuse_image_reversals as reversals
  join public.cases on cases.id = reversals.case_id
  where reversals.confirmed_at is null or (reversals.police_to_tell and reversals.police_told_on is null)
  order by reversals.asked_at;
end;
$$;
revoke execute on function public.admin_open_abuse_image_reversals() from public, anon;
grant execute on function public.admin_open_abuse_image_reversals() to authenticated;
comment on function public.admin_open_abuse_image_reversals() is
  'Safeguarding staff: reversals to confirm, and police to tell, for Today (S1-E10-29).';


/* ---------- 5. The file, the hold and the staff log ---------- */

/**
 * storage_files_to_sweep: the files the nightly sweep deletes (S1-E13-04).
 *
 * Input: how many at most. Returns: bucket and name. Changed here: the file of a picture that staff cleared
 * stays, also while a police request keeps the record (found by Bella, 23 Dec 2026; S1-E10-29).
 * Called by: the storage sweep's edge function.
 */
create or replace function public.storage_files_to_sweep(max_files integer DEFAULT 500)
returns TABLE(bucket_id text, name text)
language sql
stable
security definer
set search_path = ''
as $$
  select objects.bucket_id, objects.name from storage.objects
  where (
      objects.created_at < now() - make_interval(hours => public.keep_setting('storage_sweep_grace_hours', 24))
      and (
        (objects.bucket_id in ('covers', 'avatars', 'chapter-images', 'atlas-images',
                               'quote-card-pictures', 'signature-pictures', 'space-banners')
          and not exists (select 1 from public.picture_checks
                          where picture_checks.bucket = objects.bucket_id
                            and picture_checks.path = objects.name))
        or (objects.bucket_id = 'exports'
          and not exists (select 1 from public.exports
                          where exports.file_name = objects.name
                            and (exports.state = 'building'
                                 or (exports.state = 'ready' and exports.expires_at > now()))))
        or (objects.bucket_id = 'teacher-proofs'
          and not exists (select 1 from public.teacher_checks
                          where teacher_checks.proof_path = objects.name
                            and teacher_checks.decided_at is null))
        -- NEWLOOK-13b: a card file no card shows, past its 30 days if it was replaced.
        or (objects.bucket_id = 'link-cards'
          and not exists (select 1 from public.link_cards where link_cards.file_path = objects.name)
          and not exists (select 1 from public.link_cards
                          where link_cards.previous_file_path = objects.name
                            and link_cards.replaced_at > now() - make_interval(
                              days => public.keep_setting('link_card_keep_days', 30))))))
    -- A proof of age that no check holds goes after one hour (DIDIT-1b).
    or (objects.bucket_id = 'age-proofs'
        and objects.created_at < now() - interval '1 hour'
        and not exists (select 1 from public.age_proof_files
                        where age_proof_files.object_name = objects.name))
    -- A suspected abuse image goes at once, whatever its age (ADMIN-2e2b).
    or exists (select 1 from public.picture_checks
               join public.abuse_image_evidence on abuse_image_evidence.picture_id = picture_checks.id
               where picture_checks.bucket = objects.bucket_id and picture_checks.path = objects.name
                 -- Never the file of a picture that turned out to be fine (S1-E10-29).
                 and not public.abuse_image_is_cleared(picture_checks))
  order by objects.created_at
  limit least(greatest(max_files, 1), 1000);
$$;

/**
 * admin_set_evidence_hold: puts a legal hold on the record, with the police request behind it, or lifts it
 * (ADMIN-2e2b, S1-E10-23).
 *
 * Inputs: the record, on or off, why, and the request (day, who, reference) whole or not at all.
 * Returns: true. Raises: insufficient_privilege without the safeguarding permission; check_violation without
 * a reason or with half a request. Changed here: a reversed record is deleted once no request holds it.
 * Called by: the evidence panel on the case page.
 */
create or replace function public.admin_set_evidence_hold(evidence_id uuid, should_hold boolean, reason_given text, police_requested_on date DEFAULT NULL::date, police_name text DEFAULT NULL::text, police_reference text DEFAULT NULL::text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  found public.abuse_image_evidence := public.safeguarding_evidence_target(evidence_id);
  has_request boolean := police_requested_on is not null or btrim(coalesce(police_name, '')) <> ''
    or btrim(coalesce(police_reference, '')) <> '';
begin
  if btrim(coalesce(reason_given, '')) = '' or char_length(reason_given) > 1000 then
    raise exception 'Write why.' using errcode = 'check_violation';
  end if;
  -- A police request is recorded whole or not at all; only then does the hold keep the addresses.
  if has_request and (not should_hold or police_requested_on is null or police_requested_on > current_date
      or btrim(coalesce(police_name, '')) = '' or char_length(police_name) > 200
      or btrim(coalesce(police_reference, '')) = '' or char_length(police_reference) > 200) then
    raise exception 'Write who asked, their reference and the day they asked.' using errcode = 'check_violation',
      hint = 'police_request_incomplete';
  end if;
  update public.abuse_image_evidence
    set legal_hold = should_hold, legal_hold_reason = case when should_hold then btrim(reason_given) end,
      police_requested_on = admin_set_evidence_hold.police_requested_on,
      police_request_name = nullif(btrim(coalesce(police_name, '')), ''),
      police_request_reference = nullif(btrim(coalesce(police_reference, '')), '')
    where id = found.id;
  perform public.log_staff_action(
    case when should_hold then 'safeguarding.legal_hold_set' else 'safeguarding.legal_hold_lifted' end,
    'abuse_image_evidence', found.id::text, found.user_id, btrim(reason_given),
    jsonb_build_object('legal_hold', found.legal_hold), jsonb_build_object('legal_hold', should_hold, 'has_police_request', has_request));
  -- A record that only waited for the police goes with its hold (S1-E10-29).
  perform public.clear_abuse_image_record(found.id);
  return true;
end;
$$;

/**
 * record_abuse_image_evidence: saves the record and starts the deletion of the file (ADMIN-2e2b, S1-E10-23).
 *
 * Inputs: the picture, its case, how it was found, the description for the police and who wrote it.
 * Returns: the record's ID. Changed here: the staff log gets fixed words, never the description.
 * Internal: record_picture_check() and admin_reject_abuse_image().
 */
create or replace function public.record_abuse_image_evidence(picture public.picture_checks, found_case public.cases, found_by text, description_text text, described_by uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  evidence_id uuid;
begin
  -- Step 1: the evidence row, kept 5 years (setting abuse_image_evidence_keep_years).
  insert into public.abuse_image_evidence (user_id, case_id, case_reference, picture_id, picture_kind,
      uploaded_at, source, file_sha256, uploader_ip_scrambled, uploader_ip_period, description,
      described_by_user_id, keep_until)
  values (picture.user_id, found_case.id, found_case.reference, picture.id, picture.kind, picture.created_at,
      found_by, picture.file_sha256, picture.uploader_ip_scrambled, picture.uploader_ip_period,
      btrim(description_text), described_by,
      now() + make_interval(years => public.keep_setting('abuse_image_evidence_keep_years', 5)))
  on conflict (picture_id) do update set
    description = excluded.description,
    described_by_user_id = excluded.described_by_user_id
  returning id into evidence_id;
  -- Step 2: the file is never kept, so nothing preserves it any more (replaces S1-E10-10's six months).
  update public.picture_checks set preserve_until = null where id = picture.id;
  -- Step 3: the addresses we still hold, when a person confirmed it (S1-E10-23); before any ban,
  -- which deletes the sessions.
  if found_by = 'moderator' then
    perform public.keep_abuse_image_addresses(evidence_id);
  end if;
  -- Step 4: start the storage sweep now; it lists this file at once (storage_files_to_sweep).
  perform public.run_storage_sweep();
  -- Step 5: the audit log, when a staff member decided it (a match is the check's own doing). Never the
  -- description: the log can't be changed, so a reversal couldn't delete it (S1-E10-29).
  if public.is_staff_session() then
    perform public.log_staff_action('safeguarding.abuse_image_evidence_kept', 'abuse_image_evidence',
      evidence_id::text, picture.user_id, 'The record of a suspected sexual image of a child was saved.', null,
      jsonb_build_object('case_reference', found_case.reference, 'source', found_by,
                         'has_hash', picture.file_sha256 is not null,
                         'has_scrambled_ip', picture.uploader_ip_scrambled is not null));
  end if;
  return evidence_id;
end;
$$;

/**
 * admin_describe_abuse_image: changes the description for the police (ADMIN-2e2b).
 *
 * Inputs: the record, the words (up to 500 characters). Returns: true. Raises: insufficient_privilege
 * without the safeguarding permission; check_violation without words. Changed here: the staff log says that
 * the description changed, never what it says. Called by: the evidence panel on the case page.
 */
create or replace function public.admin_describe_abuse_image(evidence_id uuid, description_text text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  found public.abuse_image_evidence := public.safeguarding_evidence_target(evidence_id);
begin
  if btrim(coalesce(description_text, '')) = '' or char_length(description_text) > 500 then
    raise exception 'Describe the image in a few words.' using errcode = 'check_violation';
  end if;
  update public.abuse_image_evidence
    set description = btrim(description_text), described_by_user_id = (select auth.uid())
    where id = found.id;
  -- That it changed, never the words (S1-E10-29).
  perform public.log_staff_action('safeguarding.abuse_image_described', 'abuse_image_evidence', found.id::text,
    found.user_id, 'The description for the police was changed.');
  return true;
end;
$$;

/**
 * picture_item_content: what a case and the evidence pack show about a picture (S1-E10-05, S1-E10-23).
 *
 * Input: the picture. Returns: its details with the record, if any. Changed here: the pack says when the
 * decision was reversed and why, and the note about another case's address is true when one of two
 * addresses is held here (Sam, SECURITY, 23 Dec 2026). Internal: reportable_item_content() and the pack.
 */
create or replace function public.picture_item_content(picture_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('kind', picture_checks.kind, 'bucket', picture_checks.bucket,
      'path', picture_checks.path, 'flags', picture_checks.flags, 'uploaded_at', picture_checks.created_at,
      'checked_at', picture_checks.checked_at, 'file_sha256', picture_checks.file_sha256,
      'abuse_image_evidence', (select jsonb_build_object('source', evidence.source,
          'reported_at', evidence.reported_at, 'file_sha256', evidence.file_sha256,
          'uploader_ip_scrambled', evidence.uploader_ip_scrambled, 'uploader_ip_period', evidence.uploader_ip_period,
          'description', evidence.description, 'keep_until', evidence.keep_until,
          'legal_hold', evidence.legal_hold,
          'addresses', public.abuse_image_addresses_of(evidence.id),
          'addresses_note', 'This record lacks an address. Case '
            || public.other_abuse_image_address_case(evidence.id) || ' holds one for this account.',
          'reversed_at', evidence.reversed_at,
          'reversal_note', case evidence.reversal_outcome
            when 'other_uploader' then 'The account holder did not upload it.'
            when 'not_abuse_image' then 'The decision was reversed: not a sexual image of a child.' end)
        from public.abuse_image_evidence as evidence where evidence.picture_id = picture_checks.id))
  from public.picture_checks where picture_checks.id = picture_item_content.picture_id;
$$;

/**
 * admin_abuse_image_evidence: the record on a safeguarding case (ADMIN-2e2b, S1-E10-18, S1-E10-23).
 *
 * Input: the case. Returns: the record, or null without one; every opening is logged. Changed here: adds
 * reversalOutcome and reversedAt. Raises: insufficient_privilege without the safeguarding permission.
 * Called by: the evidence panel on the case page.
 */
create or replace function public.admin_abuse_image_evidence(target_case_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  found public.abuse_image_evidence;
begin
  if not public.staff_may('safeguarding', 'view') then
    raise exception 'Only safeguarding staff can see this.' using errcode = 'insufficient_privilege';
  end if;
  select * into found from public.abuse_image_evidence where abuse_image_evidence.case_id = target_case_id;
  if found.id is null then
    return null;
  end if;
  -- Every opening of the record is logged (Nora, 23 Dec 2026; S1-E10-18).
  perform public.log_staff_action('safeguarding.abuse_image_evidence_viewed', 'abuse_image_evidence',
    found.id::text, found.user_id);
  return (select jsonb_build_object(
      'id', evidence.id, 'source', evidence.source, 'uploadedAt', evidence.uploaded_at,
      'reportedAt', evidence.reported_at, 'fileSha256', evidence.file_sha256,
      'hasScrambledIp', evidence.uploader_ip_scrambled is not null, 'ipPeriod', evidence.uploader_ip_period,
      'description', evidence.description,
      'describedBy', (select profiles.handle from public.profiles where profiles.id = evidence.described_by_user_id),
      'keepUntil', evidence.keep_until, 'legalHold', evidence.legal_hold,
      'legalHoldReason', evidence.legal_hold_reason,
      'policeRequest', case when evidence.police_requested_on is not null then jsonb_build_object(
        'requestedOn', evidence.police_requested_on, 'name', evidence.police_request_name,
        'reference', evidence.police_request_reference) end,
      'addressesUntil', evidence.reported_at + public.abuse_image_address_keep_time(),
      'addressesHeld', public.abuse_image_addresses_held(evidence),
      'addressesInCase', public.other_abuse_image_address_case(evidence.id),
      'addresses', public.abuse_image_addresses_of(evidence.id),
      'reversalOutcome', evidence.reversal_outcome, 'reversedAt', evidence.reversed_at,
      'accountClosed', (public.active_sanction(evidence.user_id, 'ban')).id is not null,
      'uploaderIsStaff', exists (select 1 from public.staff_roles where staff_roles.user_id = evidence.user_id),
      'policeReported', public.is_reported_to_police(evidence.case_id),
      'notice', (select jsonb_build_object('isWaiting', notices.sent_at is null, 'dueAt', notices.due_at,
                   'sentAt', notices.sent_at, 'policeHoldUntil', notices.police_hold_until,
                   'policeHoldName', notices.police_hold_name, 'policeHoldReference', notices.police_hold_reference)
                 from public.abuse_image_notices as notices where notices.case_id = evidence.case_id),
      'uploaderLocale', (select profiles.locale from public.profiles where profiles.id = evidence.user_id))
    from public.abuse_image_evidence as evidence where evidence.id = found.id);
end;
$$;

/**
 * data_export_held_tables: every staff table with a user_id, and whether the data copy holds it (QA-7).
 *
 * Returns: one row for each table, with the reason when it is left out. Changed here: adds
 * abuse_image_reversals. Database test 298 fails when a table is missing. Raises: nothing.
 * Called by: export_held_about_of() and test 298.
 */
create or replace function public.data_export_held_tables()
returns TABLE(table_name text, is_included boolean, why_left_out text)
language sql
immutable
set search_path = ''
as $$
  values
    ('abuse_image_evidence', false, 'evidence kept for the police about a suspected child abuse image; handing it out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('abuse_image_addresses', false, 'the sign-up and session addresses kept for the police with the evidence above, for 12 months; handing them out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('abuse_image_notices', false, 'a notice that waits until the police report about a suspected child abuse image is logged; naming it before then could harm an investigation (GDPR art. 23; lawyer to check), and once it leaves the person has it as a statement of reasons, which is included'),
    ('abuse_image_reversals', false, 'staff''s own words about a reversed decision on a suspected child abuse image; they can name another person or the police (GDPR art. 15(4) and 23; lawyer to check), and the person reads the outcome in the answer they get'),
    ('account_staff_notes', false, 'staff notes can name other people (a reporter, a linked account) or a safeguarding concern, so they are not in the automatic file; when the person asks for their data, staff copy the notes in by hand after taking out other people''s details (GDPR art. 15(4) and art. 23; lawyer to check)'),
    ('audit_log', false, 'the record of what staff did; the changes it records about the person are in the groups below'),
    ('banned_account_copy_links', false, 'when the link to this copy left, was opened and whether staff checked it first; telling the person about the check could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('brand_assets', false, 'user_id is the staff member who chose a logo, not data about their account'),
    ('case_account_links', false, 'a moderator''s note that two accounts may be one person, kept to spot banned accounts coming back; telling the person would defeat it (GDPR art. 23; lawyer to check)'),
    ('case_actions', false, 'user_id is the staff member who decided; the decisions reach the person as statements of reasons, which are included'),
    ('cases', false, 'open moderation cases; decisions reach the person as statements of reasons, which are included, and an open case may be held back while it is looked into (GDPR art. 23; lawyer to check)'),
    ('compliance_log_entries', false, 'user_id is the staff member who logged an authority order, not data about their account'),
    ('copied_work_notes', true, null),
    ('data_requests', true, null),
    ('featured_picks', false, 'user_id is the staff member who picked a story for Featured this week, not data about their account; the writer is told by a notification, which is in their export'),
    ('guide_reviews', false, 'user_id is the staff member who asked for a guide''s review, not data about their account; the guide itself is staff-written site copy'),
    ('interface_text_overrides', false, 'user_id is the admin who edited interface text, not data about their account'),
    ('list_page_backgrounds', false, 'user_id is the admin who chose a genre or tag page background, not data about their account'),
    ('list_page_lines', false, 'user_id is the admin who wrote the line under a genre or tag page''s title, not data about their account'),
    ('moderated_items', true, null),
    ('on_call_rota', true, null),
    ('page_search_overrides', false, 'user_id is the admin who wrote a page''s search title and description, not data about their account'),
    ('profile_staff_changes', false, 'each change staff made to the member''s details reaches them as a notification naming the detail and quoting the reason, which is in their export; the record itself also holds the staff member''s user ID and the old value, which the audit log keeps too'),
    ('prompt_picks', false, 'user_id is the staff member who chose a story for Prompt picks, not data about their account; the pick itself shows on the Writers'' hub, and the writer''s story is in their own export'),
    ('removed_passages', false, 'the exact words staff removed, which may be someone else''s personal data removed to protect them; the removal itself is in story_revisions'),
    ('safeguarding_referrals', false, 'referrals to the police or a prosecutor; handing them out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('sanctions', true, null),
    ('sign_up_ips', true, null),
    ('staff_custom_role_areas', false, 'user_id is the admin who set an area in a custom role, not data about their account'),
    ('staff_custom_role_holders', true, null),
    ('staff_custom_roles', false, 'user_id is the admin who made the custom role; the roles someone holds are in staff_custom_role_holders'),
    ('staff_interns', true, null),
    ('staff_permissions', true, null),
    ('staff_preferences', false, 'a staff member''s own side menu pins and the kind and ID of the last records they opened: working data of the job, never another person''s details, forgotten after 30 days (S1-E11-42); staff copy it in by hand if the person asks'),
    ('staff_roles', true, null),
    ('story_restrictions', true, null),
    ('story_revisions', true, null),
    ('writer_follow_picks', false, 'user_id is the admin who put a writer in To follow this week, not data about their account; the writer''s place in the list is shown publicly on the Read page');
$$;