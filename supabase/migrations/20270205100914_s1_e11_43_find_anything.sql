-- S1-E11-43: Find anything, one search box for every kind of staff record (STAFF-1; staff
-- redesign approved by Robert, 27 Nov 2026).
--
-- What it adds:
--   - admin_staff_search(query): the records a staff member may open that match what they typed,
--     at most 5 per group (accounts, cases, stories, support tickets, data requests, appeals), each
--     as kind, ID, label, a few words of detail, the area and whether it is an exact code (criteria
--     2, 3 and 6). The Pages group is the side menu's own list, filtered in the browser.
--   - admin_staff_recent_records(): the caller's last 8 opened records (S1-E11-42) with a label
--     each, only those they may still open, for Recent in the empty search box.
-- Who calls it: src/features/staff/api/staffSearch.ts (StaffSearchDialog, Ctrl K or Cmd K).
-- Rules:
--   - Each group checks its own area with staff_may(), which asks for a staff session too
--     (architecture 1.8.3); a case and an appeal also need may_see_case() for safeguarding.
--   - A search by a whole email address is for owner, admin, moderator and support (the Users
--     area): the account shows with its email masked, and the search is logged as a sensitive read
--     whether or not an account matched (criterion 4; architecture 1.8.3).
--   - It never reads or returns message text or chapter text (the story's legal note): accounts
--     match on username, pen name, user ID and email; stories on title and ID; tickets on number
--     and subject; cases, data requests and appeals on their reference.

/**
 * staff_search_accounts_of: the accounts group of Find anything.
 *
 * Inputs: wanted, what the person typed, trimmed (at least 2 characters).
 * Returns: at most 5 accounts as (kind 'account', the user ID, '@handle', the pen name or the
 *   masked email, 'users', is_exact).
 * Errors: none; the caller checked the Users area.
 * Where it fits: admin_staff_search(), step 3. A whole email address is matched only exactly,
 *   shown masked and logged, even when nothing matches (criterion 4).
 */
create function public.staff_search_accounts_of(wanted text)
returns table (kind text, record_id text, label text, detail text, area text, is_exact boolean)
language plpgsql
security definer
set search_path = ''
as $$
declare
  lowered text := lower(wanted);
  is_email boolean := lowered ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$';
  is_user_id boolean := lowered ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';
  -- The username form of the words; a skeleton under 2 characters matches no username.
  skeleton text := public.username_skeleton(btrim(wanted, ' @'));
  found_count integer := 0;
  found record;
begin
  -- Step 1: a whole email address finds at most one account, by the exact address.
  if is_email then
    for found in
      select profiles.id, profiles.handle, users.email
      from public.profiles join auth.users on users.id = profiles.id
      where lower(users.email) = lowered
      limit 1
    loop
      found_count := found_count + 1;
      -- The read is logged naming the account, never the address (architecture 1.8.3).
      perform public.log_staff_action('sensitive_read.account_found_by_email', 'profiles',
        found.id::text, found.id);
      return query select 'account'::text, found.id::text, '@' || coalesce(found.handle, ''),
        public.mask_email(found.email), 'users'::text, true;
    end loop;
    -- Step 2: a search by email that found nobody is logged too: the search itself is the read.
    if found_count = 0 then
      perform public.log_staff_action('sensitive_read.email_search_no_match', 'profiles');
    end if;
    return;
  end if;

  -- Step 3: a user ID, then usernames from their start, then pen names containing the words.
  return query
    select 'account'::text, profiles.id::text, '@' || coalesce(profiles.handle, ''),
           coalesce(profiles.pen_name, ''), 'users'::text,
           is_user_id and profiles.id::text = lowered
    from public.profiles
    where (is_user_id and profiles.id::text = lowered)
       or (char_length(skeleton) >= 2 and starts_with(profiles.handle_skeleton, skeleton))
       or strpos(lower(coalesce(profiles.pen_name, '')), lowered) > 0
    order by (is_user_id and profiles.id::text = lowered) desc, profiles.handle nulls last
    limit 5;
end;
$$;
comment on function public.staff_search_accounts_of(text) is
  'Internal: the accounts group of admin_staff_search(), an email search masked and logged (S1-E11-43).';
revoke all on function public.staff_search_accounts_of(text) from public, anon, authenticated;

/**
 * staff_search_records_of: the cases, stories, tickets, data requests and appeals groups of Find
 * anything, each only when the caller may open that area.
 *
 * Inputs: wanted, what the person typed, trimmed (at least 2 characters).
 * Returns: at most 5 rows per group as (kind, the ID the record page takes, label, detail, area,
 *   is_exact). A case opens by its row ID, a ticket by its number, an appeal by its reference.
 * Errors: none.
 * Where it fits: admin_staff_search(), step 4. Matches only codes, IDs, titles and subjects,
 *   never message or chapter text (the story's legal note).
 */
create function public.staff_search_records_of(wanted text)
returns table (kind text, record_id text, label text, detail text, area text, is_exact boolean)
language plpgsql
security definer
set search_path = ''
as $$
declare
  lowered text := lower(wanted);
  is_row_id boolean := lowered ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';
  ticket_number text := substring(wanted from '^#?([0-9]{1,18})$');
begin
  -- Step 1: cases by reference (R-2318, TCO-0001), safeguarding ones only with that permission.
  if public.staff_may('moderation', 'view') then
    return query
      select 'case'::text, cases.id::text, cases.reference, cases.status::text, 'moderation'::text,
             lower(cases.reference) = lowered
      from public.cases
      where starts_with(lower(cases.reference), lowered)
        and public.may_see_case(cases.is_safeguarding)
      order by lower(cases.reference) = lowered desc, cases.received_at desc
      limit 5;
  end if;
  -- Step 2: stories by ID or title, with the writer's username.
  if public.staff_may('stories', 'view') then
    return query
      select 'story'::text, stories.id::text, stories.title, '@' || coalesce(profiles.handle, ''),
             'stories'::text, is_row_id and stories.id::text = lowered
      from public.stories join public.profiles on profiles.id = stories.user_id
      where (is_row_id and stories.id::text = lowered)
         or strpos(lower(stories.title), lowered) > 0
      order by (is_row_id and stories.id::text = lowered) desc, stories.updated_at desc
      limit 5;
  end if;
  -- Step 3: support tickets by number (42 or #42) or subject.
  if public.staff_may('support_tickets', 'view') then
    return query
      select 'ticket'::text, support_tickets.number::text, support_tickets.subject,
             '#' || support_tickets.number::text, 'support_tickets'::text,
             support_tickets.number::text = ticket_number
      from public.support_tickets
      where support_tickets.number::text = ticket_number
         or strpos(lower(support_tickets.subject), lowered) > 0
      order by support_tickets.number::text = ticket_number desc, support_tickets.last_message_at desc
      limit 5;
  end if;
  -- Step 4: data requests by reference (D-000012).
  if public.staff_may('data_requests', 'view') then
    return query
      select 'data_request'::text, data_requests.id::text, data_requests.reference,
             data_requests.request_type::text, 'data_requests'::text,
             lower(data_requests.reference) = lowered
      from public.data_requests
      where starts_with(lower(data_requests.reference), lowered)
      order by lower(data_requests.reference) = lowered desc, data_requests.received_on desc
      limit 5;
  end if;
  -- Step 5: appeals by reference, with the same safeguarding rule as their case.
  if public.staff_may('appeals', 'view') then
    return query
      select 'appeal'::text, appeals.reference, appeals.reference, appeals.status::text,
             'appeals'::text, lower(appeals.reference) = lowered
      from public.appeals
      join public.statements_of_reasons on statements_of_reasons.id = appeals.statement_id
      left join public.cases on cases.id = statements_of_reasons.case_id
      where starts_with(lower(appeals.reference), lowered)
        and public.may_see_case(coalesce(cases.is_safeguarding, false))
      order by lower(appeals.reference) = lowered desc, appeals.created_at desc
      limit 5;
  end if;
end;
$$;
comment on function public.staff_search_records_of(text) is
  'Internal: the cases, stories, tickets, data requests and appeals groups of admin_staff_search() (S1-E11-43).';
revoke all on function public.staff_search_records_of(text) from public, anon, authenticated;

/**
 * admin_staff_search: Find anything, the staff search box (S1-E11-43).
 *
 * Inputs: query, what the person typed.
 * Returns: one row per match: kind (account, case, story, ticket, data_request or appeal),
 *   record_id (what the record's page takes in its address), label, detail (a few words), area
 *   and is_exact (true for an exact code, which Enter opens straight away). At most 5 per group,
 *   only groups the caller's role may open; nothing for fewer than 2 characters.
 * Errors: insufficient_privilege (42501) for anyone who isn't staff in a staff session
 *   (criterion 5).
 * Where it fits: StaffSearchDialog → api/staffSearch.ts → here; a search by email is logged
 *   (staff_search_accounts_of).
 */
create function public.admin_staff_search(query text)
returns table (kind text, record_id text, label text, detail text, area text, is_exact boolean)
language plpgsql
security definer
set search_path = ''
as $$
declare
  wanted text := btrim(coalesce(query, ''));
begin
  -- Step 1: staff only, in a staff session.
  if not (public.is_staff() and public.is_staff_session()) then
    raise exception 'Only staff in a staff session can use Find anything.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  -- Step 2: too short to search finds nothing (no listing every record by typing one letter).
  if char_length(btrim(wanted, ' @#')) < 2 then
    return;
  end if;
  -- Step 3: accounts, for the Users area (owner, admin, moderator, support).
  if public.staff_may('users', 'view') then
    return query select * from public.staff_search_accounts_of(wanted);
  end if;
  -- Step 4: every other group, each behind its own area.
  return query select * from public.staff_search_records_of(wanted);
end;
$$;
comment on function public.admin_staff_search(text) is
  'Staff: Find anything, at most 5 records per group the caller may open, an email search masked and logged (S1-E11-43).';
revoke all on function public.admin_staff_search(text) from public, anon;
grant execute on function public.admin_staff_search(text) to authenticated;

/**
 * admin_staff_recent_records: the caller's last opened records with a label each, for Recent in
 * the empty search box (S1-E11-42, criterion 3; shown by S1-E11-43).
 *
 * Inputs: none; reads the caller's own staff_preferences row.
 * Returns: one row per recent record the caller may still open, newest first: kind (account,
 *   case, story, ticket, data_request or mail), record_id, label, detail and area. A record that
 *   is gone or whose area the role lost is left out.
 * Errors: insufficient_privilege (42501) for anyone who isn't staff in a staff session.
 * Where it fits: StaffSearchDialog → api/staffSearch.ts → here; the list itself is kept by
 *   remember_staff_record().
 */
create function public.admin_staff_recent_records()
returns table (kind text, record_id text, label text, detail text, area text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  remembered record;
  is_row_id boolean;
begin
  -- Step 1: staff only, in a staff session.
  if not (public.is_staff() and public.is_staff_session()) then
    raise exception 'Only staff in a staff session keep recent records.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  -- Step 2: each remembered record in order, labelled from its own table if still allowed.
  for remembered in
    select entry ->> 'kind' as record_kind, entry ->> 'id' as id_text
    from public.staff_preferences,
         jsonb_array_elements(staff_preferences.recent_records) with ordinality as listed (entry, position)
    where staff_preferences.user_id = (select auth.uid())
    order by position
  loop
    is_row_id := remembered.id_text ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';
    return query select * from public.staff_recent_record_label(remembered.record_kind,
      remembered.id_text, is_row_id);
  end loop;
end;
$$;

/**
 * staff_recent_record_label: one recent record's label, when the caller may still open it.
 *
 * Inputs: record_kind, id_text (as remembered from the address) and is_row_id (whether id_text
 *   is a row ID; a text that isn't one is never cast, it compares as null and matches nothing).
 * Returns: zero or one row as (kind, record_id, label, detail, area).
 * Errors: none.
 * Where it fits: admin_staff_recent_records(), step 2.
 */
create function public.staff_recent_record_label(record_kind text, id_text text, is_row_id boolean)
returns table (kind text, record_id text, label text, detail text, area text)
language sql
stable
security definer
set search_path = ''
as $$
  select 'account', profiles.id::text, '@' || coalesce(profiles.handle, ''),
         coalesce(profiles.pen_name, ''), 'users'
  from public.profiles
  where record_kind = 'account' and profiles.id = (case when is_row_id then id_text::uuid end)
    and public.staff_may('users', 'view')
  union all
  select 'case', cases.id::text, cases.reference, cases.status::text, 'moderation'
  from public.cases
  where record_kind = 'case' and cases.id = (case when is_row_id then id_text::uuid end)
    and public.may_see_case(cases.is_safeguarding)
  union all
  select 'story', stories.id::text, stories.title, '', 'stories'
  from public.stories
  where record_kind = 'story' and stories.id = (case when is_row_id then id_text::uuid end)
    and public.staff_may('stories', 'view')
  union all
  select 'ticket', support_tickets.number::text, support_tickets.subject,
         '#' || support_tickets.number::text, 'support_tickets'
  from public.support_tickets
  where record_kind = 'ticket' and support_tickets.number::text = id_text
    and public.staff_may('support_tickets', 'view')
  union all
  select 'data_request', data_requests.id::text, data_requests.reference,
         data_requests.request_type::text, 'data_requests'
  from public.data_requests
  where record_kind = 'data_request' and data_requests.id = (case when is_row_id then id_text::uuid end)
    and public.staff_may('data_requests', 'view')
  union all
  select 'mail', threads.reference, threads.subject, threads.reference, 'moderation'
  from public.moderator_mail_threads as threads
  where record_kind = 'mail' and threads.reference = id_text
    and public.staff_may('moderation', 'view');
$$;
comment on function public.staff_recent_record_label(text, text, boolean) is
  'Internal: one recent record''s label for admin_staff_recent_records(), when the caller may open it (S1-E11-43).';
revoke all on function public.staff_recent_record_label(text, text, boolean) from public, anon, authenticated;

comment on function public.admin_staff_recent_records() is
  'Staff: the caller''s last opened records with labels, only those they may still open (S1-E11-42, S1-E11-43).';
revoke all on function public.admin_staff_recent_records() from public, anon;
grant execute on function public.admin_staff_recent_records() to authenticated;
