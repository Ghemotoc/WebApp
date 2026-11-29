/*
 * Migration: staff edit a member's account details (bundle ADMIN-EDIT; Robert, 28 Nov 2026: "Yes,
 * admins can edit member details": username, pen name, bio, avatar, country and language, each
 * with a reason, a staff log entry and a notice to the member; the year of birth changes only
 * through the age check, with proof).
 *
 * What it adds:
 *   profile_staff_changes        one row per detail staff changed: which, why, by whom, before and
 *                                after (kind: staff, like story_revisions, S1-E11-08)
 *   notifications.profile_change_id  the change a profile_changed_by_staff notice is about
 *   admin_member_details()       the details the account page's "Member details" panel shows
 *   admin_set_member_detail()    changes one detail with a reason, logs it and tells the member
 *   notification_json()          as before, plus 'profile_change' (which detail, and why)
 *   notification_category()      as before, plus profile_changed_by_staff under Staff
 * The year of birth is not here: profiles_birth_year_never_changes refuses any change, and the
 * age check (S1-E2-08, with its manual check) is the only way to correct an age.
 * Who may: owner, admin and moderator in a staff session, never on their own account, the same as
 * "Reset pen name" (require_account_action_allowed(), S1-E11-02; architecture 1.8.3). Support may
 * read the details, not change them.
 * Called by: src/features/staff/api/memberDetails.ts.
 */

/* ---------- 1. The record of each change ---------- */

create table public.profile_staff_changes (
  id uuid primary key default gen_random_uuid(),
  -- The member whose detail changed (the owner column, CLAUDE.md conventions).
  user_id uuid not null references public.profiles (id),
  -- The staff member who changed it.
  changed_by_user_id uuid not null references public.profiles (id),
  detail text not null,
  reason_text text not null,
  before_value text,
  after_value text,
  created_at timestamptz not null default clock_timestamp(),
  updated_at timestamptz not null default now(),
  constraint profile_staff_changes_detail_is_known
    check (detail in ('handle', 'pen_name', 'bio', 'avatar', 'country', 'locale')),
  constraint profile_staff_changes_reason_is_written
    check (btrim(reason_text) <> '' and char_length(reason_text) <= 1000)
);

comment on table public.profile_staff_changes is 'kind: staff
Every staff change to a member''s account details: which detail, who, when, the reason and the before and after (ADMIN-EDIT, Robert 28 Nov 2026). Written only by admin_set_member_detail().';

create index profile_staff_changes_user_id_idx on public.profile_staff_changes (user_id, created_at desc);
create index profile_staff_changes_changed_by_idx on public.profile_staff_changes (changed_by_user_id);

create trigger profile_staff_changes_set_updated_at before update on public.profile_staff_changes
  for each row execute function public.set_updated_at();

alter table public.profile_staff_changes enable row level security;

-- Staff with the Users area read the history; members read their own change only through their
-- notice (notification_json()), which never names the staff member.
create policy profile_staff_changes_select_staff on public.profile_staff_changes
  for select to authenticated
  using ((select public.staff_may('users', 'view')));
comment on policy profile_staff_changes_select_staff on public.profile_staff_changes is
  'Allows owner, admin, moderator and support, in a staff session, to read staff changes to account details; nobody else (ADMIN-EDIT).';

-- Reads only: rows are written by admin_set_member_detail(), a security definer function.
grant select on public.profile_staff_changes to authenticated;

alter table public.notifications
  add column profile_change_id uuid references public.profile_staff_changes (id) on delete set null;
comment on column public.notifications.profile_change_id is
  'The staff change to account details a profile_changed_by_staff notice is about (ADMIN-EDIT).';
create index notifications_profile_change_id_fk_idx on public.notifications (profile_change_id);

/* ---------- 2. Reading the details ---------- */

/**
 * admin_member_details: the details the account page's "Member details" panel shows.
 * Input: target_user_id.
 * Returns: one row with the username, pen name, bio, country code, interface language and whether
 *   the account has an avatar of its own (an uploaded picture or a drawn one). Never the year of
 *   birth (architecture 1.8.3: staff see the age group only).
 * Errors: insufficient_privilege (hint not_allowed) unless the caller may view Users in a staff
 *   session; check_violation (hint no_such_account) for a deleted or unknown account.
 * Where it fits: AccountPage → useMemberDetails → api/memberDetails.ts → here.
 */
create or replace function public.admin_member_details(target_user_id uuid)
returns table (
  handle text,
  pen_name text,
  bio text,
  country_code text,
  locale text,
  has_own_avatar boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Step 1: owner, admin, moderator and support, in a staff session.
  if not public.staff_may('users', 'view') then
    raise exception 'Only staff with the Users area can read account details.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  -- Step 2: the live account's details.
  return query
    select profiles.handle, profiles.pen_name, profiles.bio, profiles.country_code, profiles.locale,
           (profiles.avatar_picture_id is not null or profiles.avatar_recipe is not null)
    from public.profiles
    where profiles.id = target_user_id and profiles.deleted_at is null;
  if not found then
    raise exception 'There is no such account.' using errcode = 'check_violation', hint = 'no_such_account';
  end if;
end;
$$;

comment on function public.admin_member_details(uuid) is
  'The account details staff may see and change, never the year of birth (ADMIN-EDIT).';
revoke execute on function public.admin_member_details(uuid) from public, anon;
grant execute on function public.admin_member_details(uuid) to authenticated;

/* ---------- 3. Checking a new value ---------- */

/**
 * member_handle_problem: why a username staff typed can't be saved, or null when it can.
 * Inputs: target_user_id (the member), candidate.
 * Returns: the same words check_handle() uses (too_short, too_long, spaces, invisible_characters,
 *   a word rule, taken), except that the member's own current name never counts as taken, so a
 *   change of capitals goes through. The waiting time between changes doesn't apply to staff.
 * Internal: admin_set_member_detail().
 */
create or replace function public.member_handle_problem(target_user_id uuid, candidate text)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  outcome text := public.check_handle(candidate);
begin
  -- check_handle() compares against everyone but the caller (here the staff member), so a
  -- "taken" answer is read again against everyone but the member.
  if outcome = 'taken' and not exists (
      select 1 from public.profiles
      where profiles.handle_skeleton = public.username_skeleton(candidate)
        and profiles.id <> target_user_id) then
    return null;
  end if;
  return nullif(outcome, 'ok');
end;
$$;

comment on function public.member_handle_problem(uuid, text) is
  'Internal: check_handle() for a username staff type for a member, the member''s own name not counted as taken (ADMIN-EDIT).';
revoke execute on function public.member_handle_problem(uuid, text) from public, anon, authenticated;

/**
 * member_country_problem: why a country staff picked can't be saved, or null when it can.
 * Inputs: target_user_id, candidate (an ISO 3166-1 alpha-2 code).
 * Returns: unknown_country for a code sign-up doesn't know, under_country_age when the member's
 *   age is below that country's rule (the same check as set_my_country()), else null.
 * Internal: admin_set_member_detail().
 */
create or replace function public.member_country_problem(target_user_id uuid, candidate text)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  place jsonb := public.sign_up_country(jsonb_build_object('country', candidate, 'legal_region', ''));
  profile_row public.profiles;
begin
  -- Step 1: a real code.
  if place ->> 'country' is null then
    return 'unknown_country';
  end if;
  -- Step 2: the country's age rule for this member (S1-E2-10).
  select * into profile_row from public.profiles where profiles.id = target_user_id;
  if public.age_rule_outcome(profile_row.birth_year, profile_row.birth_month,
       place ->> 'country', place ->> 'region') in ('blocked', 'under_minimum') then
    return 'under_country_age';
  end if;
  return null;
end;
$$;

comment on function public.member_country_problem(uuid, text) is
  'Internal: the country checks set_my_country() makes, for a country staff pick for a member (ADMIN-EDIT).';
revoke execute on function public.member_country_problem(uuid, text) from public, anon, authenticated;

/**
 * member_detail_problem: why a new value for one detail can't be saved, or null when it can.
 * Inputs: target_user_id, detail_name, new_value (already cleaned).
 * Returns: a word the staff screen explains (too_long, a username or pen name rule, unknown_country,
 *   under_country_age, unknown_language), or null.
 * Internal: admin_set_member_detail().
 */
create or replace function public.member_detail_problem(target_user_id uuid, detail_name text, new_value text)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if detail_name = 'handle' then
    return public.member_handle_problem(target_user_id, new_value);
  elsif detail_name = 'pen_name' then
    return nullif(public.check_pen_name(new_value), 'ok');
  elsif detail_name = 'bio' then
    -- The table's rule (profiles_bio_length), said plainly.
    return case when char_length(new_value) > 300 then 'too_long' end;
  elsif detail_name = 'country' then
    return public.member_country_problem(target_user_id, new_value);
  elsif detail_name = 'locale' then
    return case when not public.is_open_interface_language(new_value) then 'unknown_language' end;
  end if;
  -- The avatar takes no value: it goes back to the initials.
  return null;
end;
$$;

comment on function public.member_detail_problem(uuid, text, text) is
  'Internal: the checks a new account detail must pass before staff save it (ADMIN-EDIT).';
revoke execute on function public.member_detail_problem(uuid, text, text) from public, anon, authenticated;

/* ---------- 4. Saving a change ---------- */

/**
 * clean_member_detail: a value as staff typed it, cleaned the way the member's own forms clean it.
 * Inputs: detail_name, typed_value.
 * Returns: the pen name normalised (normalise_pen_name(), null when empty), the bio trimmed with
 *   Romanian letters fixed, the country in capitals, the username and language trimmed; null for
 *   the avatar.
 * Internal: admin_set_member_detail().
 */
create or replace function public.clean_member_detail(detail_name text, typed_value text)
returns text
language sql
stable
set search_path = ''
as $$
  select case detail_name
    when 'pen_name' then public.normalise_pen_name(typed_value)
    when 'bio' then btrim(public.normalise_romanian_letters(coalesce(typed_value, '')))
    when 'country' then upper(btrim(coalesce(typed_value, '')))
    when 'avatar' then null
    else btrim(coalesce(typed_value, ''))
  end;
$$;

comment on function public.clean_member_detail(text, text) is
  'Internal: cleans a detail staff typed the way the member''s own forms do (ADMIN-EDIT).';
revoke execute on function public.clean_member_detail(text, text) from public, anon, authenticated;

/**
 * current_member_detail: one detail's value today, as the change record keeps it.
 * Inputs: profile_row, detail_name. Returns: the text value; for the avatar, 'picture', 'drawn'
 *   or null.
 * Internal: admin_set_member_detail().
 */
create or replace function public.current_member_detail(profile_row public.profiles, detail_name text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case detail_name
    when 'handle' then profile_row.handle
    when 'pen_name' then profile_row.pen_name
    when 'bio' then profile_row.bio
    when 'country' then profile_row.country_code
    when 'locale' then profile_row.locale
    when 'avatar' then case when profile_row.avatar_picture_id is not null then 'picture'
                            when profile_row.avatar_recipe is not null then 'drawn' end
  end;
$$;

comment on function public.current_member_detail(public.profiles, text) is
  'Internal: one account detail''s value as a staff change record keeps it (ADMIN-EDIT).';
revoke execute on function public.current_member_detail(public.profiles, text) from public, anon, authenticated;

/**
 * write_member_detail: puts one new value on the profile.
 * Inputs: target_user_id, detail_name, new_value (checked and cleaned).
 * Returns: nothing. A username or pen name set by staff clears the member's waiting time, so they
 *   may choose again at once (as admin_reset_pen_name()); the avatar goes back to the initials.
 *   A country change keeps the consent grace rule of set_my_country().
 * Internal: admin_set_member_detail().
 */
create or replace function public.write_member_detail(target_user_id uuid, detail_name text, new_value text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  needed_before boolean;
begin
  if detail_name = 'handle' then
    update public.profiles set handle = new_value, handle_changed_at = null where profiles.id = target_user_id;
  elsif detail_name = 'pen_name' then
    update public.profiles set pen_name = new_value, pen_name_changed_at = null where profiles.id = target_user_id;
  elsif detail_name = 'bio' then
    update public.profiles set bio = new_value where profiles.id = target_user_id;
  elsif detail_name = 'locale' then
    update public.profiles set locale = new_value where profiles.id = target_user_id;
  elsif detail_name = 'avatar' then
    update public.profiles set avatar_picture_id = null, avatar_recipe = null where profiles.id = target_user_id;
  elsif detail_name = 'country' then
    -- A consent the old country didn't ask for starts the 14 days' grace (S1-E2-10, as set_my_country()).
    needed_before := coalesce(public.needs_country_consent(target_user_id), false);
    update public.profiles set country_code = new_value, legal_region_code = '', country_chosen_at = now()
      where profiles.id = target_user_id;
    if public.needs_country_consent(target_user_id) and not needed_before then
      update public.profiles set consent_grace_until = now() + interval '14 days' where profiles.id = target_user_id;
    end if;
  end if;
end;
$$;

comment on function public.write_member_detail(uuid, text, text) is
  'Internal: saves one checked account detail on a member''s profile (ADMIN-EDIT).';
revoke execute on function public.write_member_detail(uuid, text, text) from public, anon, authenticated;

/**
 * admin_set_member_detail: staff change one of a member's account details.
 * Inputs: target_user_id; detail_name: handle, pen_name, bio, avatar (back to the initials; the
 *   value is ignored), country (ISO code) or locale (an open interface language); new_value;
 *   reason_given (required, goes to the audit log and the member's notice).
 * Returns: the saved value (null for the avatar and an emptied pen name).
 * Errors: as require_account_action_allowed() (not_allowed, own_account, reason_missing,
 *   no_such_account); invalid_parameter_value (hint unknown_detail) for any other detail, the year
 *   of birth included; check_violation with the problem as hint (see member_detail_problem());
 *   check_violation (hint unchanged) when the value is the same as today; unique_violation turns
 *   into hint taken when two saves race for one username.
 * Logging: account.detail_changed_by_staff with the before and after, in the same transaction;
 *   one profile_staff_changes row; one notice to the member that can't be switched off and never
 *   names the staff member (architecture 1.8.5's rule for stories, applied to accounts).
 * Where it fits: AccountPage → MemberDetails → useMemberDetails → api/memberDetails.ts → here.
 */
create or replace function public.admin_set_member_detail(
  target_user_id uuid, detail_name text, new_value text, reason_given text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  cleaned text := public.clean_member_detail(detail_name, new_value);
  profile_row public.profiles;
  old_value text;
  problem text;
  change_id uuid;
begin
  -- Step 1: the shared checks (role, own account, reason, live account), then a known detail.
  perform public.require_account_action_allowed(target_user_id, reason_given);
  if detail_name is null or detail_name not in ('handle', 'pen_name', 'bio', 'avatar', 'country', 'locale') then
    raise exception 'Staff can change the username, pen name, bio, avatar, country and language only.'
      using errcode = 'invalid_parameter_value', hint = 'unknown_detail';
  end if;
  -- Step 2: the value must pass the member's own rules and be a real change.
  select * into profile_row from public.profiles where profiles.id = target_user_id for update;
  old_value := public.current_member_detail(profile_row, detail_name);
  if old_value is not distinct from cleaned then
    raise exception 'That is already the account''s value.' using errcode = 'check_violation', hint = 'unchanged';
  end if;
  problem := public.member_detail_problem(target_user_id, detail_name, cleaned);
  if problem is not null then
    raise exception 'That value can''t be saved: %.', problem using errcode = 'check_violation', hint = problem;
  end if;
  -- Step 3: save it.
  perform public.write_member_detail(target_user_id, detail_name, cleaned);
  -- Step 4: the record, the audit row and the notice, in the same transaction.
  insert into public.profile_staff_changes (user_id, changed_by_user_id, detail, reason_text, before_value, after_value)
  values (target_user_id, (select auth.uid()), detail_name, btrim(reason_given), old_value, cleaned)
  returning id into change_id;
  perform public.log_staff_action(
    'account.detail_changed_by_staff', 'profiles', target_user_id::text, target_user_id, btrim(reason_given),
    jsonb_build_object(detail_name, old_value), jsonb_build_object(detail_name, cleaned));
  insert into public.notifications (user_id, kind, profile_change_id, is_required)
  values (target_user_id, 'profile_changed_by_staff', change_id, true);
  return cleaned;
exception
  -- Two saves of look-alike usernames at once: the unique index lets one through.
  when unique_violation then
    raise exception 'That username is taken.' using errcode = 'check_violation', hint = 'taken';
end;
$$;

comment on function public.admin_set_member_detail(uuid, text, text, text) is
  'Staff change one account detail with a reason: logged, recorded and the member told (ADMIN-EDIT).';
revoke execute on function public.admin_set_member_detail(uuid, text, text, text) from public, anon;
grant execute on function public.admin_set_member_detail(uuid, text, text, text) to authenticated;

/* ---------- 5. The member's notice ---------- */

/**
 * notification_profile_change_json: what staff changed on the member's account, and why.
 * Input: change_id. Returns: {detail, reason, value} (value is the new value, null for the avatar
 *   and an emptied pen name), or null. Never the staff member.
 * Internal: notification_json().
 */
create or replace function public.notification_profile_change_json(change_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('detail', changes.detail, 'reason', changes.reason_text, 'value', changes.after_value)
  from public.profile_staff_changes as changes
  where changes.id = change_id;
$$;

comment on function public.notification_profile_change_json(uuid) is
  'Internal: the detail staff changed and why, for the member''s notice (ADMIN-EDIT).';
revoke execute on function public.notification_profile_change_json(uuid) from public, anon, authenticated;

/**
 * notification_json: as in IDEAS-3a, plus 'profile_change' for a profile_changed_by_staff notice
 * (notification_profile_change_json()). Inputs, return and callers are unchanged.
 */
CREATE OR REPLACE FUNCTION public.notification_json(target public.notifications)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select jsonb_build_object(
    'id', target.id,
    'kind', target.kind,
    'category', public.notification_category(target.kind),
    'actors', coalesce((
      select jsonb_agg(jsonb_build_object('handle', profiles.handle,
          'display_name', public.display_name(profiles.handle, profiles.pen_name)) order by actor.position)
      from (select listed.id, listed.position
            from unnest(target.actor_user_ids) with ordinality as listed(id, position)
            where not public.is_blocked_with(listed.id)
            order by listed.position limit 2) as actor
      join public.profiles on profiles.id = actor.id), '[]'::jsonb),
    'actor_count', target.actor_count - (select count(*)::integer from unnest(target.actor_user_ids) as listed(id)
      where public.is_blocked_with(listed.id)),
    -- ADMIN-2b3: the title as the recipient may see it (S1-E11-08).
    'story', (select jsonb_build_object('slug', stories.slug, 'title', (public.story_as_shown(stories)).title)
              from public.stories where stories.id = target.story_id),
    'chapter', (select jsonb_build_object('code', chapters.code, 'title', chapters.published_title,
                  'position', chapters.position)
                from public.chapters where chapters.id = target.chapter_id),
    'comment_excerpt', (select left(comments.body, 140) from public.comments
                        where comments.id = target.comment_id and target.kind <> 'comment_reactions'
                          and comments.deleted_at is null
                          and not public.is_moderated_away('comment', comments.id)),
    -- IDEAS-1e: the paragraph a comment is on today (a number), "earlier" when the writer has
    -- since changed it, or null for a comment on the whole chapter; the link opens its thread.
    'comment_place', (select public.comment_paragraph_json(comments, chapters.published_body)
                      from public.comments join public.chapters on chapters.id = comments.chapter_id
                      where comments.id = target.comment_id
                        and target.kind in ('comment_on_chapter', 'comment_reply', 'comment_reactions')
                        and comments.deleted_at is null
                        and not public.is_moderated_away('comment', comments.id)),
    'decision', case when target.kind = 'moderation_decision' then target.decision end,
    'outcome', case when target.kind = 'report_outcome' then public.report_outcome_of(target.decision) end,
    'statement', (select jsonb_build_object('reference', statements_of_reasons.reference,
                    'action', statements_of_reasons.action)
                  from public.statements_of_reasons where statements_of_reasons.id = target.statement_id),
    'item', case when target.case_id is not null and target.kind = 'moderation_decision'
                 then public.notification_item_json(target.case_id) end,
    'report_reference', case when target.kind = 'report_outcome'
                 then (select reports.reference from public.reports
                       where reports.case_id = target.case_id and reports.user_id = target.user_id
                       order by reports.created_at limit 1) end,
    'appeal', (select jsonb_build_object('reference', appeals.reference, 'outcome', appeals.status,
                 'statement_reference', statements_of_reasons.reference)
               from public.appeals join public.statements_of_reasons on statements_of_reasons.id = appeals.statement_id
               where appeals.id = target.appeal_id),
    'mail', (select jsonb_build_object('reference', moderator_mail_threads.reference,
               'subject', moderator_mail_threads.subject)
             from public.moderator_mail_threads where moderator_mail_threads.id = target.mail_thread_id),
    -- FORUMS-2c: the space a join request or approval is about, while the reader may see it.
    'space', (select jsonb_build_object('slug', spaces.slug, 'name', spaces.name)
              from public.spaces where spaces.id = target.space_id and spaces.deleted_at is null
                and public.space_card_visible(spaces)),
    -- FORUMS-2d: what a moderator asked the person to change, why, and by when.
    'change_request', (select jsonb_build_object('item', requests.item, 'reason', requests.reason,
                         'due_at', requests.due_at, 'is_open', requests.resolved_at is null,
                         'space', (select jsonb_build_object('slug', spaces.slug, 'name', spaces.name)
                                   from public.spaces where spaces.id = requests.space_id))
                       from public.customisation_change_requests as requests
                       where requests.id = target.change_request_id),
    -- ADMIN-2b1: what staff changed about the writer's story, and why (S1-E11-08 criterion 4).
    'staff_change', case when target.kind = 'story_changed_by_staff'
                      then public.notification_staff_change_json(target.story_revision_id) end,
    -- ADMIN-2c1: the data request a notice is about: its reference, deadline and why it moved.
    'data_request', (select jsonb_build_object('reference', data_requests.reference,
                       'deadline', public.data_request_deadline(data_requests),
                       'extension_reason', data_requests.extension_reason)
                     from public.data_requests where data_requests.id = target.data_request_id),
    -- CONTESTS-13a2b: the landing page whose entries opened, with its title in each language,
    -- while the page is still up (an archived page gives null, and the row has no link).
    'landing_page', (select jsonb_build_object('slug', pages.slug,
                       'title_ro', live.content #>> '{blocks,0,ro,title}',
                       'title_en', live.content #>> '{blocks,0,en,title}')
                     from public.landing_pages as pages
                     cross join lateral public.landing_page_live_version(pages.id) as live
                     where pages.id = target.landing_page_id and pages.archived_at is null
                       and live.id is not null),
    -- GAPS-12h: the live session about to start, with its title in each language, while it is
    -- still listed (a deleted session gives null, and the row has no link).
    'live_session', (select jsonb_build_object('title_ro', live_sessions.title_ro,
                       'title_en', live_sessions.title_en, 'starts_at', live_sessions.starts_at)
                     from public.live_sessions
                     where live_sessions.id = target.live_session_id and live_sessions.deleted_at is null),
    -- GAPS-16a: the followed thread with new replies, while the reader may still open it.
    'forum_thread', (select jsonb_build_object('number', forum_threads.thread_number,
                       'forum_slug', (select forums.slug from public.forums
                                      where forums.id = forum_threads.forum_id),
                       'title', forum_threads.title)
                     from public.forum_threads
                     where forum_threads.id = target.forum_thread_id
                       and public.forum_thread_is_shown(forum_threads)),
    -- IDEAS-3a: the rank a writer just reached, and their own handle for the link to their profile.
    'writer_rank', case when target.kind = 'rank_reached' then target.writer_rank end,
    'own_handle', case when target.kind = 'rank_reached'
                    then (select profiles.handle from public.profiles where profiles.id = target.user_id) end,
    -- ADMIN-EDIT: the account detail staff changed, and why.
    'profile_change', case when target.kind = 'profile_changed_by_staff'
                        then public.notification_profile_change_json(target.profile_change_id) end,
    'is_required', target.is_required,
    'is_read', target.read_at is not null,
    'at', target.updated_at);
$function$

;

/**
 * notification_category: as in BOOKS-7b, plus profile_changed_by_staff under Staff.
 */
CREATE OR REPLACE FUNCTION public.notification_category(kind public.notification_kind)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select case kind
    when 'new_chapter' then 'stories'
    when 'new_follower' then 'follows'
    when 'moderation_decision' then 'staff'
    when 'report_outcome' then 'staff'
    when 'appeal_decided' then 'staff'
    when 'moderator_mail_reply' then 'staff'
    when 'tag_rejected' then 'staff'
    when 'age_check_decided' then 'staff'
    when 'age_check_18_invite' then 'staff'
    when 'parental_consent_agreed' then 'staff'
    when 'parental_consent_withdrawn' then 'staff'
    when 'login_method_added' then 'staff'
    when 'login_method_removed' then 'staff'
    when 'teacher_check_decided' then 'staff'
    when 'teacher_badge_removed' then 'staff'
    when 'data_export_ready' then 'staff'
    when 'stories_export_ready' then 'staff'
    when 'reading_reminder' then 'staff'
    when 'space_join_request' then 'follows'
    when 'space_join_approved' then 'follows'
    when 'customisation_change_requested' then 'staff'
    when 'certificate_issued' then 'staff'
    when 'class_archived' then 'staff'
    when 'story_changed_by_staff' then 'staff'
    when 'profile_changed_by_staff' then 'staff'
    when 'data_request_confirm' then 'staff'
    when 'data_request_extended' then 'staff'
    when 'data_request_copy_ready' then 'staff'
    when 'picture_opened_by_staff' then 'staff'
    when 'landing_entries_open' then 'stories'
    when 'live_session_soon' then 'stories'
    when 'rank_reached' then 'stories'
    when 'space_handover_offered' then 'follows'
    when 'space_moderator_invited' then 'follows'
    when 'story_featured' then 'stories'
    when 'spotlight_consent_agreed' then 'staff'
    when 'spotlight_consent_withdrawn' then 'staff'
    when 'waitlist_admitted' then 'staff'
    when 'home_comment_invited' then 'staff'
    when 'account_unused_month' then 'staff'
    when 'account_unused_week' then 'staff'
    when 'account_unused_nudge' then 'staff'
    when 'account_unused_closed' then 'staff'
    when 'class_competition_won' then 'staff'
    when 'class_competition_results' then 'staff'
    when 'class_readers_choice' then 'staff'
    when 'comments_resumed' then 'stories'
    when 'story_completed' then 'stories'
    else 'replies'
  end;
$function$

;

/* ---------- Download my data's register of staff tables ---------- */

/**
 * data_export_held_tables: redefined in full with profile_staff_changes added. Its user_id is the
 * member whose detail changed; the member already gets each change, with the detail and the
 * reason, as a notification that is in their export. Everything else is as migration
 * 20270205100511 left it.
 */
create or replace function public.data_export_held_tables()
returns table (table_name text, is_included boolean, why_left_out text)
language sql
immutable
set search_path = ''
as $$
  values
    ('abuse_image_evidence', false, 'evidence kept for the police about a suspected child abuse image; handing it out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('account_staff_notes', false, 'staff notes can name other people (a reporter, a linked account) or a safeguarding concern, so they are not in the automatic file; when the person asks for their data, staff copy the notes in by hand after taking out other people''s details (GDPR art. 15(4) and art. 23; lawyer to check)'),
    ('audit_log', false, 'the record of what staff did; the changes it records about the person are in the groups below'),
    ('brand_assets', false, 'user_id is the staff member who chose a logo, not data about their account'),
    ('case_account_links', false, 'a moderator''s note that two accounts may be one person, kept to spot banned accounts coming back; telling the person would defeat it (GDPR art. 23; lawyer to check)'),
    ('case_actions', false, 'user_id is the staff member who decided; the decisions reach the person as statements of reasons, which are included'),
    ('cases', false, 'open moderation cases; decisions reach the person as statements of reasons, which are included, and an open case may be held back while it is looked into (GDPR art. 23; lawyer to check)'),
    ('compliance_log_entries', false, 'user_id is the staff member who logged an authority order, not data about their account'),
    ('copied_work_notes', true, null),
    ('data_requests', true, null),
    ('featured_picks', false, 'user_id is the staff member who picked a story for Featured this week, not data about their account; the writer is told by a notification, which is in their export'),
    ('interface_text_overrides', false, 'user_id is the admin who edited interface text, not data about their account'),
    ('list_page_backgrounds', false, 'user_id is the admin who chose a genre or tag page background, not data about their account'),
    ('list_page_lines', false, 'user_id is the admin who wrote the line under a genre or tag page''s title, not data about their account'),
    ('moderated_items', true, null),
    ('on_call_rota', true, null),
    ('profile_staff_changes', false, 'each change staff made to the member''s details reaches them as a notification naming the detail and quoting the reason, which is in their export; the record itself also holds the staff member''s user ID and the old value, which the audit log keeps too'),
    ('removed_passages', false, 'the exact words staff removed, which may be someone else''s personal data removed to protect them; the removal itself is in story_revisions'),
    ('safeguarding_referrals', false, 'referrals to the police or a prosecutor; handing them out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('sanctions', true, null),
    ('sign_up_ips', true, null),
    ('staff_custom_role_areas', false, 'user_id is the admin who set an area in a custom role, not data about their account'),
    ('staff_custom_role_holders', true, null),
    ('staff_custom_roles', false, 'user_id is the admin who made the custom role; the roles someone holds are in staff_custom_role_holders'),
    ('staff_interns', true, null),
    ('staff_permissions', true, null),
    ('staff_roles', true, null),
    ('story_restrictions', true, null),
    ('story_revisions', true, null),
    ('writer_follow_picks', false, 'user_id is the admin who put a writer in To follow this week, not data about their account; the writer''s place in the list is shown publicly on the Read page');
$$;

comment on function public.data_export_held_tables() is
  'Internal: every staff table with a user_id and whether Download my data''s "held_about_you" includes it, or why not (QA-7, LOGS-1a, LOOK-4a, S1-E11-33, user stories 1.4, 1.6 and 1.9; GDPR art. 15).';
revoke execute on function public.data_export_held_tables() from public, anon, authenticated;
