-- Members read named columns of their appeals, story restrictions and pictures (S1-E10-31).
--
-- A policy chooses which rows a member reads; a table grant opens every column of those rows. For these
-- three tables the grant now names the columns that are meant for the member, so a column added later stays
-- closed until a migration opens it (GDPR art. 5(1)(f), 25 and 32). No page changes: members and staff read
-- the tables through functions that check the caller and choose the columns themselves, and
-- server/picture-check.ts reads only columns that stay open.
--
-- What it does, in order: 1. the column grants; 2. a restriction that comes from a case names the case and
-- the note stays on the case; 3. Download my data gives the restriction and its dates, with the reason in the
-- statement of reasons, and the same fields for every picture. Database test: 659.


/* ---------- 1. Named columns ---------- */

revoke select on public.appeals from authenticated;
grant select (id, reference, user_id, statement_id, explanation, status, message_to_person, decided_at,
              created_at, updated_at)
  on public.appeals to authenticated;

revoke select on public.story_restrictions from authenticated;
grant select (id, user_id, story_id, lifted_at, created_at, updated_at)
  on public.story_restrictions to authenticated;

revoke select on public.picture_checks from authenticated;
grant select (id, user_id, bucket, path, kind, story_id, chapter_id, status, rights_confirmed_at,
              created_at, updated_at, deleted_at)
  on public.picture_checks to authenticated;


/* ---------- 2. A restriction from a case names the case ---------- */

/**
 * case_restriction_reason: the reason written on a story restriction that a decided case made.
 *
 * Input: the case's reference, or '%' for a pattern that finds every such reason. Returns: the text, in
 * English, for staff. Raises: nothing. Internal: decide_case() and export_held_about_of().
 */
create function public.case_restriction_reason(case_reference text)
returns text
language sql
immutable
set search_path = ''
as $$
  select 'Decided in case ' || case_reference || '. The note is on the case.';
$$;
revoke execute on function public.case_restriction_reason(text) from public, anon, authenticated;
comment on function public.case_restriction_reason(text) is
  'Internal: the reason on a story restriction that a decided case made (S1-E10-31).';

/**
 * decide_case: the steps every case decision shares: the decision row, carrying the action out,
 * the statement of reasons, closing the case and its reports, and the audit row (S1-E10-03a, 04,
 * 06, 08; restrict from QA-9; a ban needs the message to the person, S1-E13-14). As before, plus: a
 * restriction names the case instead of repeating its note (S1-E10-31).
 *
 * Inputs: the case row, the action, the staff note, the message to the person, the suspension
 * length and whether to send a statement of reasons. Returns nothing.
 * Errors: whatever the action's own function raises (a sanction on staff, for example).
 * Who calls it: admin_decide_case() and the other deciding functions (picture checks, copied work).
 */
create or replace function public.decide_case(
  target public.cases,
  chosen_action public.moderation_action,
  note_text text,
  message_to_person text,
  suspension_days integer,
  send_statement boolean
) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  sanction_id uuid;
  case_ground record;
begin
  -- Step 1: the decision row.
  insert into public.case_actions (case_id, user_id, action, note)
  values (target.id, (select auth.uid()), chosen_action, btrim(note_text));
  -- Step 2: carry the action out (S1-E10-06, S1-E10-08, QA-9). A sanction from a case gets no
  -- statement of its own: the case's statement covers it.
  if chosen_action in ('warn', 'suspend', 'ban') then
    sanction_id := public.admin_apply_sanction(target.user_id,
      case chosen_action when 'warn' then 'warning' when 'suspend' then 'suspension' else 'ban' end::public.sanction_kind,
      suspension_days, target.id, note_text, message_to_person);
  elsif chosen_action in ('hide', 'remove') then
    perform public.moderate_item(target.item_type, target.item_id, target.user_id,
      case chosen_action when 'hide' then 'hidden' else 'removed' end::public.moderated_state, target.id, note_text);
  elsif chosen_action = 'restrict' then
    -- A restricted story still opens from a link but leaves every list (S1-E11-08). The reason names the
    -- case, where staff read the note; the note is in one place only (S1-E10-31).
    insert into public.story_restrictions (user_id, story_id, restricted_by_user_id, reason)
    values (target.user_id, target.item_id, (select auth.uid()), public.case_restriction_reason(target.reference));
  elsif chosen_action = 'public_note' then
    perform public.add_copied_work_note(target);
  end if;
  -- Step 3: the statement of reasons (S1-E10-04), stored with the case.
  if chosen_action <> 'no_action' and send_statement then
    select * into case_ground from public.statement_ground_for_case(target);
    perform public.issue_statement_of_reasons(target.user_id, chosen_action::text::public.statement_action,
      case_ground.ground, case_ground.ground_key, message_to_person,
      jsonb_build_object('case_id', target.id, 'sanction_id', sanction_id, 'item_type', target.item_type,
        'item_id', target.item_id, 'automated_detection', target.source = 'picture_check',
        'restriction_ends_at', (select sanctions.ends_at from public.sanctions where sanctions.id = sanction_id)));
  end if;
  -- Step 4: the case and its reports; marking it decided tells the owner and the reporters.
  update public.cases set status = 'decided', decision = chosen_action, decided_at = now(),
    decided_by_user_id = (select auth.uid())
  where id = target.id;
  update public.reports set closed_at = now() where case_id = target.id and closed_at is null;
  -- Step 5: the audit row, in the same transaction.
  perform public.log_staff_action(
    'case.decided', 'cases', target.id::text, target.user_id, btrim(note_text),
    jsonb_build_object('status', 'open', 'tier', target.tier, 'top_reason', target.top_reason),
    jsonb_build_object('status', 'decided', 'action', chosen_action, 'suspension_days', suspension_days,
      'statement_sent', chosen_action <> 'no_action' and send_statement)
  );
end;
$$;

-- The restrictions that cases made before today: the case's action and the restriction were saved in the
-- same transaction, so they have the same time.
update public.story_restrictions
set reason = public.case_restriction_reason(cases.reference)
from public.cases
join public.case_actions on case_actions.case_id = cases.id and case_actions.action = 'restrict'
where cases.item_type = 'story' and cases.item_id = story_restrictions.story_id
  and case_actions.created_at = story_restrictions.created_at;


/* ---------- 3. Download my data ---------- */

/**
 * export_held_about_of: the rows staff tables hold about one person, for their data export (QA-7).
 *
 * Inputs: owner_id, the person the export is for.
 * Returns: one key per included table of data_export_held_tables(), each a list of rows (oldest
 *   first). Each list names its columns on purpose: never a staff member's ID or name, never an
 *   internal note (sanctions.note, moderated_items.note, data_requests.note), never a secret. As before,
 *   plus: a restriction from a case has no reason of its own (S1-E10-31).
 * Where it fits: export_tables_of() → my_data_export() and admin_data_request_export(). Internal.
 */
create or replace function public.export_held_about_of(owner_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    -- Warnings, suspensions, bans and reporting pauses on the account (DSA art. 23).
    'sanctions', coalesce((select jsonb_agg(jsonb_build_object(
        'kind', held.kind, 'starts_at', held.starts_at, 'ends_at', held.ends_at,
        'lifted_at', held.lifted_at, 'created_at', held.created_at) order by held.created_at)
      from public.sanctions as held where held.user_id = owner_id), '[]'::jsonb),
    -- What staff hid or removed of theirs, and when it was put back.
    'moderated_items', coalesce((select jsonb_agg(jsonb_build_object(
        'item_type', held.item_type, 'item_id', held.item_id, 'state', held.state,
        'restored_at', held.restored_at, 'created_at', held.created_at) order by held.created_at)
      from public.moderated_items as held where held.user_id = owner_id), '[]'::jsonb),
    -- Staff changes to their stories with the reason they were given. A removed passage's
    -- before and after are left out: they may hold the words removed to protect someone else.
    'story_revisions', coalesce((select jsonb_agg(jsonb_build_object(
        'story_id', held.story_id, 'chapter_id', held.chapter_id, 'change_kind', held.change_kind,
        'reason_code', held.reason_code, 'reason_text', held.reason_text,
        'before_values', case when held.change_kind = 'passage' then null else held.before_values end,
        'after_values', case when held.change_kind = 'passage' then null else held.after_values end,
        'created_at', held.created_at) order by held.created_at)
      from public.story_revisions as held where held.user_id = owner_id), '[]'::jsonb),
    -- Stories staff left out of Discover, shelves and search. After a decided case the reason is in the
    -- statement of reasons, which the export has too, so this one stays empty (S1-E10-31).
    'story_restrictions', coalesce((select jsonb_agg(jsonb_build_object(
        'story_id', held.story_id,
        'reason', case when held.reason like public.case_restriction_reason('%') then null else held.reason end,
        'lifted_at', held.lifted_at,
        'created_at', held.created_at) order by held.created_at)
      from public.story_restrictions as held where held.user_id = owner_id), '[]'::jsonb),
    -- The public "copies a published work" notes on their stories.
    'copied_work_notes', coalesce((select jsonb_agg(jsonb_build_object(
        'story_id', held.story_id, 'created_at', held.created_at) order by held.created_at)
      from public.copied_work_notes as held where held.user_id = owner_id), '[]'::jsonb),
    -- Their own requests to see, move, correct or delete their data.
    'data_requests', coalesce((select jsonb_agg(jsonb_build_object(
        'reference', held.reference, 'request_type', held.request_type, 'channel', held.channel,
        'received_on', held.received_on, 'due_on', held.due_on, 'extended_to', held.extended_to,
        'extension_reason', held.extension_reason, 'state', held.state, 'outcome', held.outcome,
        'closed_at', held.closed_at, 'created_at', held.created_at) order by held.created_at)
      from public.data_requests as held where held.user_id = owner_id), '[]'::jsonb),
    -- The scrambled sign-up address (a keyed hash, never the address; kept 30 days, Q48).
    'sign_up_ips', coalesce((select jsonb_agg(jsonb_build_object(
        'ip_scrambled', held.ip_scrambled, 'ip_period', held.ip_period,
        'created_at', held.created_at) order by held.created_at)
      from public.sign_up_ips as held where held.user_id = owner_id), '[]'::jsonb),
    -- For someone who works for us: their staff roles, permissions, intern mark and on-call turns.
    'staff_roles', coalesce((select jsonb_agg(jsonb_build_object(
        'role', held.role, 'created_at', held.created_at) order by held.created_at)
      from public.staff_roles as held where held.user_id = owner_id), '[]'::jsonb),
    'staff_permissions', coalesce((select jsonb_agg(jsonb_build_object(
        'permission', held.permission, 'created_at', held.created_at) order by held.created_at)
      from public.staff_permissions as held where held.user_id = owner_id), '[]'::jsonb),
    -- Custom roles they hold (S1-E11-33): the role's name and when it was given.
    'staff_custom_role_holders', coalesce((select jsonb_agg(jsonb_build_object(
        'role', roles.name, 'created_at', held.created_at) order by held.created_at)
      from public.staff_custom_role_holders as held
      join public.staff_custom_roles as roles on roles.id = held.custom_role_id
      where held.user_id = owner_id), '[]'::jsonb),
    'staff_interns', coalesce((select jsonb_agg(jsonb_build_object(
        'created_at', held.created_at) order by held.created_at)
      from public.staff_interns as held where held.user_id = owner_id), '[]'::jsonb),
    'on_call_rota', coalesce((select jsonb_agg(jsonb_build_object(
        'starts_at', held.starts_at, 'ends_at', held.ends_at) order by held.starts_at)
      from public.on_call_rota as held where held.user_id = owner_id), '[]'::jsonb));
$$;

/**
 * export_pictures_of: the pictures a person uploaded, for their data export (S1-E10-31).
 *
 * Inputs: owner_id, the person the export is for.
 * Returns: a list of rows, oldest first, with the same fields for every picture. The scrambled address is
 *   there while the picture is within the days we keep one (scrambled_ip_keep_days, 30) and empty after,
 *   by the picture's age alone. A column added later stays out until it is written here.
 * Where it fits: export_tables_of() → my_data_export() and admin_data_request_export(). Internal.
 */
create function public.export_pictures_of(owner_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', owned.id, 'user_id', owned.user_id, 'bucket', owned.bucket, 'path', owned.path, 'kind', owned.kind,
      'story_id', owned.story_id, 'chapter_id', owned.chapter_id, 'status', owned.status,
      'rights_confirmed_at', owned.rights_confirmed_at, 'created_at', owned.created_at,
      'updated_at', owned.updated_at, 'deleted_at', owned.deleted_at,
      'uploader_ip_scrambled', case when address.is_kept then owned.uploader_ip_scrambled end,
      'uploader_ip_period', case when address.is_kept then owned.uploader_ip_period end)
      order by owned.created_at), '[]'::jsonb)
  from public.picture_checks as owned
  cross join lateral (select owned.created_at >= now()
    - make_interval(days => public.keep_setting('scrambled_ip_keep_days', 30)) as is_kept) as address
  where owned.user_id = owner_id;
$$;
revoke execute on function public.export_pictures_of(uuid) from public, anon, authenticated;
comment on function public.export_pictures_of(uuid) is
  'Internal: the pictures a person uploaded, with the same named fields for each, for their data export (S1-E10-31).';

/**
 * export_tables_of: the person's rows of every table Download my data includes (S1-E13-02), then
 * the support tickets and what staff tables hold about them (QA-7). As before, plus: pictures come from
 * export_pictures_of(), with named fields (S1-E10-31).
 *
 * Inputs: owner_id, the person the export is for. Returns: one key per table. Raises: nothing.
 * Where it fits: my_data_export() and admin_data_request_export(). Internal.
 */
create or replace function public.export_tables_of(owner_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  result jsonb := '{}'::jsonb;
  entry record;
  table_rows jsonb;
begin
  -- Step 1: every included table of data_export_tables(), the person's own rows.
  for entry in select listed.table_name from public.data_export_tables() as listed
               where listed.is_included and listed.table_name <> 'picture_checks'
               order by listed.table_name loop
    execute format(
      'select coalesce(jsonb_agg(public.export_row_for_owner(to_jsonb(owned)) order by owned.created_at), ''[]''::jsonb)
       from public.%I as owned where owned.user_id = $1', entry.table_name)
      into table_rows using owner_id;
    result := result || jsonb_build_object(entry.table_name, table_rows);
  end loop;
  -- Step 2: their pictures, with the fields listed in export_pictures_of() (S1-E10-31).
  result := result || jsonb_build_object('picture_checks', public.export_pictures_of(owner_id));
  -- Step 3: the support tickets, then what staff tables hold about them (QA-7).
  result := result || jsonb_build_object('support_tickets', public.export_support_tickets_of(owner_id));
  return result || jsonb_build_object('held_about_you', public.export_held_about_of(owner_id));
end;
$$;
