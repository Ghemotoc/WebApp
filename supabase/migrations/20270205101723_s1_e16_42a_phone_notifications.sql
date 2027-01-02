/*
 * S1-E16-42a: phone notifications, database part (Robert's yes, 1 Jan 2027).
 *
 * What it is for: a member who says yes on a phone gets "… published a new chapter." there.
 * Rules (Vera, Nora, 1 Jan 2027, where they differ the stricter one counts):
 * - only new chapters and finished stories, for every age; nothing for an Adult story;
 * - stored per phone: the member, the phone's address, iPhone or Android, the date added and the
 *   date the app was last opened (plus the number of the sign-in, so a signed-out phone gets
 *   nothing). Only the sender reads the address;
 * - everything is checked again at the moment of sending, and under 18 nothing comes at night;
 * - switched off with the flag phone_notifications until Privacy 1.6 is live.
 *
 * Who calls it: the apps (save_phone_address, delete_phone_address); the sender on Cloudflare
 * (push_worker_claim, push_worker_finish), woken by pg_cron through run_push_worker().
 */

insert into public.feature_flags (key, is_enabled, is_public, description) values
  ('phone_notifications', false, true,
   'Notifications on the phone for new chapters and finished stories. Stays off until Privacy 1.6 is live (S1-E16-42).')
on conflict (key) do nothing;

-- The phones that asked for notifications.
create table public.phone_addresses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  address text not null,
  platform text not null,
  session_id uuid not null,
  last_opened_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint phone_addresses_address_once unique (address),
  constraint phone_addresses_address_length check (char_length(address) between 16 and 4096),
  constraint phone_addresses_platform_known check (platform in ('ios', 'android'))
);
comment on table public.phone_addresses is 'kind: user_action
A phone that asked for notifications: its address from Apple or Google, iPhone or Android, and two dates (S1-E16-42a). Only the sender reads it.';
comment on column public.phone_addresses.session_id is 'The number of the sign-in on that phone; without a live sign-in nothing is sent.';
comment on column public.phone_addresses.last_opened_at is 'When the app was last opened there; after 90 days the row is deleted.';
create index phone_addresses_user_id_fk_idx on public.phone_addresses (user_id);

-- Notifications waiting to be sent. A row is deleted as soon as it was sent or given up.
create table public.push_outbox (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  notification_id uuid not null references public.notifications (id) on delete cascade,
  send_after timestamptz not null default now(),
  claimed_at timestamptz,
  attempts integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint push_outbox_notification_once unique (notification_id)
);
comment on table public.push_outbox is 'kind: user_action
Phone notifications still to be sent, deleted once sent, so no list of who got what is kept (S1-E16-42a).';
create index push_outbox_user_id_fk_idx on public.push_outbox (user_id);
create index push_outbox_due on public.push_outbox (send_after) where claimed_at is null;

-- Only totals: how many were sent and how many failed on a day.
create table public.push_daily_counts (
  id uuid primary key default gen_random_uuid(),
  day date not null,
  sent_count integer not null default 0,
  failed_count integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint push_daily_counts_day_once unique (day)
);
comment on table public.push_daily_counts is 'kind: platform
How many phone notifications were sent and failed each day, with no names (S1-E16-42a).';

alter table public.phone_addresses enable row level security;
alter table public.push_outbox enable row level security;
alter table public.push_daily_counts enable row level security;

-- Members and visitors get no privilege at all: the app saves and deletes through functions.
-- Allows: the server's own role, which is not used by the site or the apps. Why: CLAUDE.md rule 1.
create policy phone_addresses_server_only on public.phone_addresses
  for all to service_role using (true) with check (true);
-- Allows: the server's own role only. Why: a waiting notification names who it is for.
create policy push_outbox_server_only on public.push_outbox
  for all to service_role using (true) with check (true);
-- Allows: the server's own role only. Why: totals are read by nobody else yet.
create policy push_daily_counts_server_only on public.push_daily_counts
  for all to service_role using (true) with check (true);

grant select, insert, update, delete on public.phone_addresses to service_role;
grant select, insert, update, delete on public.push_outbox to service_role;
grant select, insert, update, delete on public.push_daily_counts to service_role;

-- May this account hold a phone address and get notifications? An account that can't use the site
-- as a member (banned, waiting for a parent, age check) gets nothing on a phone either.
create function public.account_may_get_phone_notifications(target_user_id uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.account_state(target_user_id) not in (
    'deleted', 'email_unconfirmed', 'banned', 'suspended', 'staff_account', 'waitlisted',
    'age_check_failed', 'age_check_pending', 'minor_not_admitted', 'awaiting_parental_consent');
$$;
comment on function public.account_may_get_phone_notifications(uuid) is 'Internal: false for an account that can''t use the site as a member, so it gets nothing on a phone (S1-E16-42a).';

/*
 * The app calls this each time it is opened, once the member said yes to notifications.
 * Inputs: the phone's address and 'ios' or 'android'. Returns true when it was saved, false when
 * notifications are switched off or this account may not get them (then nothing is stored).
 * Errors: 42501 when not signed in, 23514 for a bad address or platform.
 */
create function public.save_phone_address(phone_address text, phone_platform text) returns boolean
language plpgsql security definer set search_path = '' as $$
declare
  member uuid := (select auth.uid());
  sign_in uuid := nullif((select auth.jwt()) ->> 'session_id', '')::uuid;
begin
  -- Step 1: a signed-in member on a signed-in phone.
  if member is null or sign_in is null then
    raise exception 'Not allowed.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: switched off, or an account that gets nothing: store nothing (Vera).
  if not public.is_feature_enabled('phone_notifications')
     or not public.account_may_get_phone_notifications(member) then
    return false;
  end if;
  -- Step 3: one address belongs to one member. Someone else signed in on this phone before.
  delete from public.phone_addresses
  where phone_addresses.address = phone_address and phone_addresses.user_id <> member;
  -- Step 4: a new address for the same sign-in replaces the old one.
  delete from public.phone_addresses
  where phone_addresses.user_id = member and phone_addresses.session_id = sign_in
    and phone_addresses.address <> phone_address;
  -- Step 5: save it, or note that the app was opened again.
  insert into public.phone_addresses (user_id, address, platform, session_id)
  values (member, phone_address, phone_platform, sign_in)
  on conflict (address) do update set
    platform = excluded.platform, session_id = excluded.session_id,
    last_opened_at = now(), updated_at = now();
  -- Step 6: nobody needs more than ten phones.
  delete from public.phone_addresses
  where phone_addresses.id in (
    select kept.id from public.phone_addresses as kept where kept.user_id = member
    order by kept.last_opened_at desc offset 10);
  return true;
end;
$$;
comment on function public.save_phone_address(text, text) is 'The app saves the phone that asked for notifications; stores nothing while phone_notifications is off (S1-E16-42a).';

/*
 * The app calls this when notifications are switched off (also when only in the phone's settings)
 * and before signing out. Input: the address, or null for the phone of this sign-in.
 * Returns true when a row was deleted. Error: 42501 when not signed in.
 */
create function public.delete_phone_address(phone_address text default null) returns boolean
language plpgsql security definer set search_path = '' as $$
declare
  member uuid := (select auth.uid());
  sign_in uuid := nullif((select auth.jwt()) ->> 'session_id', '')::uuid;
begin
  if member is null then
    raise exception 'Not allowed.' using errcode = 'insufficient_privilege';
  end if;
  delete from public.phone_addresses
  where phone_addresses.user_id = member
    and (phone_addresses.address = phone_address
      or (phone_address is null and phone_addresses.session_id = sign_in));
  return found;
end;
$$;
comment on function public.delete_phone_address(text) is 'The app forgets a phone: notifications switched off, or signing out (S1-E16-42a).';

-- A ban or a closed account forgets the phones at once (Vera, part 4).
create function public.forget_phones_of_banned_member() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.kind = 'ban' then
    delete from public.phone_addresses where phone_addresses.user_id = new.user_id;
    delete from public.push_outbox where push_outbox.user_id = new.user_id;
  end if;
  return new;
end;
$$;
comment on function public.forget_phones_of_banned_member() is 'Internal: a ban deletes the member''s phone addresses (S1-E16-42a).';
create trigger forget_phones_on_ban after insert on public.sanctions
  for each row execute function public.forget_phones_of_banned_member();

create function public.forget_phones_of_closed_account() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  delete from public.phone_addresses where phone_addresses.user_id = new.id;
  delete from public.push_outbox where push_outbox.user_id = new.id;
  return new;
end;
$$;
comment on function public.forget_phones_of_closed_account() is 'Internal: a deleted account keeps no phone address (S1-E16-42a).';
create trigger forget_phones_on_account_close after update of deleted_at on public.profiles
  for each row when (old.deleted_at is null and new.deleted_at is not null)
  execute function public.forget_phones_of_closed_account();

-- A new chapter or a finished story waits for the sender; under 18 it waits for the morning.
create function public.queue_phone_notification() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if public.is_feature_enabled('phone_notifications')
     and exists (select 1 from public.phone_addresses where phone_addresses.user_id = new.user_id) then
    insert into public.push_outbox (user_id, notification_id, send_after)
    values (new.user_id, new.id, public.instant_email_send_time(new.user_id, now()))
    on conflict (notification_id) do nothing;
  end if;
  return new;
end;
$$;
comment on function public.queue_phone_notification() is 'Internal: queues a phone notification for a new chapter or a finished story (S1-E16-42a).';
create trigger queue_phone_notification after insert on public.notifications
  for each row when (new.kind in ('new_chapter', 'story_completed'))
  execute function public.queue_phone_notification();

/*
 * Whether one waiting notification may still go to the phone, checked at the moment of sending.
 * Must be called while acting as the recipient (email_worker_act_as), so blocks, ratings, country,
 * hidden or removed chapters and classes are read as that person sees them (Nora, 1 Jan 2027).
 */
create function public.phone_notification_may_send(target public.notifications) returns boolean
language plpgsql stable security definer set search_path = '' as $$
begin
  -- Step 1: still unread, and not older than two days (a later one is no news).
  if target.read_at is not null or target.created_at < now() - interval '2 days' then
    return false;
  end if;
  -- Step 2: never anything for an Adult story or chapter, to anybody (Vera, Terms 1.4).
  if exists (select 1 from public.stories
             where stories.id = target.story_id and stories.rating = '18_plus')
     or exists (select 1 from public.chapters
             where chapters.id = target.chapter_id and chapters.own_rating = '18_plus') then
    return false;
  end if;
  -- Step 3: still follows (writer, story or series), and in the class when it is class-only.
  if not exists (select 1 from public.new_chapter_audience(target.story_id) as followers(id)
                 where followers.id = target.user_id) then
    return false;
  end if;
  -- Step 4: everything the Notifications page checks: blocks, age, country, state of the chapter.
  return public.notification_is_shown(target);
end;
$$;
comment on function public.phone_notification_may_send(public.notifications) is 'Internal: the checks made just before a phone notification goes out (S1-E16-42a).';

/*
 * When a message that goes out now must not be delivered any more: half an hour before the next
 * quiet stretch of a member under 18 or of unknown age, otherwise in 4 hours. Without an end time
 * Apple may keep a message for days and deliver it at night (Quinn and Nora, 2 Jan 2027).
 */
create function public.phone_message_expires_at(target_user_id uuid) returns timestamptz
language sql stable security definer set search_path = '' as $$
  select coalesce(
    (select min(half_hour) - interval '30 minutes'
     from generate_series(now() + interval '30 minutes', now() + interval '4 hours', interval '30 minutes') as half_hour
     where public.instant_email_send_time(target_user_id, half_hour) > half_hour),
    now() + interval '4 hours');
$$;
comment on function public.phone_message_expires_at(uuid) is 'Internal: the latest moment a phone notification may still be delivered to this member (S1-E16-42a).';

/*
 * One recipient's due notifications as one message, or null when nothing may be sent. It deletes
 * the waiting rows that must not go out and claims the others.
 */
create function public.phone_message_for(target_user_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  sendable uuid[] := '{}';
  first_notification public.notifications;
  waiting record;
  next_time timestamptz;
  phones jsonb;
  writer text;
begin
  -- Step 1: a closed or limited account, or a phone that is signed out, gets nothing.
  delete from public.phone_addresses as phone
  where phone.user_id = target_user_id
    and not exists (select 1 from auth.sessions where sessions.id = phone.session_id);
  select jsonb_agg(jsonb_build_object('id', phone.id, 'address', phone.address, 'platform', phone.platform))
    into phones from public.phone_addresses as phone
  where phone.user_id = target_user_id and phone.last_opened_at > now() - interval '90 days';
  if phones is null or not public.account_may_get_phone_notifications(target_user_id) then
    delete from public.push_outbox where push_outbox.user_id = target_user_id;
    return null;
  end if;
  -- Step 2: under 18 or unknown age, not at night, even when the sender runs late.
  next_time := public.instant_email_send_time(target_user_id, now());
  if next_time > now() then
    update public.push_outbox set send_after = next_time
    where push_outbox.user_id = target_user_id and push_outbox.send_after <= now();
    return null;
  end if;
  -- Step 3: check every waiting row as the recipient sees it now.
  perform public.email_worker_act_as(target_user_id);
  for waiting in
    select outbox.id as outbox_id, notice as notification
    from public.push_outbox as outbox
    join public.notifications as notice on notice.id = outbox.notification_id
    where outbox.user_id = target_user_id and outbox.send_after <= now()
      and (outbox.claimed_at is null or outbox.claimed_at < now() - interval '15 minutes')
    order by notice.created_at
    for update of outbox skip locked
  loop
    if public.phone_notification_may_send(waiting.notification) then
      sendable := sendable || waiting.outbox_id;
      first_notification := case when first_notification.id is null
                                 then waiting.notification else first_notification end;
    else
      delete from public.push_outbox where push_outbox.id = waiting.outbox_id;
    end if;
  end loop;
  if first_notification.id is null then
    return null;
  end if;
  -- Step 4: claim them. Several become one message with no name (Nora: one in the morning).
  update public.push_outbox set claimed_at = now(), attempts = push_outbox.attempts + 1
  where push_outbox.id = any (sendable);
  select coalesce(nullif(btrim(profiles.pen_name), ''), profiles.handle) into writer
  from public.stories join public.profiles on profiles.id = stories.user_id
  where stories.id = first_notification.story_id;
  return jsonb_build_object(
    'outbox_ids', to_jsonb(sendable),
    'language', (select coalesce(profiles.locale, 'ro') from public.profiles where profiles.id = target_user_id),
    'kind', case when cardinality(sendable) > 1 then 'several' else first_notification.kind::text end,
    'notification_id', first_notification.id,
    'writer_name', case when cardinality(sendable) > 1 then null else writer end,
    'expires_at', public.phone_message_expires_at(target_user_id),
    'phones', phones);
end;
$$;
comment on function public.phone_message_for(uuid) is 'Internal: one recipient''s due notifications as one message, after the checks of the moment (S1-E16-42a).';

/*
 * The sender asks for the due messages. Input: the worker key and how many recipients at most.
 * Returns a list of messages (phone_message_for). Error: 42501 with a wrong key.
 */
create function public.push_worker_claim(worker_key text, batch_size integer default 50) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  saved_claims text := current_setting('request.jwt.claims', true);
  recipient uuid;
  message jsonb;
  claimed jsonb := '[]'::jsonb;
begin
  -- Step 1: only our sender may ask.
  if not public.email_worker_key_matches(worker_key) then
    raise exception 'Not allowed.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: switched off: nothing goes out, and what waited is dropped.
  if not public.is_feature_enabled('phone_notifications') then
    delete from public.push_outbox;
    return claimed;
  end if;
  -- Step 3: one message for each recipient with something due, oldest first.
  for recipient in
    select push_outbox.user_id from public.push_outbox
    where push_outbox.send_after <= now() and push_outbox.attempts < 3
      and (push_outbox.claimed_at is null or push_outbox.claimed_at < now() - interval '15 minutes')
    group by push_outbox.user_id
    order by min(push_outbox.send_after)
    limit least(greatest(coalesce(batch_size, 50), 1), 100)
  loop
    message := public.phone_message_for(recipient);
    if message is not null then
      claimed := claimed || message;
    end if;
  end loop;
  perform public.email_worker_act_as(null, saved_claims);
  return claimed;
end;
$$;
comment on function public.push_worker_claim(text, integer) is 'The sender''s list of due phone notifications, checked at this moment; needs the worker key (S1-E16-42a).';

/*
 * The sender reports what happened. Inputs: the rows that reached a phone, the rows that did not,
 * and the phone addresses Apple (410) or Google (UNREGISTERED) no longer know. Only totals are
 * kept. Error: 42501 with a wrong key.
 */
create function public.push_worker_finish(worker_key text, sent_ids uuid[], failed_ids uuid[],
  dead_address_ids uuid[]) returns void
language plpgsql security definer set search_path = '' as $$
declare
  sent integer;
  failed integer;
begin
  if not public.email_worker_key_matches(worker_key) then
    raise exception 'Not allowed.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 1: an address that no longer works is forgotten after this one try.
  delete from public.phone_addresses where phone_addresses.id = any (coalesce(dead_address_ids, '{}'));
  -- Step 2: sent rows go at once; failed ones after the third try or when no phone is left.
  delete from public.push_outbox where push_outbox.id = any (coalesce(sent_ids, '{}'));
  get diagnostics sent = row_count;
  delete from public.push_outbox
  where push_outbox.id = any (coalesce(failed_ids, '{}'))
    and (push_outbox.attempts >= 3 or not exists (
      select 1 from public.phone_addresses where phone_addresses.user_id = push_outbox.user_id));
  get diagnostics failed = row_count;
  -- Step 3: the day's totals (Bucharest day), with no names.
  insert into public.push_daily_counts (day, sent_count, failed_count)
  values ((now() at time zone 'Europe/Bucharest')::date, sent, failed)
  on conflict (day) do update set
    sent_count = push_daily_counts.sent_count + excluded.sent_count,
    failed_count = push_daily_counts.failed_count + excluded.failed_count,
    updated_at = now();
end;
$$;
comment on function public.push_worker_finish(text, uuid[], uuid[], uuid[]) is 'The sender reports sent, failed and dead phone addresses; only totals are kept (S1-E16-42a).';

-- Wakes the sender when something is due. Off until the Vault holds push_worker_url and the key.
create function public.run_push_worker() returns boolean
language plpgsql security definer set search_path = '' as $$
declare
  worker_url text;
  worker_key text;
begin
  select decrypted_secret into worker_url from vault.decrypted_secrets where name = 'push_worker_url';
  select decrypted_secret into worker_key from vault.decrypted_secrets where name = 'email_worker_key';
  if coalesce(worker_url, '') = '' or coalesce(worker_key, '') = ''
     or not public.is_feature_enabled('phone_notifications')
     or not exists (select 1 from public.push_outbox where push_outbox.send_after <= now()) then
    return false;
  end if;
  perform net.http_post(
    url := worker_url,
    headers := jsonb_build_object('Authorization', 'Bearer ' || worker_key, 'Content-Type', 'application/json'),
    body := '{}'::jsonb,
    -- A run of many phones takes long; a cut-off run would send the same message again.
    timeout_milliseconds := 50000);
  return true;
end;
$$;
comment on function public.run_push_worker() is 'pg_cron wakes the phone notification sender when something is due (S1-E16-42a).';

-- The daily cleaning (Vera, part 4): 90 days unopened, signed out, or a notification gone stale.
create function public.purge_phone_notifications() returns integer
language plpgsql security definer set search_path = '' as $$
declare
  removed integer;
begin
  delete from public.phone_addresses as phone
  where phone.last_opened_at < now() - interval '90 days'
     or not exists (select 1 from auth.sessions where sessions.id = phone.session_id);
  get diagnostics removed = row_count;
  delete from public.push_outbox where push_outbox.created_at < now() - interval '2 days';
  return removed;
end;
$$;
comment on function public.purge_phone_notifications() is 'pg_cron deletes phone addresses unopened for 90 days or signed out, and stale waiting rows (S1-E16-42a).';

revoke all on function public.account_may_get_phone_notifications(uuid) from public, anon, authenticated;
revoke all on function public.save_phone_address(text, text) from public, anon;
revoke all on function public.delete_phone_address(text) from public, anon;
revoke all on function public.forget_phones_of_banned_member() from public, anon, authenticated;
revoke all on function public.forget_phones_of_closed_account() from public, anon, authenticated;
revoke all on function public.queue_phone_notification() from public, anon, authenticated;
revoke all on function public.phone_notification_may_send(public.notifications) from public, anon, authenticated;
revoke all on function public.phone_message_for(uuid) from public, anon, authenticated;
revoke all on function public.phone_message_expires_at(uuid) from public, anon, authenticated;
revoke all on function public.push_worker_claim(text, integer) from public, anon, authenticated;
revoke all on function public.push_worker_finish(text, uuid[], uuid[], uuid[]) from public, anon, authenticated;
revoke all on function public.run_push_worker() from public, anon, authenticated;
revoke all on function public.purge_phone_notifications() from public, anon, authenticated;
grant execute on function public.save_phone_address(text, text) to authenticated;
grant execute on function public.delete_phone_address(text) to authenticated;
grant execute on function public.push_worker_claim(text, integer) to anon;
grant execute on function public.push_worker_finish(text, uuid[], uuid[], uuid[]) to anon;

select cron.schedule('run-push-worker', '*/5 * * * *', 'select public.run_push_worker();');
select cron.schedule('purge-phone-notifications', '23 3 * * *', 'select public.purge_phone_notifications();');

-- The account rules and the data copy name the new tables.
CREATE OR REPLACE FUNCTION "public"."account_deletion_rules"() RETURNS TABLE("table_name" "text", "action" "text", "step" integer, "why" "text")
    LANGUAGE "sql" IMMUTABLE
    SET "search_path" TO ''
    AS $$
  values
    ('account_deletions', 'kept', 0, 'the record that the account was deleted, with no personal data in it'),
    ('account_last_used', 'delete', 1, null),
    ('age_check_attempts', 'delete', 1, null),
    ('phone_addresses', 'delete', 1, null),
    ('push_outbox', 'delete', 1, null),
    ('age_check_sessions', 'delete', 1, null),
    ('age_proof_files', 'delete', 1, 'the files themselves leave Storage through the sweep (storage_files_to_sweep())'),
    ('age_proof_guardian_links', 'delete', 1, null),
    ('appeals', 'kept', 0, 'a moderation record, kept as long as its statement of reasons and case (docs/retention.md)'),
    ('blocks', 'own_step', 0, 'deleted both ways: who the person blocked and who blocked them'),
    ('canva_connections', 'delete', 1, null),
    ('certificates', 'delete', 1, null),
    ('chapter_embeds', 'own_step', 0, 'deleted with their chapter, unless the chapter is kept for a case'),
    ('chapter_likes', 'delete', 1, null),
    ('chapter_moves', 'delete', 1, null),
    ('chapter_plan_characters', 'delete', 1, null),
    ('chapter_plans', 'delete', 2, null),
    ('chapter_revisions', 'own_step', 0, 'deleted with their chapter, unless the chapter is kept for a case'),
    ('chapter_scenes', 'delete', 1, null),
    ('chapters', 'own_step', 0, 'deleted unless under an open case'),
    ('class_chapter_opens', 'delete', 1, null),
    ('class_competition_criteria', 'delete', 2, null),
    ('class_competition_entrants', 'delete', 1, null),
    ('class_competition_results', 'delete', 1, null),
    ('class_competition_scores', 'delete', 1, null),
    ('class_competitions', 'delete', 3, null),
    ('class_criteria_templates', 'delete', 1, null),
    ('class_point_gifts', 'delete', 1, null),
    ('class_teacher_points', 'delete', 1, null),
    ('comment_downvotes', 'delete', 1, null),
    ('comment_reactions', 'delete', 1, null),
    ('comments', 'own_step', 0, 'deleted unless under an open case; one with replies keeps its place, with its words erased'),
    ('customisation_change_requests', 'delete', 1, null),
    ('consents', 'kept', 0, 'proof of what the person agreed to (GDPR art. 7(1)); how long after deletion is OPEN for the lawyer'),
    ('conversation_members', 'own_step', 0, 'marked deleted for the person, so the chat goes once the other person deletes it too'),
    ('contest_entries', 'delete', 1, null),
    ('conversations', 'kept', 0, 'the other person''s chat; removed by the chat clean-up once they delete it (S1-E9-04)'),
    ('email_outbox', 'delete', 1, null),
    ('email_unsubscribe_keys', 'delete', 1, null),
    ('exports', 'delete', 1, null),
    ('finished_thanks', 'delete', 1, null),
    ('first_reader_answers', 'own_step', 0, 'deleted both ways, unless a report holds them (S1-E3-24)'),
    ('first_reader_copies', 'own_step', 0, 'deleted unless a report holds the copy (S1-E3-24)'),
    ('first_readers', 'own_step', 0, 'deleted both ways: whom the person shared with and who shared with them'),
    ('follows_series', 'delete', 1, null),
    ('follows_stories', 'delete', 1, null),
    ('follows_users', 'own_step', 0, 'deleted both ways: whom the person followed and who followed them'),
    ('forum_post_revisions', 'own_step', 0, 'earlier versions are deleted with the account, unless a case holds the post'),
    ('forum_posts', 'own_step', 0, 'kept, shown as "Deleted account" (Robert, 16 Oct 2026, Q47); one the person or staff had already taken down loses its words, unless under an open case'),
    ('forum_read_marks', 'delete', 1, null),
    ('forum_post_votes', 'delete', 1, null),
    ('forum_thread_follows', 'delete', 1, null),
    ('forum_thread_reads', 'delete', 1, null),
    ('forum_threads', 'own_step', 0, 'kept, its starter shown as "Deleted account" (Q47); one already taken down, with nobody else''s posts, is deleted unless under an open case'),
    ('historical_document_acceptances', 'delete', 1, null),
    ('home_comment_picks', 'delete', 1, null),
    ('identity_link_requests', 'delete', 1, null),
    ('invites', 'kept', 0, 'invites staff made; purged 90 days after they expire (docs/retention.md)'),
    ('kept_sketches', 'delete', 1, null),
    ('landing_page_reminders', 'delete', 1, null),
    ('learning_path_progress', 'delete', 1, null),
    ('library_entries', 'delete', 1, null),
    ('live_session_reminders', 'delete', 1, null),
    ('manual_age_checks', 'delete', 1, null),
    ('member_hints', 'delete', 1, null),
    ('member_last_active', 'delete', 1, null),
    ('messages', 'own_step', 0, 'the person''s own messages are deleted, unless reported and still held (S1-E9-02)'),
    ('moderator_mail_messages', 'kept', 0, 'a moderation record, purged a year after the thread was last updated (docs/retention.md)'),
    ('moderator_mail_threads', 'kept', 0, 'a moderation record, purged a year after it was last updated (docs/retention.md)'),
    ('notification_email_settings', 'delete', 1, null),
    ('case_messages', 'delete', 1, null),
    ('notifications', 'delete', 1, null),
    ('parental_consents', 'delete', 1, null),
    ('picture_checks', 'own_step', 0, 'deleted unless a case or an authority''s order keeps the picture'),
    ('quote_cards', 'delete', 1, null),
    ('rate_limit_events', 'delete', 1, null),
    ('reading_goals', 'delete', 1, null),
    ('reading_habits', 'delete', 1, null),
    ('reading_list_stories', 'delete', 1, null),
    ('reading_lists', 'delete', 2, null),
    ('reading_minutes', 'delete', 1, null),
    ('reading_positions', 'delete', 1, null),
    ('reading_preferences', 'delete', 1, null),
    ('reading_settings', 'delete', 1, null),
    ('remembered_places', 'delete', 1, null),
    ('report_detail_requests', 'kept', 0, 'part of a report, kept as long as the report and its case (docs/retention.md)'),
    ('reports', 'kept', 0, 'a moderation record, kept as long as its case (docs/retention.md, OPEN)'),
    ('space_join_notes', 'delete', 1, null),
    ('space_members', 'delete', 1, null),
    ('space_blocks', 'kept', 0, 'keeps the space safe after the moderator who blocked leaves, shown as a deleted account; deleted with the space or with the blocked account'),
    ('space_moderation_log', 'kept', 0, 'a record of moderation in the space, kept while the space exists, the moderator shown as a deleted account'),
    ('spaces', 'kept', 0, 'the space stays for its members, its owner shown as a deleted account (a question for Robert, FORUMS-2a)'),
    ('statements_of_reasons', 'kept', 0, 'a moderation record, kept 6 months after the decision and as long as its case (DSA art. 17)'),
    ('stories', 'own_step', 0, 'deleted unless the story or one of its chapters is under an open case'),
    ('story_archives', 'kept', 0, 'the archive of an unused account''s stories, kept story_archive_years so the writer can bring them back (ARCHIVE-1)'),
    ('story_bible_entries', 'delete', 1, null),
    ('story_bible_sections', 'delete', 2, null),
    ('story_character_fields', 'delete', 1, null),
    ('story_character_relationships', 'delete', 1, null),
    ('story_characters', 'delete', 2, null),
    ('story_events', 'delete', 1, null),
    ('story_ideas', 'delete', 1, null),
    ('story_likes', 'delete', 1, null),
    ('story_marketing', 'delete', 1, null),
    ('story_plan_acts', 'delete', 2, null),
    ('story_plans', 'delete', 3, null),
    ('story_series', 'delete', 2, null),
    ('story_series_stories', 'delete', 1, null),
    ('story_series_item_uses', 'delete', 1, null),
    ('joined_tag_stories', 'own_step', 0, 'deleted with their story, unless the story is kept for a case'),
    ('story_tags', 'own_step', 0, 'deleted with their story, unless the story is kept for a case'),
    ('teacher_checks', 'delete', 1, null),
    ('topic_follows', 'delete', 1, null),
    ('username_approvals', 'delete', 1, null),
    ('waitlist_entries', 'delete', 1, null),
    ('writer_ranks', 'delete', 1, null),
    ('writer_spotlights', 'delete', 1, null),
    ('writing_days', 'delete', 1, null),
    ('writing_habits', 'delete', 1, null);
$$;

CREATE OR REPLACE FUNCTION "public"."data_export_tables"() RETURNS TABLE("table_name" "text", "is_included" boolean, "why_left_out" "text")
    LANGUAGE "sql" IMMUTABLE
    SET "search_path" TO ''
    AS $$
  values
    ('account_deletions', true, null),
    ('phone_addresses', true, null),
    ('push_outbox', false, 'a notification waiting to be sent, deleted once it left; the notification itself is in the copy'),
    ('account_last_used', true, null),
    ('age_check_attempts', true, null),
    ('age_check_sessions', false, 'a short-lived link to a Yoti session, deleted once the result is stored; the result is in the account part'),
    ('age_proof_files', false, 'a proof-of-age document is deleted as soon as staff decide; only the result is kept, and it is in the account part'),
    ('age_proof_guardian_links', false, 'holds a parent''s or guardian''s email and a link token, not the member''s own data; deleted with the account'),
    ('appeals', true, null),
    ('blocks', true, null),
    ('canva_connections', false, 'holds the keys to the person''s own Canva account, which must never leave the server'),
    ('case_messages', true, null),
    ('certificates', true, null),
    ('chapter_embeds', true, null),
    ('chapter_likes', true, null),
    ('chapter_moves', true, null),
    ('chapter_plan_characters', true, null),
    ('chapter_plans', true, null),
    ('chapter_revisions', true, null),
    ('chapter_scenes', true, null),
    ('chapters', true, null),
    ('class_chapter_opens', true, null),
    ('class_competition_criteria', true, null),
    ('class_competition_entrants', true, null),
    ('class_competition_results', true, null),
    ('class_competition_scores', true, null),
    ('class_competitions', true, null),
    ('class_criteria_templates', true, null),
    ('class_point_gifts', true, null),
    ('class_teacher_points', true, null),
    ('comment_downvotes', true, null),
    ('comment_reactions', true, null),
    ('comments', true, null),
    ('customisation_change_requests', true, null),
    ('consents', true, null),
    ('conversation_members', true, null),
    ('contest_entries', true, null),
    ('conversations', true, null),
    ('email_outbox', false, 'copies of notifications waiting to be emailed; the notifications themselves are included'),
    ('email_unsubscribe_keys', false, 'a secret key for the one-click unsubscribe link'),
    ('finished_thanks', true, null),
    ('first_reader_answers', true, null),
    ('first_reader_copies', true, null),
    ('first_readers', true, null),
    ('follows_series', true, null),
    ('follows_stories', true, null),
    ('follows_users', true, null),
    ('forum_post_revisions', true, null),
    ('forum_posts', true, null),
    ('forum_read_marks', true, null),
    ('forum_post_votes', true, null),
    ('forum_thread_follows', true, null),
    ('forum_thread_reads', true, null),
    ('forum_threads', true, null),
    ('historical_document_acceptances', true, null),
    ('home_comment_picks', true, null),
    ('identity_link_requests', false, 'a ten-minute step while connecting a way to log in; the ways to log in are in the account part'),
    ('invites', true, null),
    ('kept_sketches', true, null),
    ('landing_page_reminders', true, null),
    ('learning_path_progress', true, null),
    ('library_entries', true, null),
    ('live_session_reminders', true, null),
    ('manual_age_checks', true, null),
    ('member_hints', true, null),
    ('member_last_active', true, null),
    ('messages', true, null),
    ('moderator_mail_messages', true, null),
    ('moderator_mail_threads', true, null),
    ('notification_email_settings', true, null),
    ('notifications', true, null),
    ('parental_consents', true, null),
    ('picture_checks', true, null),
    ('quote_cards', true, null),
    ('rate_limit_events', false, 'a security counter kept for two days'),
    ('reading_goals', true, null),
    ('reading_habits', true, null),
    ('reading_list_stories', true, null),
    ('reading_lists', true, null),
    ('reading_minutes', true, null),
    ('reading_positions', true, null),
    ('reading_preferences', true, null),
    ('reading_settings', true, null),
    ('remembered_places', true, null),
    ('report_detail_requests', true, null),
    ('reports', true, null),
    ('space_join_notes', true, null),
    ('space_members', true, null),
    ('space_moderation_log', true, null),
    ('space_blocks', true, null),
    ('spaces', true, null),
    ('statements_of_reasons', true, null),
    ('stories', true, null),
    ('story_archives', false, 'the stories of a closed account, kept for their writer; a person who brings them back gets them as their own stories'),
    ('story_bible_entries', true, null),
    ('story_bible_sections', true, null),
    ('story_character_fields', true, null),
    ('story_character_relationships', true, null),
    ('story_characters', true, null),
    ('story_events', true, null),
    ('story_ideas', true, null),
    ('story_likes', true, null),
    ('story_marketing', true, null),
    ('story_plan_acts', true, null),
    ('story_plans', true, null),
    ('story_series', true, null),
    ('story_series_stories', true, null),
    ('story_series_item_uses', true, null),
    ('joined_tag_stories', false, 'which stories had a tag before it was joined into another one; the file lists the tags each story has now'),
    ('story_tags', true, null),
    ('teacher_checks', true, null),
    ('topic_follows', true, null),
    ('username_approvals', false, 'a moderator''s note that a name was refused by mistake; the name itself is in the profile'),
    ('waitlist_entries', true, null),
    ('writer_spotlights', true, null),
    ('writing_days', true, null),
    ('writing_habits', true, null),
    ('writer_ranks', false, 'worked out from the person''s published chapters, which are in the export; the rank itself shows on the profile');
$$;
