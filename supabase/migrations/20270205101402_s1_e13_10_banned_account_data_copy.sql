/*
 * S1-E13-10: a banned person gets a copy of their data with the ban notice (Laura, LEGAL, and Vera,
 * PRIVACY, 23 Dec 2026; part a of three: S1-E13-11 deletes on request, S1-E13-12 runs the nightly jobs).
 *
 * Why: a ban blocks sign-in, so Download my data is out of reach, and the right to a copy (GDPR art. 15
 * and 20) doesn't end with a ban.
 *
 * What it does:
 * 1. The switch `banned_account_rights`, shared by the three parts and off until Terms 1.1 and Privacy
 *    1.4 go live with them (S1-E14-12). While it is off nothing below sends or opens anything.
 * 2. The email about a ban holds a one-time link. Only the scrambled token is stored, in
 *    banned_account_copy_links. The link works for seven days, and for one hour after the first
 *    opening, like the parent's link (ADMIN-2c3).
 * 3. The copy is made in the person's own browser after a button press, as Download my data is
 *    (ADR 0012), so no file with their data is stored and staff see none of it.
 * 4. An item that is illegal to share is left out, and the email and the page name it and say why.
 *    Breaking our own rules is no reason to leave something out.
 * 5. A suspected or confirmed sexual image of a child, or an address that was never confirmed: nothing
 *    is sent by itself. Staff check first, then send the link from the account page.
 * Other people's words and the names of reporters stay out, because the copy is the one that Download
 * my data makes (export_tables_of()).
 * 6. The reasons, which the ban email holds since S1-E13-14, no longer call the ban final, and they also
 *    go into a link staff send to an address that was never confirmed: no ban email could reach it.
 * Test: supabase/tests/database/623-banned-account-data-copy.test.sql.
 */

/* ---------- 1. The switch and the time limits ---------- */

insert into public.feature_flags (key, is_enabled, is_public, description)
values
  ('banned_account_rights', false, false,
   'While on, a ban notice holds a link to a copy of the person''s data, and banned accounts are deleted by the rules of S1-E13-11 and S1-E13-12. Switch it on only together with Terms 1.1 and Privacy notice 1.4 (S1-E14-12). Off: a ban keeps everything and sends no copy.')
on conflict (key) do nothing;

insert into public.settings (key, value, is_public, description) values
  ('banned_copy_link_days', '7', false,
   'How many days the link to a banned person''s data copy works (S1-E13-10).'),
  ('banned_copy_open_hours', '1', false,
   'How many hours a banned person''s data copy stays open after the first press on the button (S1-E13-10).')
on conflict (key) do nothing;


/* ---------- 2. The links ---------- */

create table public.banned_account_copy_links (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  sanction_id uuid not null unique references public.sanctions (id) on delete cascade,
  token_hash text unique,
  sent_at timestamptz,
  expires_at timestamptz,
  opened_at timestamptz,
  checked_for text[],
  checked_at timestamptz,
  checked_by_user_id uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint banned_account_copy_links_hash_shape check (token_hash ~ '^[0-9a-f]{64}$'),
  constraint banned_account_copy_links_checked_for_is_known check (
    checked_for <@ array['child_image', 'email_not_confirmed'] and cardinality(checked_for) > 0),
  constraint banned_account_copy_links_check_fields_go_together check ((checked_for is null) = (checked_at is null)),
  constraint banned_account_copy_links_sent_fields_go_together check (
    (token_hash is null) = (sent_at is null) and (token_hash is null) = (expires_at is null))
);
comment on table public.banned_account_copy_links is
  'kind: staff
The link to a banned person''s data copy, one row per ban: only the scrambled token, when it was sent and opened, and who on staff checked it. Never the copy (S1-E13-10; GDPR art. 15).';
comment on column public.banned_account_copy_links.checked_for is
  'What staff checked before they pressed Send (the reasons from banned_copy_checks()), or null when nothing needed a check. A check counts only for the same reasons.';
comment on column public.banned_account_copy_links.checked_at is
  'When staff pressed Send after that check; without it a link that needs a check never leaves.';

alter table public.banned_account_copy_links enable row level security;
revoke all on public.banned_account_copy_links from public, anon, authenticated;
grant select on public.banned_account_copy_links to authenticated;

/*
 * banned_account_copy_links_select_staff: staff who may see sanctions read when a link was sent and
 * opened, for the account page. Nobody else, the banned person included, reads the table; every write
 * goes through the functions below.
 */
create policy banned_account_copy_links_select_staff
  on public.banned_account_copy_links for select to authenticated
  using ((select public.staff_may('user_sanctions', 'view')));

create index banned_account_copy_links_user_id_idx on public.banned_account_copy_links (user_id);
create index banned_account_copy_links_checked_by_idx on public.banned_account_copy_links (checked_by_user_id);

create trigger banned_account_copy_links_set_updated_at before update on public.banned_account_copy_links
  for each row execute function public.set_updated_at();
create trigger banned_account_copy_links_refuse_user_id_change before update on public.banned_account_copy_links
  for each row execute function public.refuse_user_id_change();


/* ---------- 3. What may leave by itself, and what is left out ---------- */

/**
 * case_was_overturned: whether the person won an appeal against a case's decision.
 *
 * Input: the case's ID. Returns: true after a won appeal. Internal.
 */
create function public.case_was_overturned(target_case_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.appeals
    join public.statements_of_reasons on statements_of_reasons.id = appeals.statement_id
    where statements_of_reasons.case_id = target_case_id and appeals.status = 'overturned');
$$;

/**
 * child_image_cases_of: the cases about a suspected or confirmed sexual image of a child on one account.
 *
 * A case counts while it is undecided and after a decision that stands. "No action" and a won appeal
 * take it off the list.
 * Input: the account's user ID. Returns: the cases. Raises: nothing. Internal.
 */
create function public.child_image_cases_of(target_user_id uuid)
returns setof public.cases
language sql
stable
security definer
set search_path = ''
as $$
  select cases.* from public.cases
  where cases.user_id = target_user_id
    and (cases.top_reason = 'child_sexual_content'
         or exists (select 1 from public.abuse_image_evidence where abuse_image_evidence.case_id = cases.id))
    and cases.decision is distinct from 'no_action'
    and not public.case_was_overturned(cases.id);
$$;

/**
 * banned_copy_checks: every reason why the link to a data copy can't leave by itself.
 *
 * Input: the banned account's user ID. Returns a list, empty when the link may leave:
 *   'case_open': a case about a sexual image of a child is undecided, or its notice still waits for the
 *     police report or the 24 hours (S1-E10-18). Nobody can send the link yet, because it could warn a
 *     suspect;
 *   'child_image': such a case was decided. Safeguarding staff check the copy and the message first;
 *   'email_not_confirmed': the address was never confirmed, so staff first check who is asking.
 * The last one stands beside a case about a child: otherwise nobody would see that the letter could tell
 * a stranger about it (Vera, PRIVACY, 23 Dec 2026).
 * Vera (PRIVACY) and Laura (LEGAL), 23 Dec 2026. Internal.
 */
create function public.banned_copy_checks(target_user_id uuid)
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  select array_remove(array[
    case
      when exists (select 1 from public.child_image_cases_of(target_user_id) as found where found.decided_at is null)
        or exists (select 1 from public.abuse_image_notices
                   where abuse_image_notices.user_id = target_user_id and abuse_image_notices.sent_at is null)
        then 'case_open'
      when exists (select 1 from public.child_image_cases_of(target_user_id))
        or exists (select 1 from public.abuse_image_evidence
                   where abuse_image_evidence.user_id = target_user_id and abuse_image_evidence.case_id is null)
        then 'child_image'
    end,
    case when not exists (select 1 from auth.users
                          where users.id = target_user_id and users.email_confirmed_at is not null)
      then 'email_not_confirmed' end], null);
$$;

/**
 * banned_copy_left_out: the items that are illegal to share, so they stay out of the copy.
 *
 * An item counts when a decision that stands took it down as a sexual image of a child, as terrorist
 * content or on an authority's order. Every other reason, copyright and our own rules included, leaves
 * the item in the copy: the person made it, and giving it back to them isn't publishing it.
 * Input: the account's user ID. Returns: one row per item, with what the email needs to name it: the
 *   story's title and the chapter's number, never a comment's or a post's words. Internal.
 */
create function public.banned_copy_left_out(target_user_id uuid)
returns table (case_id uuid, case_reference text, item_type public.reportable_type, item_id uuid,
               reason text, story_title text, chapter_position integer)
language sql
stable
security definer
set search_path = ''
as $$
  select distinct on (cases.item_type, cases.item_id)
    cases.id, cases.reference, cases.item_type, cases.item_id,
    case when cases.top_reason in ('child_sexual_content', 'terrorism') then cases.top_reason::text
         else 'authority_order' end,
    stories.title, chapters.position
  from public.cases
  left join public.comments on cases.item_type = 'comment' and comments.id = cases.item_id
  left join public.picture_checks on cases.item_type = 'picture' and picture_checks.id = cases.item_id
  left join public.chapters on chapters.id = case cases.item_type
    when 'chapter' then cases.item_id when 'comment' then comments.chapter_id
    when 'picture' then picture_checks.chapter_id end
  left join public.stories on stories.id = case cases.item_type
    when 'story' then cases.item_id when 'picture' then coalesce(picture_checks.story_id, chapters.story_id)
    else chapters.story_id end
  where cases.user_id = target_user_id
    and cases.status = 'decided' and cases.decision <> 'no_action'
    and (cases.top_reason in ('child_sexual_content', 'terrorism') or cases.source = 'authority_order')
    and not public.case_was_overturned(cases.id)
  order by cases.item_type, cases.item_id, cases.decided_at desc;
$$;

/**
 * banned_copy_left_out_json: the same list for the email and the page, without IDs.
 *
 * Returns: [{"item_type","reason","reference","story_title","chapter_position"}]. Internal.
 */
create function public.banned_copy_left_out_json(target_user_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
      'item_type', left_out.item_type, 'reason', left_out.reason, 'reference', left_out.case_reference,
      'story_title', left_out.story_title, 'chapter_position', left_out.chapter_position)
    order by left_out.case_reference), '[]'::jsonb)
  from public.banned_copy_left_out(target_user_id) as left_out;
$$;

/**
 * banned_copy_left_out_ids: the IDs that rows of the copy may not name.
 *
 * Returns three arrays: the left-out items; the left-out stories; and the left-out chapters, with every
 * chapter of a left-out story. Internal: the filter below and the picture rule.
 */
create function public.banned_copy_left_out_ids(target_user_id uuid,
  out item_ids uuid[], out story_ids uuid[], out chapter_ids uuid[])
language sql
stable
security definer
set search_path = ''
as $$
  with left_out as (select * from public.banned_copy_left_out(target_user_id))
  select
    coalesce((select array_agg(left_out.item_id) from left_out), '{}'),
    coalesce((select array_agg(left_out.item_id) from left_out where left_out.item_type = 'story'), '{}'),
    coalesce((select array_agg(chapters.id) from public.chapters
              where exists (select 1 from left_out
                            where (left_out.item_type = 'chapter' and left_out.item_id = chapters.id)
                               or (left_out.item_type = 'story' and left_out.item_id = chapters.story_id))), '{}');
$$;

/**
 * export_rows_without: one table of the copy without the rows about left-out items.
 *
 * Inputs: the table's name; its rows (a JSON array); the three ID lists above.
 * A row goes when it is a left-out item, or when it belongs to a left-out story, chapter, comment or
 * post (its earlier versions and pictures, for example). The person's own comments under a left-out
 * chapter stay, because only the item itself is left out.
 * Returns: the rows that stay. Internal.
 */
create function public.export_rows_without(table_name text, table_rows jsonb,
  item_ids uuid[], story_ids uuid[], chapter_ids uuid[])
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select coalesce(jsonb_agg(listed.entry order by listed.position), '[]'::jsonb)
  from jsonb_array_elements(table_rows) with ordinality as listed(entry, position)
  where not coalesce(listed.entry ->> 'id' = any (item_ids::text[]), false)
    and not coalesce(listed.entry ->> 'item_id' = any (item_ids::text[]) and table_name <> 'moderated_items', false)
    and not coalesce(listed.entry ->> 'comment_id' = any (item_ids::text[]), false)
    and not coalesce(listed.entry ->> 'post_id' = any (item_ids::text[]), false)
    and not coalesce(listed.entry ->> 'story_id' = any (story_ids::text[]), false)
    and (table_name = 'comments'
         or not coalesce(listed.entry ->> 'chapter_id' = any (chapter_ids::text[]), false));
$$;

/**
 * export_without_left_out: the data file without the items that are illegal to share.
 *
 * Inputs: the data file (data_export_of()); the account's user ID.
 * Returns: the data file. It is unchanged when nothing is left out. A decision's own row stays, without
 *   its summary, because the summary quotes the item. A left-out profile loses its words.
 * Internal: open_banned_copy().
 */
create function public.export_without_left_out(document jsonb, target_user_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  ids record;
  case_ids text[];
  entry record;
  held jsonb;
  tables jsonb := document -> 'tables';
begin
  select * into ids from public.banned_copy_left_out_ids(target_user_id);
  if ids.item_ids = '{}' then
    return document;
  end if;
  -- Step 1: the person's own tables.
  for entry in select * from jsonb_each(tables) where jsonb_typeof(value) = 'array' loop
    tables := jsonb_set(tables, array[entry.key],
      public.export_rows_without(entry.key, entry.value, ids.item_ids, ids.story_ids, ids.chapter_ids));
  end loop;
  -- Step 2: what staff tables hold about them (a story's earlier title, for example).
  held := coalesce(tables -> 'held_about_you', '{}'::jsonb);
  for entry in select * from jsonb_each(held) where jsonb_typeof(value) = 'array' loop
    held := jsonb_set(held, array[entry.key],
      public.export_rows_without(entry.key, entry.value, ids.item_ids, ids.story_ids, ids.chapter_ids));
  end loop;
  tables := jsonb_set(tables, '{held_about_you}', held);
  -- Step 3: the statements about those items keep everything but the summary.
  select array_agg(left_out.case_id::text) into case_ids from public.banned_copy_left_out(target_user_id) as left_out;
  tables := jsonb_set(tables, '{statements_of_reasons}', coalesce((
    select jsonb_agg(case when statement.entry ->> 'case_id' = any (case_ids)
                          then statement.entry || '{"item_summary": null}' else statement.entry end
                     order by statement.position)
    from jsonb_array_elements(tables -> 'statements_of_reasons') with ordinality as statement(entry, position)),
    '[]'::jsonb));
  document := jsonb_set(document, '{tables}', tables);
  -- Step 4: a profile that is itself the illegal item.
  if target_user_id = any (ids.item_ids) then
    document := jsonb_set(document, '{account,profile}', (document #> '{account,profile}')
      || '{"pen_name": null, "bio": null, "headline": null, "website_url": null, "signature": null}');
  end if;
  return document;
end;
$$;


/* ---------- 4. The data file for one account ---------- */

/**
 * data_export_held_tables: every staff table with a user_id, and whether the data copy holds it (QA-7).
 *
 * Returns: one row for each table, with the reason when it is left out. Changed here: adds
 * banned_account_copy_links. Database test 298 fails when a table is missing. Raises: nothing.
 * Called by: export_held_about_of() and test 298.
 */
create or replace function public.data_export_held_tables()
returns table (table_name text, is_included boolean, why_left_out text)
language sql
immutable
set search_path = ''
as $$
  values
    ('abuse_image_evidence', false, 'evidence kept for the police about a suspected child abuse image; handing it out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('abuse_image_addresses', false, 'the sign-up and session addresses kept for the police with the evidence above, for 12 months; handing them out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('abuse_image_notices', false, 'a notice that waits until the police report about a suspected child abuse image is logged; naming it before then could harm an investigation (GDPR art. 23; lawyer to check), and once it leaves the person has it as a statement of reasons, which is included'),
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

/**
 * data_export_of: the data file about one account, as Download my data gives it.
 *
 * Input: the account's user ID. Returns: the file. Raises: nothing.
 * Moved out of my_data_export() so the banned person's copy is the same file.
 * Internal: my_data_export() (S1-E13-02) and open_banned_copy() (S1-E13-10).
 */
create function public.data_export_of(owner_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  tables jsonb := public.export_tables_of(owner_id);
  closed_at timestamptz;
begin
  -- Step 1: when the account is closing, the stories hidden by the closing count as live.
  select account_deletions.requested_at into closed_at from public.account_deletions
  where account_deletions.user_id = owner_id
    and account_deletions.cancelled_at is null and account_deletions.completed_at is null;
  if closed_at is not null then
    tables := public.export_stories_as_before_closing(tables, closed_at);
  end if;
  -- Step 2: the data file.
  return jsonb_build_object(
    'format', 'data-export/1',
    'made_at', now(),
    'user_id', owner_id,
    'account', public.export_account_of(owner_id),
    'library', public.export_library_of(owner_id),
    'tables', tables);
end;
$$;

/**
 * my_data_export: the signed-in person's data file (S1-E13-02), now through data_export_of().
 *
 * Returns: the file. Raises: insufficient_privilege when nobody is signed in.
 */
create or replace function public.my_data_export()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select public.data_export_of(public.require_export_caller());
$$;


/* ---------- 5. The link in the email ---------- */

/**
 * live_ban_with_copy: the live ban a data copy goes with.
 *
 * Input: the account's user ID. Returns: the ban, or null when the switch is off or the account isn't
 * banned any more (a lifted ban: the person signs in and uses Download my data). Internal.
 */
create function public.live_ban_with_copy(target_user_id uuid)
returns public.sanctions
language sql
stable
security definer
set search_path = ''
as $$
  select ban.* from public.active_sanction(target_user_id, 'ban') as ban
  where ban.id is not null and public.is_feature_enabled('banned_account_rights');
$$;

/**
 * child_image_last_news: when the newest thing happened that a check of a child image case must cover.
 *
 * Input: the account's user ID. Returns: the newest decision of its standing cases or the newest
 * evidence row, whichever is later; null without either. Internal.
 */
create function public.child_image_last_news(target_user_id uuid)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(
    (select max(found.decided_at) from public.child_image_cases_of(target_user_id) as found),
    (select max(evidence.created_at) from public.abuse_image_evidence as evidence
     where evidence.user_id = target_user_id));
$$;

/**
 * banned_copy_may_go: whether a link may leave, and whether one that left still opens.
 *
 * A check counts only for the reason it was made for: staff who looked at who is asking have not looked
 * at a case about a child. For such a case the check must also be later than its newest decision or
 * evidence, so a new case closes a link that is already out (Vera, PRIVACY, 23 Dec 2026).
 * Inputs: the account's user ID; what staff checked and when (banned_account_copy_links), or nulls.
 * Returns: true or false. Internal.
 */
create function public.banned_copy_may_go(target_user_id uuid, checked_for text[], checked_at timestamptz)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when 'case_open' = any (needed.checks) then false
    -- Every reason that stands now was checked, and a case about a child after its latest news.
    else needed.checks <@ coalesce(checked_for, '{}')
      and ('child_image' <> all (needed.checks)
           or coalesce(checked_at > public.child_image_last_news(target_user_id), false))
  end
  from (select public.banned_copy_checks(target_user_id) as checks) as needed;
$$;

/**
 * issue_banned_copy_link: makes a new link for a banned person and keeps only its scrambled token.
 *
 * Input: the account's user ID. Returns: {"token", "days", "hours", "left_out"} for the email, or null
 * when no link may leave. An earlier link stops working. Raises: nothing.
 * Internal: email_worker_claim(), which hands the token to our email server and to nobody else.
 */
create function public.issue_banned_copy_link(target_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  ban public.sanctions := public.live_ban_with_copy(target_user_id);
  days integer := public.keep_setting('banned_copy_link_days', 7);
  token text := encode(extensions.gen_random_bytes(32), 'hex');
  link public.banned_account_copy_links;
begin
  -- Step 1: a live ban, and nothing that staff must look at first.
  if ban.id is null then
    return null;
  end if;
  select * into link from public.banned_account_copy_links as links where links.sanction_id = ban.id;
  if not public.banned_copy_may_go(target_user_id, link.checked_for, link.checked_at) then
    return null;
  end if;
  -- Step 2: the new link replaces the earlier one.
  insert into public.banned_account_copy_links as links (user_id, sanction_id, token_hash, sent_at, expires_at)
  values (target_user_id, ban.id, encode(extensions.digest(token, 'sha256'), 'hex'), now(),
          now() + make_interval(days => days))
  on conflict (sanction_id) do update set token_hash = excluded.token_hash, sent_at = excluded.sent_at,
    expires_at = excluded.expires_at, opened_at = null;
  return jsonb_build_object('token', token, 'days', days,
    'hours', public.keep_setting('banned_copy_open_hours', 1),
    'left_out', public.banned_copy_left_out_json(target_user_id));
end;
$$;

/**
 * with_ban_notice: puts the reasons (S1-E13-14) and the link to the data copy into the email about a ban.
 *
 * Inputs: the recipient; the email's notifications (email_worker_items()).
 * Returns: the same list, where the first notification about a ban has the reasons under "ban_reasons"
 *   and, while the switch is on and nothing waits for a check, the link under "account_copy". Unchanged
 *   after the ban ended: then the person signs in and reads the decision there.
 * Internal: email_worker_claim().
 */
create or replace function public.with_ban_notice(target_user_id uuid, items jsonb)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  ban_position integer;
  reasons jsonb;
  account_copy jsonb;
begin
  -- Step 1: the notification about the ban, while that ban stands.
  select (listed.position - 1)::integer into ban_position
  from jsonb_array_elements(items) with ordinality as listed(entry, position)
  where listed.entry ->> 'kind' = 'moderation_decision'
    and (listed.entry ->> 'decision' = 'ban' or listed.entry #>> '{statement,action}' = 'ban')
  order by listed.position limit 1;
  if ban_position is null or (public.active_sanction(target_user_id, 'ban')).id is null then
    return items;
  end if;
  -- Step 2: the reasons always, the link only when it may leave (never while the switch is off).
  reasons := public.ban_reasons_json(items -> ban_position #>> '{statement,reference}');
  if reasons is not null then
    items := jsonb_set(items, array[ban_position::text, 'ban_reasons'], reasons);
  end if;
  account_copy := public.issue_banned_copy_link(target_user_id);
  if account_copy is not null then
    items := jsonb_set(items, array[ban_position::text, 'account_copy'], account_copy);
  end if;
  return items;
end;
$$;

/**
 * unsent_ban_reasons: the reasons for a ban that no email could give, because the address was never
 * confirmed.
 *
 * Input: the account's user ID. Returns: ban_reasons_json() of the newest statement about the ban, or
 * null when the address is confirmed: then the email about the ban gave them. Internal.
 */
create function public.unsent_ban_reasons(target_user_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select public.ban_reasons_json(statements.reference)
  from public.statements_of_reasons as statements
  join auth.users on users.id = statements.user_id
  where statements.user_id = target_user_id and statements.action = 'ban' and users.email_confirmed_at is null
  order by statements.issued_at desc limit 1;
$$;

/**
 * banned_copy_email_items: the letter for a link staff send.
 *
 * Input: the recipient. Returns: one item of kind "account_copy", with the reasons for the ban when no
 * earlier email could give them; or an empty list when no link may leave any more.
 * Internal: email_worker_claim().
 */
create function public.banned_copy_email_items(target_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  account_copy jsonb := public.issue_banned_copy_link(target_user_id);
begin
  if account_copy is null then
    return '[]'::jsonb;
  end if;
  return jsonb_build_array(jsonb_build_object('kind', 'account_copy', 'actors', '[]'::jsonb, 'actor_count', 0,
      'story', null, 'chapter', null, 'comment_excerpt', null, 'account_copy', account_copy)
    || jsonb_strip_nulls(jsonb_build_object('ban_reasons', public.unsent_ban_reasons(target_user_id))));
end;
$$;

alter table public.email_outbox drop constraint email_outbox_delivery_is_known;
alter table public.email_outbox add constraint email_outbox_delivery_is_known
  check (delivery in ('instant', 'daily', 'required', 'message', 'account_copy'));

/**
 * email_worker_claim: hands the due emails to our email server (S1-E7-02, IDEAS-2, INACTIVE-2).
 *
 * New in S1-E13-10: an email about a ban also holds the link to the data copy, and delivery
 * 'account_copy' is the letter with only that link. That letter may go to an address that was never
 * confirmed, because staff checked who is asking before they pressed Send.
 * Inputs: the worker key; how many at most. Returns: the emails as JSON.
 * Raises: insufficient_privilege for a wrong key.
 * Called by: server/notification-emails.ts.
 */
create or replace function public.email_worker_claim(worker_key text, batch_size integer default 50)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  queued public.email_outbox;
  recipient record;
  items jsonb;
  claimed jsonb := '[]'::jsonb;
  saved_claims text := current_setting('request.jwt.claims', true);
  is_always_sent boolean;
begin
  -- Step 1: only our worker may ask.
  if not public.email_worker_key_matches(worker_key) then
    raise exception 'Not allowed.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: the oldest due emails nobody else is sending; a held one waits for its time.
  for queued in
    select * from public.email_outbox
    where email_outbox.sent_at is null and email_outbox.attempts < 5
      and (email_outbox.send_after is null or email_outbox.send_after <= now())
      and (email_outbox.claimed_at is null or email_outbox.claimed_at < now() - interval '15 minutes')
    order by coalesce(email_outbox.send_after, email_outbox.created_at)
    limit least(greatest(coalesce(batch_size, 50), 1), 100)
    for update skip locked
  loop
    -- A live account, or a closed one being told that it closed (INACTIVE-2).
    select users.email, profiles.locale into recipient
    from public.profiles join auth.users on users.id = profiles.id
    where profiles.id = queued.user_id
      and (profiles.deleted_at is null or public.is_account_closed_email(queued))
      and (users.email_confirmed_at is not null or queued.delivery = 'account_copy');
    -- The recipient's own view: blocks, ratings and moderation as on their Notifications page.
    perform public.email_worker_act_as(queued.user_id);
    if queued.delivery = 'message' then
      items := public.message_email_items(queued);
    elsif queued.delivery = 'account_copy' then
      items := public.banned_copy_email_items(queued.user_id);
    else
      items := public.email_worker_items(queued);
    end if;
    -- Step 3: nothing to tell, or nobody to tell it to: close it without sending.
    if recipient.email is null or jsonb_array_length(items) = 0 then
      update public.email_outbox set sent_at = now() where email_outbox.id = queued.id;
      continue;
    end if;
    if queued.delivery = 'required' then
      items := public.with_ban_notice(queued.user_id, items);
    end if;
    update public.email_outbox set claimed_at = now(), attempts = queued.attempts + 1
    where email_outbox.id = queued.id;
    is_always_sent := queued.delivery in ('required', 'account_copy');
    claimed := claimed || jsonb_build_object(
      'outbox_id', queued.id, 'to', recipient.email, 'language', coalesce(recipient.locale, 'ro'),
      'delivery', case when is_always_sent then 'required' else queued.delivery end, 'items', items,
      'unsubscribe_key', case when is_always_sent then null
                              else public.email_worker_unsubscribe_key(queued.user_id) end);
  end loop;
  perform public.email_worker_act_as(null, saved_claims);
  return claimed;
end;
$$;


/**
 * statement_json: one statement of reasons as the app draws it (S1-E10-04, S1-E10-07).
 *
 * New in S1-E13-10: "ban_can_end" is true for a ban while the switch is on. Bans end after some years
 * then (Terms 1.1, section 15), so the words "closed for good" would be wrong (Laura, 23 Dec 2026).
 * Input: the statement. Returns: the JSON. Internal: my_statements(), the staff case page and the email
 * about a ban.
 */
create or replace function public.statement_json(target public.statements_of_reasons)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'reference', target.reference,
    'action', target.action,
    'item_type', target.item_type,
    'item_summary', target.item_summary,
    'facts', target.facts,
    'ground', target.ground,
    'ground_key', target.ground_key,
    'automated_detection', target.automated_detection,
    'automated_decision', target.automated_decision,
    'restriction_ends_at', target.restriction_ends_at,
    'ban_can_end', target.action = 'ban' and public.is_feature_enabled('banned_account_rights'),
    'appeal_until', target.appeal_until,
    'can_challenge', target.appeal_until > now(),
    'can_appeal', target.appeal_until > now()
      and not exists (select 1 from public.appeals where appeals.statement_id = target.id and appeals.status = 'open'),
    'appeal', (select jsonb_build_object('reference', appeals.reference, 'status', appeals.status,
                 'created_at', appeals.created_at, 'decided_at', appeals.decided_at,
                 'message', appeals.message_to_person)
               from public.appeals where appeals.statement_id = target.id
               order by appeals.created_at desc limit 1),
    'issued_at', target.issued_at,
    'case_reference', (select cases.reference from public.cases where cases.id = target.case_id));
$$;


/* ---------- 6. Opening the link, signed out ---------- */

/**
 * banned_copy_link_by_token: the link a token belongs to, while its ban stands and nothing stops it.
 *
 * Input: the token from the email. Returns: the row, or null. Internal.
 */
create function public.banned_copy_link_by_token(token text)
returns public.banned_account_copy_links
language sql
stable
security definer
set search_path = ''
as $$
  select links.* from public.banned_account_copy_links as links
  where links.token_hash = encode(extensions.digest(coalesce(token, ''), 'sha256'), 'hex')
    and (public.live_ban_with_copy(links.user_id)).id = links.sanction_id
    and public.banned_copy_may_go(links.user_id, links.checked_for, links.checked_at);
$$;

/**
 * banned_copy_link_state: where a link stands.
 *
 * Returns: 'ready' (not opened), 'open' (in the hour after the first opening), 'used' (the hour is
 * over) or 'expired' (never opened in its days). Internal.
 */
create function public.banned_copy_link_state(link public.banned_account_copy_links)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when link.opened_at > now() - make_interval(hours => public.keep_setting('banned_copy_open_hours', 1)) then 'open'
    when link.opened_at is not null then 'used'
    when link.expires_at <= now() then 'expired'
    else 'ready'
  end;
$$;

/**
 * banned_copy_link: what the page behind the link shows before the button is pressed.
 *
 * Input: the token. Returns: {"outcome": "gone"}, or {"outcome": "ok", "state", "language",
 * "expires_at", "hours", "left_out"}. The left-out list is empty once the link is used or expired, because
 * the page doesn't show it then. Opening the page changes nothing, because mail scanners open links
 * by themselves. Works signed out: the token is the key. Raises: nothing.
 * Called by: src/features/account-copy/api/accountCopy.ts.
 */
create function public.banned_copy_link(token text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  link public.banned_account_copy_links := public.banned_copy_link_by_token(token);
  state text;
begin
  if link.id is null then
    return jsonb_build_object('outcome', 'gone');
  end if;
  state := public.banned_copy_link_state(link);
  return jsonb_build_object('outcome', 'ok', 'state', state,
    'language', (select public.written_language_for(profiles.locale) from public.profiles
                 where profiles.id = link.user_id),
    'expires_at', link.expires_at,
    'hours', public.keep_setting('banned_copy_open_hours', 1),
    'left_out', case when state in ('ready', 'open') then public.banned_copy_left_out_json(link.user_id)
                     else '[]'::jsonb end);
end;
$$;

/**
 * open_banned_copy: the data file, after the person pressed the button.
 *
 * The first press starts the hour; until it ends the button works again, for example after a lost
 * connection. The browser then builds the ZIP that Download my data builds (ADR 0012).
 * Input: the token. Returns: {"outcome": "ok", "open_until", "document"}, or {"outcome"} 'gone', 'used'
 * or 'expired'. Works signed out: the token is the key. Raises: nothing.
 * Called by: src/features/account-copy/api/accountCopy.ts.
 */
create function public.open_banned_copy(token text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  link public.banned_account_copy_links := public.banned_copy_link_by_token(token);
  link_state text;
  opened timestamptz;
begin
  -- Step 1: a link that still opens.
  if link.id is null then
    return jsonb_build_object('outcome', 'gone');
  end if;
  link_state := public.banned_copy_link_state(link);
  if link_state in ('used', 'expired') then
    return jsonb_build_object('outcome', link_state);
  end if;
  -- Step 2: the first press starts the hour.
  opened := coalesce(link.opened_at, now());
  update public.banned_account_copy_links set opened_at = opened where banned_account_copy_links.id = link.id;
  -- Step 3: the data file without the items that are illegal to share.
  return jsonb_build_object('outcome', 'ok',
    'open_until', opened + make_interval(hours => public.keep_setting('banned_copy_open_hours', 1)),
    'document', public.export_without_left_out(public.data_export_of(link.user_id), link.user_id));
end;
$$;

/**
 * banned_copy_picture_allowed: whether the link in a request's header opens one chapter picture.
 *
 * Input: the file's path in chapter-images. Returns: true for the person's own picture in the hour after
 * the button was pressed, unless it is left out of the copy.
 * Called by: the storage policy below. server/account-copy-picture.ts sends the header.
 */
create function public.banned_copy_picture_allowed(object_name text)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  token text := nullif(current_setting('request.headers', true), '')::jsonb ->> 'x-account-copy-token';
  link public.banned_account_copy_links;
  ids record;
begin
  if token is null then
    return false;
  end if;
  link := public.banned_copy_link_by_token(token);
  if link.id is null or public.banned_copy_link_state(link) <> 'open' then
    return false;
  end if;
  select * into ids from public.banned_copy_left_out_ids(link.user_id);
  return exists (
    select 1 from public.picture_checks
    where picture_checks.bucket = 'chapter-images' and picture_checks.path = object_name
      and picture_checks.user_id = link.user_id and picture_checks.deleted_at is null
      and not picture_checks.id = any (ids.item_ids)
      and not coalesce(picture_checks.story_id = any (ids.story_ids), false)
      and not coalesce(picture_checks.chapter_id = any (ids.chapter_ids), false));
end;
$$;

/*
 * chapter_images_select_account_copy: a banned person, signed out, reads their own chapter pictures one
 * file at a time while their link is open, for the Word and PDF files of the copy. Nobody else: without
 * the link's token in the header the function answers false.
 */
create policy chapter_images_select_account_copy
  on storage.objects for select to anon
  using (bucket_id = 'chapter-images'
         and (select public.storage_reads_one_file())
         and public.banned_copy_picture_allowed(name));


/* ---------- 7. Staff ---------- */

/**
 * may_send_banned_copy: whether the caller may send a banned person their link.
 *
 * Staff who may act on sanctions, and support staff who may act on data requests, because people ask for
 * a new link by email. Internal.
 */
create function public.may_send_banned_copy()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.staff_may('user_sanctions', 'act') or public.staff_may('data_requests', 'act');
$$;

/**
 * admin_banned_copy: where a banned person's data copy stands, for the account page.
 *
 * Input: the account's user ID. Returns: null while the switch is off or without a live ban, otherwise
 * {"checks", "may_send", "is_queued", "sent_at", "expires_at", "opened_at", "left_out"}. "checks" lists
 * every reason why the link can't leave by itself; for staff without the safeguarding permission both
 * reasons about a child read 'safeguarding' and the left-out list is null.
 * Raises: insufficient_privilege for anyone else.
 * Called by: src/features/account-copy/api/staffAccountCopy.ts.
 */
create function public.admin_banned_copy(target_user_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  ban public.sanctions;
  link public.banned_account_copy_links;
  checks text[];
  is_about_a_child boolean;
  sees_children boolean := public.staff_may('safeguarding', 'act');
begin
  if not (public.may_send_banned_copy() or public.staff_may('user_sanctions', 'view')) then
    raise exception 'Only moderation and support staff can see this.' using errcode = 'insufficient_privilege';
  end if;
  ban := public.live_ban_with_copy(target_user_id);
  if ban.id is null then
    return null;
  end if;
  select * into link from public.banned_account_copy_links as links where links.sanction_id = ban.id;
  checks := public.banned_copy_checks(target_user_id);
  is_about_a_child := checks && array['case_open', 'child_image'];
  return jsonb_build_object(
    'checks', case when is_about_a_child and not sees_children
      then to_jsonb(array_replace(array_replace(checks, 'case_open', 'safeguarding'), 'child_image', 'safeguarding'))
      else to_jsonb(checks) end,
    'may_send', public.may_send_banned_copy() and 'case_open' <> all (checks)
                and (sees_children or not is_about_a_child),
    'is_queued', exists (select 1 from public.email_outbox
                         where email_outbox.user_id = target_user_id and email_outbox.delivery = 'account_copy'
                           and email_outbox.sent_at is null and email_outbox.attempts < 5),
    'sent_at', link.sent_at, 'expires_at', link.expires_at, 'opened_at', link.opened_at,
    'left_out', case when is_about_a_child and not sees_children then null
                     else public.banned_copy_left_out_json(target_user_id) end);
end;
$$;

/**
 * admin_send_banned_copy: sends a banned person a new link, after a check where one is needed.
 *
 * Inputs: the account's user ID; what staff checked, for the staff log.
 * Returns: nothing. The letter leaves with the next emails, within five minutes.
 * Raises: insufficient_privilege for a role that may not send it (hint safeguarding when the check needs
 *   that permission); check_violation without a note, without a live ban or with the switch off (hint
 *   not_banned), and while a case about a sexual image of a child is open (hint case_open).
 * Called by: src/features/account-copy/api/staffAccountCopy.ts.
 */
create function public.admin_send_banned_copy(target_user_id uuid, note_text text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  ban public.sanctions;
  checks text[];
begin
  -- Step 1: who may send it, and with a note.
  if not public.may_send_banned_copy() then
    raise exception 'Only moderation and support staff can send the link.' using errcode = 'insufficient_privilege';
  end if;
  if btrim(coalesce(note_text, '')) = '' then
    raise exception 'Write what you checked.' using errcode = 'check_violation', hint = 'note';
  end if;
  ban := public.live_ban_with_copy(target_user_id);
  if ban.id is null then
    raise exception 'This account has no live ban.' using errcode = 'check_violation', hint = 'not_banned';
  end if;
  -- Step 2: a case about a child decides first; then only safeguarding staff send the link. The case
  -- comes after the permission, so nobody else learns that there is one.
  checks := public.banned_copy_checks(target_user_id);
  if checks && array['case_open', 'child_image'] and not public.staff_may('safeguarding', 'act') then
    raise exception 'Safeguarding staff check this copy first.'
      using errcode = 'insufficient_privilege', hint = 'safeguarding';
  end if;
  if 'case_open' = any (checks) then
    raise exception 'Decide the case first, and let its notice leave.'
      using errcode = 'check_violation', hint = 'case_open';
  end if;
  -- Step 3: what was checked, or nothing when nothing needed it, then the letter. One waiting letter is
  -- enough; one that failed five times is over, so staff can try again.
  if cardinality(checks) = 0 then
    checks := null;
  end if;
  insert into public.banned_account_copy_links as links (user_id, sanction_id, checked_for, checked_at, checked_by_user_id)
  values (target_user_id, ban.id, checks, case when checks is not null then now() end,
          case when checks is not null then (select auth.uid()) end)
  on conflict (sanction_id) do update set checked_for = excluded.checked_for,
    checked_at = excluded.checked_at, checked_by_user_id = excluded.checked_by_user_id;
  insert into public.email_outbox (user_id, delivery, notification_ids)
  select target_user_id, 'account_copy', '{}'
  where not exists (select 1 from public.email_outbox
                    where email_outbox.user_id = target_user_id and email_outbox.delivery = 'account_copy'
                      and email_outbox.sent_at is null and email_outbox.attempts < 5);
  perform public.log_staff_action('banned_copy.link_sent', 'sanctions', ban.id::text, target_user_id,
    btrim(note_text), null, jsonb_build_object('checks', checks));
end;
$$;


/* ---------- 8. Who may call what ---------- */

comment on function public.child_image_cases_of(uuid) is 'Internal: standing cases about a sexual image of a child on one account (S1-E13-10).';
comment on function public.case_was_overturned(uuid) is 'Internal: whether an appeal against a case''s decision was won (S1-E13-10).';
comment on function public.banned_copy_checks(uuid) is 'Internal: every reason why a banned person''s copy link can''t leave by itself (S1-E13-10).';
comment on function public.banned_copy_left_out(uuid) is 'Internal: the items that are illegal to share, left out of the copy (S1-E13-10).';
comment on function public.banned_copy_left_out_json(uuid) is 'Internal: the left-out items for the email and the page, without IDs (S1-E13-10).';
comment on function public.banned_copy_left_out_ids(uuid) is 'Internal: the IDs the copy may not name (S1-E13-10).';
comment on function public.export_rows_without(text, jsonb, uuid[], uuid[], uuid[]) is 'Internal: one table of the copy without the left-out rows (S1-E13-10).';
comment on function public.export_without_left_out(jsonb, uuid) is 'Internal: the data file without the items that are illegal to share (S1-E13-10).';
comment on function public.data_export_of(uuid) is 'Internal: the data file about one account (S1-E13-02, S1-E13-10).';
comment on function public.live_ban_with_copy(uuid) is 'Internal: the live ban a data copy goes with, while the switch is on (S1-E13-10).';
comment on function public.child_image_last_news(uuid) is 'Internal: the newest decision or evidence a check of a child image case must cover (S1-E13-10).';
comment on function public.banned_copy_may_go(uuid, text[], timestamptz) is 'Internal: whether a copy link may leave and still opens (S1-E13-10).';
comment on function public.issue_banned_copy_link(uuid) is 'Internal: makes a new copy link and keeps only its scrambled token (S1-E13-10).';
comment on function public.with_ban_notice(uuid, jsonb) is 'Internal: puts the reasons and the copy link into the email about a ban (S1-E13-10).';
comment on function public.unsent_ban_reasons(uuid) is 'Internal: the reasons for a ban that no email could give yet (S1-E13-10).';
comment on function public.banned_copy_email_items(uuid) is 'Internal: the letter with only the copy link (S1-E13-10).';
comment on function public.banned_copy_link_by_token(text) is 'Internal: the copy link a token belongs to (S1-E13-10).';
comment on function public.banned_copy_link_state(public.banned_account_copy_links) is 'Internal: ready, open, used or expired (S1-E13-10).';
comment on function public.banned_copy_link(text) is 'What the page behind a banned person''s copy link shows, signed out (S1-E13-10).';
comment on function public.open_banned_copy(text) is 'A banned person''s data file, after the button press, signed out (S1-E13-10).';
comment on function public.banned_copy_picture_allowed(text) is 'Storage policy helper: a chapter picture for an open copy link (S1-E13-10).';
comment on function public.may_send_banned_copy() is 'Internal: whether the caller may send a banned person their copy link (S1-E13-10).';
comment on function public.admin_banned_copy(uuid) is 'Staff: where a banned person''s data copy stands (S1-E13-10).';
comment on function public.admin_send_banned_copy(uuid, text) is 'Staff: sends a banned person a new copy link, with a note (S1-E13-10).';

revoke execute on function public.child_image_cases_of(uuid) from public, anon, authenticated;
revoke execute on function public.case_was_overturned(uuid) from public, anon, authenticated;
revoke execute on function public.banned_copy_checks(uuid) from public, anon, authenticated;
revoke execute on function public.banned_copy_left_out(uuid) from public, anon, authenticated;
revoke execute on function public.banned_copy_left_out_json(uuid) from public, anon, authenticated;
revoke execute on function public.banned_copy_left_out_ids(uuid) from public, anon, authenticated;
revoke execute on function public.export_rows_without(text, jsonb, uuid[], uuid[], uuid[]) from public, anon, authenticated;
revoke execute on function public.export_without_left_out(jsonb, uuid) from public, anon, authenticated;
revoke execute on function public.data_export_of(uuid) from public, anon, authenticated;
revoke execute on function public.live_ban_with_copy(uuid) from public, anon, authenticated;
revoke execute on function public.banned_copy_may_go(uuid, text[], timestamptz) from public, anon, authenticated;
revoke execute on function public.issue_banned_copy_link(uuid) from public, anon, authenticated;
revoke execute on function public.child_image_last_news(uuid) from public, anon, authenticated;
revoke execute on function public.unsent_ban_reasons(uuid) from public, anon, authenticated;
revoke execute on function public.banned_copy_email_items(uuid) from public, anon, authenticated;
revoke execute on function public.banned_copy_link_by_token(text) from public, anon, authenticated;
revoke execute on function public.banned_copy_link_state(public.banned_account_copy_links) from public, anon, authenticated;
revoke execute on function public.may_send_banned_copy() from public, anon, authenticated;
revoke execute on function public.banned_copy_link(text) from public;
grant execute on function public.banned_copy_link(text) to anon, authenticated;
revoke execute on function public.open_banned_copy(text) from public;
grant execute on function public.open_banned_copy(text) to anon, authenticated;
revoke execute on function public.banned_copy_picture_allowed(text) from public, authenticated;
grant execute on function public.banned_copy_picture_allowed(text) to anon;
revoke execute on function public.admin_banned_copy(uuid) from public, anon;
grant execute on function public.admin_banned_copy(uuid) to authenticated;
revoke execute on function public.admin_send_banned_copy(uuid, text) from public, anon;
grant execute on function public.admin_send_banned_copy(uuid, text) to authenticated;
