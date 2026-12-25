-- A help ticket has one final state, Closed, with a reason (story S1-E11-115).
--
-- Robert, 25 Dec 2026, 12:19 UTC: "solved and closed should become combined. Maybe add a reason for
-- how it was solved." Until now a ticket closed without being solved first was in no list.
--
-- What changes:
--   1. support_tickets.close_reason says how a closed ticket ended;
--   2. every solved ticket becomes a closed one, with the date it was solved, so the date it is
--      deleted (2 years later, purge_old_support_tickets()) stays the same;
--   3. staff close and reopen a ticket, and the inbox has a Closed list, newest first;
--   4. a member's answer, on the site or by email, opens a closed ticket again (Mia, MEMBER CARE,
--      25 Dec 2026). A merged ticket still sends the member to the one that stayed.
-- The value 'solved' stays in the enum, because Postgres can't take a value out of one; a check on
-- the table refuses it. Earlier history lines keep the word they were written with.
-- Who calls these: the staff support pages, the member's support pages, the email server and pg_cron.

/* ---------- 1. The reason ---------- */

create type public.support_ticket_close_reason as enum ('solved', 'no_answer', 'duplicate', 'cannot_help');
comment on type public.support_ticket_close_reason is
  'How a closed support ticket ended (S1-E11-115). Spam is not here: it has its own mark and list.';

alter table public.support_tickets add column close_reason public.support_ticket_close_reason;
comment on column public.support_tickets.close_reason is
  'How a closed ticket ended; staff see it and it is in the person''s data copy. Empty while the ticket is open, and for tickets closed before 25 Dec 2026 without being solved first (S1-E11-115).';

/* ---------- 2. Solved tickets become closed ones ---------- */

-- A closed ticket always has its date, or it would never be deleted.
update public.support_tickets set closed_at = updated_at where status = 'closed' and closed_at is null;
-- Merged tickets were closed as duplicates.
update public.support_tickets set close_reason = 'duplicate'
where status = 'closed' and merged_into_ticket_id is not null;
-- A ticket solved first and closed later was solved.
update public.support_tickets set close_reason = 'solved'
where status = 'closed' and close_reason is null and solved_at is not null;
-- The system solved a ticket when nobody answered: its last status line has no person.
update public.support_tickets as tickets
set status = 'closed',
    closed_at = coalesce(tickets.solved_at, tickets.updated_at),
    close_reason = case when exists (
        select 1 from public.support_ticket_events as events
        where events.ticket_id = tickets.id and events.change = 'status' and events.actor_user_id is null
          and events.value_before = to_jsonb('pending_on_user'::text)
          and events.value_after = to_jsonb('solved'::text)
          and events.created_at >= tickets.solved_at - interval '1 minute')
      then 'no_answer' else 'solved' end::public.support_ticket_close_reason
where tickets.status = 'solved';
-- And an open one has none.
update public.support_tickets set closed_at = null where status <> 'closed' and closed_at is not null;

alter table public.support_tickets
  add constraint support_tickets_solved_is_closed check (status <> 'solved'),
  add constraint support_tickets_closed_has_its_date check ((status = 'closed') = (closed_at is not null)),
  add constraint support_tickets_only_closed_has_a_reason check (status = 'closed' or close_reason is null);

-- The history may name the reason too.
alter table public.support_ticket_events drop constraint support_ticket_events_change_is_known;
alter table public.support_ticket_events add constraint support_ticket_events_change_is_known check (
  change in ('created', 'status', 'close_reason', 'priority', 'category', 'assignee', 'tags', 'spam_marked',
    'spam_cleared', 'merged_into', 'merged_from', 'converted_to_report', 'data_request_opened'));

/* ---------- 3. Staff close, reopen and list tickets ---------- */


-- Staff change a ticket. Closing takes a reason, 'solved' when none is given; opening a closed
-- ticket clears it. A page loaded before this change may still send 'solved': that closes too.
create or replace function public.admin_update_support_ticket(ticket_number bigint, changes jsonb) returns boolean
    language plpgsql security definer
    set search_path = ''
    as $$
declare
  ticket public.support_tickets := public.require_support_ticket_for_staff(ticket_number);
  new_status public.support_ticket_status;
  new_priority public.support_ticket_priority;
  new_category public.support_ticket_category;
  new_assignee uuid := ticket.assigned_to_user_id;
  new_tags text[] := ticket.tags;
  new_reason public.support_ticket_close_reason;
begin
  -- Step 1: the new values; a key that isn't given keeps the ticket's value.
  new_status := coalesce((changes ->> 'status')::public.support_ticket_status, ticket.status);
  if new_status = 'solved' then
    new_status := 'closed';
  end if;
  if new_status = 'closed' then
    new_reason := coalesce((changes ->> 'close_reason')::public.support_ticket_close_reason,
      case when ticket.status = 'closed' then ticket.close_reason else 'solved' end);
  end if;
  new_priority := coalesce((changes ->> 'priority')::public.support_ticket_priority, ticket.priority);
  new_category := coalesce((changes ->> 'category')::public.support_ticket_category, ticket.category);
  if changes ? 'assignee' then
    new_assignee := case when nullif(btrim(changes ->> 'assignee'), '') is null then null
                         else public.support_assignee_id(changes ->> 'assignee') end;
  end if;
  if changes ? 'tags' then
    select coalesce(array_agg(distinct lower(btrim(tag)) order by lower(btrim(tag))), '{}')
    into new_tags from jsonb_array_elements_text(changes -> 'tags') as tag where btrim(tag) <> '';
  end if;
  -- Step 2: a merged ticket stays closed, because its messages live in the ticket that stayed.
  if ticket.merged_into_ticket_id is not null and new_status <> 'closed' then
    raise exception 'A merged ticket can''t be opened again.' using errcode = 'check_violation';
  end if;
  -- Step 3: the ticket (the table's checks refuse tags of the wrong shape).
  update public.support_tickets set
    status = new_status, priority = new_priority, category = new_category,
    assigned_to_user_id = new_assignee, tags = new_tags,
    closed_at = case when new_status = 'closed' then coalesce(closed_at, now()) else null end,
    close_reason = new_reason
  where id = ticket.id;
  -- Step 4: one history line and one audit line per field that changed.
  perform public.apply_support_change(ticket, 'status', to_jsonb(ticket.status), to_jsonb(new_status));
  if new_reason is not null then
    perform public.apply_support_change(ticket, 'close_reason', to_jsonb(ticket.close_reason), to_jsonb(new_reason));
  end if;
  perform public.apply_support_change(ticket, 'priority', to_jsonb(ticket.priority), to_jsonb(new_priority));
  perform public.apply_support_change(ticket, 'category', to_jsonb(ticket.category), to_jsonb(new_category));
  perform public.apply_support_change(ticket, 'assignee',
    to_jsonb((select profiles.handle from public.profiles where profiles.id = ticket.assigned_to_user_id)),
    to_jsonb((select profiles.handle from public.profiles where profiles.id = new_assignee)));
  perform public.apply_support_change(ticket, 'tags', to_jsonb(ticket.tags), to_jsonb(new_tags));
  return true;
exception
  when invalid_text_representation then
    raise exception 'That value isn''t one a ticket can have.' using errcode = 'check_violation';
end;
$$;


-- The inbox. Closed tickets show the newest first; every other list keeps the most urgent and the
-- longest waiting first. It is dropped first because its answer gains a column, the reason.
drop function public.admin_support_inbox(text, text);
create or replace function public.admin_support_inbox(status_filter text default null, assigned_filter text default null) returns table(number bigint, subject text, status public.support_ticket_status, priority public.support_ticket_priority, category public.support_ticket_category, channel public.support_ticket_channel, requester_handle text, email_only boolean, assigned_handle text, assigned_to_me boolean, message_count integer, last_message_at timestamp with time zone, created_at timestamp with time zone, first_reply_due_at timestamp with time zone, first_replied_at timestamp with time zone, close_reason public.support_ticket_close_reason)
    language plpgsql stable security definer
    set search_path = ''
    as $$
begin
  if not public.staff_may('support_tickets', 'view') then
    raise exception 'Only support staff can read tickets.' using errcode = 'insufficient_privilege';
  end if;
  return query
    select tickets.number, tickets.subject, tickets.status, tickets.priority, tickets.category, tickets.channel,
      requester.handle, tickets.requester_user_id is null, assignee.handle,
      coalesce(tickets.assigned_to_user_id = (select auth.uid()), false),
      (select count(*)::integer from public.support_ticket_messages as messages
       where messages.ticket_id = tickets.id and messages.kind <> 'internal_note'),
      tickets.last_message_at, tickets.created_at,
      public.support_first_reply_due(tickets.created_at), tickets.first_replied_at, tickets.close_reason
    from public.support_tickets as tickets
    left join public.profiles as requester on requester.id = tickets.requester_user_id
    left join public.profiles as assignee on assignee.id = tickets.assigned_to_user_id
    where tickets.is_spam = coalesce(status_filter = 'spam', false)
      and (case
             when nullif(status_filter, '') is null then tickets.status <> 'closed'
             when status_filter in ('all', 'spam') then true
             else tickets.status::text = status_filter
           end)
      and (assigned_filter is null
           or (assigned_filter = 'mine' and tickets.assigned_to_user_id = (select auth.uid()))
           or (assigned_filter = 'nobody' and tickets.assigned_to_user_id is null))
    order by case when status_filter = 'closed' then tickets.closed_at end desc nulls last,
      array_position(array['urgent', 'high', 'normal', 'low'], tickets.priority::text), tickets.last_message_at;
end;
$$;
revoke all on function public.admin_support_inbox(text, text) from public, anon;
grant execute on function public.admin_support_inbox(text, text) to authenticated;
comment on function public.admin_support_inbox(text, text) is
  'The support inbox, most urgent and longest waiting first, closed tickets newest first, with the first-reply due time and how a closed ticket ended (S1-E11-13 criterion 6; S1-E11-115).';

-- The number on each view of the inbox.
create or replace function public.admin_support_view_counts() returns jsonb
    language plpgsql stable security definer
    set search_path = ''
    as $$
begin
  if not public.staff_may('support_tickets', 'view') then
    raise exception 'Only support staff can read tickets.' using errcode = 'insufficient_privilege';
  end if;
  return (
    select jsonb_build_object(
      'mine', count(*) filter (where not tickets.is_spam and tickets.status <> 'closed'
                                 and tickets.assigned_to_user_id = (select auth.uid())),
      'unassigned', count(*) filter (where not tickets.is_spam and tickets.status <> 'closed'
                                       and tickets.assigned_to_user_id is null),
      'all_open', count(*) filter (where not tickets.is_spam and tickets.status <> 'closed'),
      'pending_on_user', count(*) filter (where not tickets.is_spam and tickets.status = 'pending_on_user'),
      'closed', count(*) filter (where not tickets.is_spam and tickets.status = 'closed'),
      'spam', count(*) filter (where tickets.is_spam))
    from public.support_tickets as tickets);
end;
$$;

-- One ticket for staff, now with how it ended.
create or replace function public.admin_support_ticket(ticket_number bigint) returns jsonb
    language plpgsql security definer
    set search_path = ''
    as $$
declare
  ticket public.support_tickets;
begin
  -- Step 1: support staff only; an unknown number answers nothing.
  if not public.staff_may('support_tickets', 'view') then
    raise exception 'Only support staff can read tickets.' using errcode = 'insufficient_privilege';
  end if;
  select * into ticket from public.support_tickets where support_tickets.number = ticket_number;
  if ticket.id is null then
    return null;
  end if;
  -- Step 2: the view goes in the audit log, without the words.
  perform public.log_staff_action('support_ticket.viewed', 'support_tickets', ticket.id::text,
    ticket.requester_user_id, null, null, null);
  -- Step 3: the ticket, its messages, its history and the person's panel.
  return (
    select jsonb_build_object(
      'number', ticket.number, 'subject', ticket.subject, 'status', ticket.status,
      'close_reason', ticket.close_reason,
      'priority', ticket.priority, 'category', ticket.category, 'channel', ticket.channel,
      'language', ticket.language, 'tags', to_jsonb(ticket.tags), 'created_at', ticket.created_at,
      'is_spam', ticket.is_spam,
      'merged_into', (select later.number from public.support_tickets as later where later.id = ticket.merged_into_ticket_id),
      'follow_up_of', (select earlier.number from public.support_tickets as earlier where earlier.id = ticket.follow_up_of_ticket_id),
      'assigned_handle', (select profiles.handle from public.profiles where profiles.id = ticket.assigned_to_user_id),
      'requester', jsonb_build_object(
        'handle', requester.handle,
        'display_name', case when requester.id is null then null
                             else public.display_name(requester.handle, requester.pen_name) end,
        -- Staff may see the user ID (architecture 1.6), so the panel links to Users.
        'user_id', ticket.requester_user_id,
        'email_only', ticket.requester_user_id is null,
        'masked_email', public.masked_email(ticket.requester_email),
        'age_group', case when ticket.requester_user_id is null then null
                          else public.age_band_of(ticket.requester_user_id) end),
      'messages', coalesce((select jsonb_agg(jsonb_build_object('kind', messages.kind,
          'author_handle', author.handle, 'body', messages.body, 'channel', messages.channel,
          'emailed', public.support_message_email_state(messages.id),
          'at', messages.created_at) order by messages.created_at, messages.id)
        from public.support_ticket_messages as messages
        left join public.profiles as author on author.id = messages.author_user_id
        where messages.ticket_id = ticket.id), '[]'::jsonb),
      'history', public.support_ticket_history(ticket.id))
    from (select 1) as one_row
    left join public.profiles as requester on requester.id = ticket.requester_user_id);
end;
$$;

-- Merging closes the ticket that goes, as a duplicate.
create or replace function public.admin_merge_support_tickets(source_number bigint, target_number bigint) returns bigint
    language plpgsql security definer
    set search_path = ''
    as $$
declare
  source public.support_tickets := public.require_support_ticket_for_staff(source_number);
  target public.support_tickets := public.require_support_ticket_for_staff(target_number);
begin
  -- Step 1: two open tickets from the same person (their account, or the same address).
  if source.id = target.id then
    raise exception 'A ticket can''t be merged into itself.' using errcode = 'check_violation';
  end if;
  if source.status = 'closed' or target.status = 'closed' or source.is_spam or target.is_spam then
    raise exception 'Closed and spam tickets can''t be merged.' using errcode = 'check_violation';
  end if;
  if not ((source.requester_user_id is not null and source.requester_user_id = target.requester_user_id)
          or lower(coalesce(source.requester_email, '-')) = lower(coalesce(target.requester_email, '+'))) then
    raise exception 'Only tickets from the same person can be merged.' using errcode = 'check_violation';
  end if;
  -- Step 2: the messages move; what the source was still going to email is cancelled.
  update public.support_ticket_messages set ticket_id = target.id where ticket_id = source.id;
  update public.support_ticket_emails set sent_at = now() where ticket_id = source.id and sent_at is null;
  -- Step 3: the ticket that stays gets the tags of both and the latest activity.
  update public.support_tickets
  set tags = (select coalesce(array_agg(distinct tag order by tag), '{}') from unnest(target.tags || source.tags) as tag),
      last_message_at = greatest(target.last_message_at, source.last_message_at)
  where id = target.id;
  -- Step 4: the merged ticket closes and points to the one that stays.
  update public.support_tickets
  set status = 'closed', closed_at = now(), close_reason = 'duplicate', merged_into_ticket_id = target.id
  where id = source.id;
  perform public.record_support_event(source.id, 'merged_into', null, to_jsonb(target.number::text));
  perform public.record_support_event(target.id, 'merged_from', null, to_jsonb(source.number::text));
  -- Step 5: the person is told the new number (criterion 9).
  insert into public.support_ticket_emails (ticket_id, kind) values (source.id, 'merged');
  perform public.log_staff_action('support_ticket.merged', 'support_tickets', source.id::text, source.requester_user_id, null,
    jsonb_build_object('number', source.number), jsonb_build_object('merged_into', target.number));
  return target.number;
end;
$$;


/* ---------- 4. An answer opens a closed ticket again ---------- */

-- The member answers on the site.
create or replace function public.reply_my_support_ticket(ticket_number bigint, body text) returns boolean
    language plpgsql security definer
    set search_path = ''
    as $$
declare
  caller_id uuid := (select auth.uid());
  clean_body text := public.clean_mail_text(body, 4000);
  ticket public.support_tickets;
begin
  -- Step 1: signed in, and the ticket is theirs.
  if caller_id is null then
    raise exception 'Log in to answer.' using errcode = 'insufficient_privilege';
  end if;
  select * into ticket from public.support_tickets
  where support_tickets.number = ticket_number and requester_user_id = caller_id for update;
  if ticket.id is null then
    raise exception 'There is no such request.' using errcode = 'no_data_found';
  end if;
  if ticket.merged_into_ticket_id is not null then
    raise exception 'This request was joined with another one. Answer there.' using errcode = 'check_violation';
  end if;
  -- Step 2: the message, then the ticket opens again when it was waiting or closed.
  perform public.take_rate_limit('support_ticket');
  insert into public.support_ticket_messages (ticket_id, kind, author_user_id, body, channel)
  values (ticket.id, 'from_requester', caller_id, clean_body, 'in_app');
  update public.support_tickets set last_message_at = now() where id = ticket.id;
  if ticket.status in ('closed', 'pending_on_user') then
    update public.support_tickets set status = 'open', closed_at = null, close_reason = null where id = ticket.id;
    perform public.record_support_event(ticket.id, 'status', to_jsonb(ticket.status), to_jsonb('open'::text));
  end if;
  return true;
end;
$$;

comment on function public.reply_my_support_ticket(bigint, text) is
  'The member answers in their own support ticket; a closed or waiting one opens again, a merged one refuses (S1-E11-13 criterion 7; S1-E11-115).';

-- The member answers by email; mail in a spam ticket never opens it.
create or replace function public.add_email_to_support_ticket(ticket public.support_tickets, body text, email_message_id text) returns bigint
    language plpgsql security definer
    set search_path = ''
    as $$
begin
  insert into public.support_ticket_messages (ticket_id, kind, author_user_id, body, channel, email_message_id)
  values (ticket.id, 'from_requester', ticket.requester_user_id, body, 'email', email_message_id);
  update public.support_tickets set last_message_at = now() where id = ticket.id;
  if ticket.status in ('closed', 'pending_on_user') and not ticket.is_spam then
    update public.support_tickets set status = 'open', closed_at = null, close_reason = null where id = ticket.id;
    perform public.record_support_event(ticket.id, 'status', to_jsonb(ticket.status), to_jsonb('open'::text));
  end if;
  return ticket.number;
end;
$$;

-- An incoming email joins its ticket. Only a merged ticket that can't be followed to the one that
-- stayed (merged twice) starts a linked follow-up.
create or replace function public.receive_support_email(payload text, signature text) returns jsonb
    language plpgsql security definer
    set search_path = ''
    as $$
declare
  fields jsonb;
  sender text;
  email_id text;
  clean_subject text;
  clean_body text;
  existing_number bigint;
  ticket public.support_tickets;
begin
  -- Step 1: only a fresh payload our server signed.
  if not public.support_payload_is_signed(payload, signature) then
    raise exception 'This email didn''t come through our server.' using errcode = 'insufficient_privilege';
  end if;
  fields := payload::jsonb;
  if (fields ->> 'sentAt')::timestamptz < now() - interval '15 minutes' then
    raise exception 'This email is too old to save.' using errcode = 'insufficient_privilege';
  end if;
  sender := lower(btrim(fields ->> 'from'));
  email_id := nullif(left(btrim(coalesce(fields ->> 'messageId', '')), 998), '');
  -- Step 2: an email saved before is not saved again.
  select tickets.number into existing_number from public.support_ticket_messages as messages
  join public.support_tickets as tickets on tickets.id = messages.ticket_id
  where messages.email_message_id = email_id;
  if existing_number is not null then
    return jsonb_build_object('number', existing_number, 'created', false, 'acknowledged', false);
  end if;
  -- Step 3: the words, trimmed to what a ticket holds; an empty email still makes a ticket.
  clean_subject := coalesce(nullif(left(btrim(coalesce(fields ->> 'subject', '')), 150), ''), '(no subject)');
  clean_body := coalesce(nullif(left(btrim(coalesce(fields ->> 'text', '')), 10000), ''), '(This email had no text.)');
  -- Step 4: an answer joins its ticket; to one that was merged away it starts a linked follow-up.
  ticket := public.support_ticket_for_email(sender, clean_subject, fields ->> 'threadHeaders');
  if ticket.id is not null and ticket.merged_into_ticket_id is null then
    return jsonb_build_object('number', public.add_email_to_support_ticket(ticket, clean_body, email_id),
      'created', false, 'acknowledged', false);
  end if;
  return public.start_email_support_ticket(sender, clean_subject, clean_body, email_id,
    (fields ->> 'automatic')::boolean, ticket.id) || jsonb_build_object('created', true);
end;
$$;


/* ---------- 5. The system closes tickets ---------- */

-- Every hour: a ticket left waiting for the person closes, with a polite email. The email's kind
-- keeps its name, 'auto_solved', because the server and staff's own wordings are saved under it.
create or replace function public.auto_solve_support_tickets() returns integer
    language plpgsql security definer
    set search_path = ''
    as $$
declare
  wait_days integer := greatest(coalesce((public.setting_value('support_auto_solve_days'))::integer, 7), 1);
  ticket public.support_tickets;
  solved_count integer := 0;
begin
  for ticket in
    select * from public.support_tickets
    where status = 'pending_on_user' and last_message_at < now() - make_interval(days => wait_days)
    for update skip locked
  loop
    update public.support_tickets set status = 'closed', closed_at = now(), close_reason = 'no_answer' where id = ticket.id;
    -- No one is signed in here, so the history says "the system".
    insert into public.support_ticket_events (ticket_id, actor_user_id, change, value_before, value_after)
    values (ticket.id, null, 'status', to_jsonb('pending_on_user'::text), to_jsonb('closed'::text)),
      (ticket.id, null, 'close_reason', null, to_jsonb('no_answer'::text));
    insert into public.support_ticket_emails (ticket_id, kind) values (ticket.id, 'auto_solved');
    solved_count := solved_count + 1;
  end loop;
  return solved_count;
end;
$$;

comment on function public.auto_solve_support_tickets() is
  'Internal: closes support tickets left waiting for the person, with a polite email (S1-E11-13 criterion 7; S1-E11-115); pg_cron hourly.';

-- The decision on a proof of age ends its ticket.
create or replace function public.answer_age_check_ticket(person_id uuid, decision text, reason text, deleted_on timestamp with time zone, is_for_birth_date boolean DEFAULT false) returns void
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
    update public.support_tickets set status = 'closed', closed_at = now(), close_reason = 'solved', last_message_at = now()
    where support_tickets.id = ticket.id;
    perform public.record_support_event(ticket.id, 'status', to_jsonb(ticket.status), to_jsonb('closed'::text));
  else
    update public.support_tickets set status = 'pending_on_user', last_message_at = now()
    where support_tickets.id = ticket.id;
  end if;
end;
$$;

-- Closing an account because of age ends its ticket too.
create or replace function public.admin_close_account_for_age(target_user_id uuid, chosen_reason text, note_text text, message_to_person text) returns uuid
    language plpgsql security definer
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
  update public.support_tickets set status = 'closed', closed_at = now(), close_reason = 'solved'
  where support_tickets.id = public.open_age_check_ticket_of(target_user_id);
  perform public.log_staff_action('account.closed_for_age', 'sanctions', ban_id::text, target_user_id,
    btrim(note_text), null, jsonb_build_object('age_reason', chosen_reason));
  return ban_id;
end;
$$;

-- A member's open age-check ticket.
create or replace function public.open_age_check_ticket_of(person_id uuid) returns uuid
    language sql stable security definer
    set search_path = ''
    as $$
  select support_tickets.id from public.support_tickets
  where support_tickets.requester_user_id = person_id
    and 'age-check' = any (support_tickets.tags)
    and support_tickets.status <> 'closed'
  order by support_tickets.created_at desc
  limit 1;
$$;

create or replace function public.open_age_proof_ticket(person_id uuid, is_for_birth_date boolean DEFAULT false) returns void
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
               and support_tickets.status <> 'closed') then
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


/* ---------- 6. What reads the date ---------- */

-- The nightly deletion, 2 years after a ticket closed (setting support_ticket_keep_years).
create or replace function public.purge_old_support_tickets() returns integer
    language plpgsql security definer
    set search_path = ''
    as $$
declare
  keep_years integer := greatest(coalesce((public.setting_value('support_ticket_keep_years'))::integer, 2), 1);
  deleted_count integer;
begin
  delete from public.support_tickets
  where status = 'closed'
    and closed_at < now() - make_interval(years => keep_years);
  get diagnostics deleted_count = row_count;
  return deleted_count;
end;
$$;

comment on function public.purge_old_support_tickets() is
  'Job: deletes support tickets closed more than support_ticket_keep_years (2) ago (S1-E11-13 criterion 14; S1-E11-115).';

-- When something was last closed, for the empty Today list.
create or replace function public.staff_today_last_closed() returns timestamp with time zone
    language plpgsql stable security definer
    set search_path = ''
    as $$
begin
  -- Step 1: only a live staff session may ask (architecture 1.8.1).
  if not public.is_staff_session() then
    raise exception 'Only staff in a staff session can see Today.'
      using errcode = 'insufficient_privilege';
  end if;

  -- Step 2: the latest close in each area the caller may act on; greatest() skips nulls.
  return greatest(
    (select max(cases.decided_at) from public.cases
      where public.staff_may('moderation', 'act') and public.may_see_case(cases.is_safeguarding)),
    (select max(appeals.decided_at) from public.appeals where public.staff_may('appeals', 'act')),
    (select max(tickets.closed_at) from public.support_tickets as tickets
      where public.staff_may('support_tickets', 'act')),
    (select max(checks.decided_at) from public.manual_age_checks as checks
      where public.staff_may('users', 'act')),
    (select max(requests.closed_at) from public.data_requests as requests
      where public.staff_may('data_requests', 'act')),
    (select max(checks.decided_at) from public.teacher_checks as checks
      where public.staff_may('schools', 'act')));
end;
$$;

-- The person's tickets in their data copy, with how each one ended.
create or replace function public.export_support_tickets_of(owner_id uuid) returns jsonb
    language sql stable security definer
    set search_path = ''
    as $$
  select coalesce(jsonb_agg(jsonb_build_object(
      'number', tickets.number, 'subject', tickets.subject, 'status', tickets.status,
      'category', tickets.category, 'channel', tickets.channel, 'language', tickets.language,
      'email_given', tickets.requester_email, 'created_at', tickets.created_at,
      'closed_at', tickets.closed_at, 'close_reason', tickets.close_reason,
      'merged_into', (select later.number from public.support_tickets as later where later.id = tickets.merged_into_ticket_id),
      'messages', coalesce((select jsonb_agg(jsonb_build_object(
          'from', case when messages.kind = 'staff_reply' then 'support_team' else 'you' end,
          'body', messages.body, 'channel', messages.channel, 'at', messages.created_at)
          order by messages.created_at)
        from public.support_ticket_messages as messages
        where messages.ticket_id = tickets.id and messages.kind <> 'internal_note'
          and (messages.kind = 'staff_reply' or messages.author_user_id = owner_id or messages.author_user_id is null)), '[]'::jsonb))
      order by tickets.created_at), '[]'::jsonb)
  from public.support_tickets as tickets
  where tickets.requester_user_id = owner_id;
$$;

-- The old date stays as a record: nothing is deleted by this change, and nothing writes the column
-- any more. A ticket's row, this date included, is still deleted two years after it closed.
comment on column public.support_tickets.solved_at is
  'When the ticket was marked solved, before Solved and Closed became one state (S1-E11-115). A record only: closed_at is the date that counts.';
