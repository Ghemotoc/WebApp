-- Prompt picks: the three stories staff pick from a prompt of the week (board A03).
--
-- Board A03 of the website new look draws "Last Sunday's shelf" under the prompt of the week:
-- three stories written from last week's prompt, each with the writer, likes and reads, and the
-- prompt's line says "the best three go on the Sunday shelf". Robert asked (5 Dec 2026, 17:05
-- UTC) for an evergreen, staff-run community feature instead of a fixed Sunday job, so it is
-- named "Prompt picks" ("Alese din tema săptămânii"): staff pick up to three stories from a
-- prompt in Staff › Hub, from a suggested list (most likes first, reads break ties), can change
-- them or switch the section off, and the hub shows nothing while no picks are published
-- (docs/board-fixes.md).
--
-- What it adds:
--   prompt_picks                       the picks, one row per story and place, kept as a record
--   feature flag prompt_picks          staff switch the section on or off (on by default)
--   admin_prompt_picks_state(prompt)   staff: the switch, the current picks and the suggestions
--   admin_set_prompt_picks(...)        staff: replace a prompt's picks, logged with before/after
--   admin_set_prompt_picks_shown(...)  staff: switch the hub section on or off, logged
--   hub_prompt_picks()                 members: the latest picks this member may see
-- Who calls it: src/features/hub/api/hubPromptPicks.ts. Tests: 475-prompt-picks.test.sql.

-- Step 1: the picks. A staff action table, so user_id is the staff member who picked (rule 15).
create table public.prompt_picks (
  id uuid primary key default gen_random_uuid(),
  writing_prompt_id uuid not null references public.writing_prompts (id) on delete cascade,
  story_id uuid not null references public.stories (id) on delete cascade,
  position integer not null,
  user_id uuid not null references public.profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  removed_at timestamptz,
  -- Board A03 draws three places.
  constraint prompt_picks_position_range check (position between 1 and 3)
);

comment on table public.prompt_picks is
  'kind: staff
Prompt picks: the stories staff picked from a writing prompt for the Writers'' hub, in order. A save replaces a prompt''s picks: old rows get removed_at, new rows are added (NEWLOOK-3c, board A03).';

comment on column public.prompt_picks.user_id is 'The staff member who picked the story.';

-- One story per place, and a story only once, among a prompt's current picks.
create unique index prompt_picks_current_position_idx
  on public.prompt_picks (writing_prompt_id, position) where removed_at is null;
create unique index prompt_picks_current_story_idx
  on public.prompt_picks (writing_prompt_id, story_id) where removed_at is null;
create index prompt_picks_story_idx on public.prompt_picks (story_id);
create index prompt_picks_user_idx on public.prompt_picks (user_id);

-- Taking picks down sets removed_at, so updated_at follows every change.
create trigger prompt_picks_set_updated_at before update on public.prompt_picks
  for each row execute function public.set_updated_at();

alter table public.prompt_picks enable row level security;

-- Staff who run the Writers' hub (the contests area, as for the prompts) read the record.
-- Members never read the table: hub_prompt_picks() answers for them, with every reader rule.
create policy prompt_picks_select_hub_staff on public.prompt_picks
  for select to authenticated
  using ((select public.staff_may('contests', 'view')));

comment on policy prompt_picks_select_hub_staff on public.prompt_picks is
  'Allows staff with the contests area, who run the Writers'' hub, to read the picks; members read them only through hub_prompt_picks() (NEWLOOK-3c).';

-- Exactly what the policy needs (CLAUDE.md, table grants).
grant select on public.prompt_picks to authenticated;

-- Step 2: the staff switch. On by default; the section still hides while nothing is picked.
insert into public.feature_flags (key, is_enabled, is_public, description)
values ('prompt_picks', true, true,
  'While on, the Writers'' hub shows Prompt picks, the stories staff picked from a recent prompt of the week (board A03, NEWLOOK-3c). Staff switch it in Staff › Hub.')
on conflict (key) do nothing;

-- Step 3: whether a story may be put on show as a pick of this prompt.
-- prompt_pick_refusal: why a story can't be a pick of a prompt, or null when it can.
-- Inputs: the prompt and the story. Returns: a few plain words, or null.
-- Where it fits: admin_set_prompt_picks() refuses with it; the suggestions leave such stories out.
create or replace function public.prompt_pick_refusal(target_prompt_id uuid, target_story_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when stories.id is null then 'there is no such story'
    when stories.writing_prompt_id is distinct from target_prompt_id
      then 'it was not written from this prompt'
    -- Published, public, on the web and not hidden or removed by moderators.
    when not public.story_is_searchable(stories.id) then 'it is not open to everyone'
    else null end
  from (select target_story_id as id) as wanted
  left join public.stories on stories.id = wanted.id and stories.deleted_at is null;
$$;

comment on function public.prompt_pick_refusal(uuid, uuid) is
  'Internal: why a story can''t be one of a prompt''s picks (not from the prompt, not open to everyone), or null (NEWLOOK-3c).';

revoke all on function public.prompt_pick_refusal(uuid, uuid) from public;

-- Step 4: what Staff › Hub shows for one prompt.
-- admin_prompt_picks_state: the switch, a prompt's current picks and up to 20 suggestions.
-- Inputs: the prompt. Returns: jsonb { is_shown, picks: [story ids in order], suggestions: [...] },
-- each suggestion with story_id, slug, title, writer handle, likes and reads, most likes first
-- and reads breaking ties (Robert, 5 Dec 2026, 17:05 UTC).
-- Errors: insufficient_privilege for anyone without the contests area.
-- Where it fits: Staff › Hub › Prompt picks (PromptPicksSection).
create or replace function public.admin_prompt_picks_state(prompt_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  current_picks jsonb;
  suggestions jsonb;
begin
  -- Step 1: the Writers' hub staff only (the server decides, architecture 1.8.1).
  if not public.staff_may('contests', 'view') then
    raise exception 'Only contest staff can see prompt picks.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: the prompt's picks as they stand, in order.
  select coalesce(jsonb_agg(prompt_picks.story_id order by prompt_picks.position), '[]'::jsonb)
  into current_picks
  from public.prompt_picks
  where prompt_picks.writing_prompt_id = prompt_id and prompt_picks.removed_at is null;
  -- Step 3: the stories from this prompt that may be picked, the most liked first.
  select coalesce(jsonb_agg(row_json order by likes desc, reads desc, title), '[]'::jsonb)
  into suggestions
  from (
    select jsonb_build_object('story_id', stories.id, 'slug', stories.slug, 'title', stories.title,
        'writer_handle', profiles.handle, 'likes', public.story_like_total(stories.id),
        'reads', public.story_read_total(stories.id)) as row_json,
      public.story_like_total(stories.id) as likes, public.story_read_total(stories.id) as reads,
      stories.title
    from public.stories
    join public.profiles on profiles.id = stories.user_id
    where stories.writing_prompt_id = prompt_id
      and stories.deleted_at is null
      and public.prompt_pick_refusal(prompt_id, stories.id) is null
    order by likes desc, reads desc, stories.title
    limit 20
  ) as ranked;
  return jsonb_build_object('is_shown', public.is_feature_enabled('prompt_picks'),
    'picks', current_picks, 'suggestions', suggestions);
end;
$$;

comment on function public.admin_prompt_picks_state(uuid) is
  'Contest staff: the Prompt picks switch, a prompt''s current picks and up to 20 suggestions, most likes first, reads breaking ties (NEWLOOK-3c).';

revoke all on function public.admin_prompt_picks_state(uuid) from public;
grant execute on function public.admin_prompt_picks_state(uuid) to authenticated;

-- Step 5: staff replace a prompt's picks.
-- admin_set_prompt_picks: replace a prompt's picks with up to three stories, in order.
-- Inputs: the prompt, the story IDs in their places (an empty list takes the picks down) and
-- a reason for the audit log. Returns: nothing.
-- Errors: insufficient_privilege without the contests area; check_violation for a missing
-- reason, more than three stories, a story twice or a story that can't be picked;
-- no_data_found for a prompt that doesn't exist.
-- Where it fits: Staff › Hub › Prompt picks, Publish picks.
create or replace function public.admin_set_prompt_picks(prompt_id uuid, story_ids uuid[], reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  picks uuid[] := coalesce(story_ids, '{}');
  before_list uuid[];
  refused text;
  pick_position integer;
begin
  -- Step 1: the Writers' hub staff only, with a reason.
  if not public.staff_may('contests', 'act') then
    raise exception 'Only contest staff can change prompt picks.' using errcode = 'insufficient_privilege';
  end if;
  if reason is null or btrim(reason) = '' then
    raise exception 'Say why you are changing the prompt picks.' using errcode = 'check_violation';
  end if;
  if not exists (select 1 from public.writing_prompts
                 where writing_prompts.id = prompt_id and writing_prompts.deleted_at is null) then
    raise exception 'There is no such writing prompt.' using errcode = 'no_data_found';
  end if;
  -- Step 2: the list's shape: three places at most, no story twice.
  if cardinality(picks) > 3 then
    raise exception 'Prompt picks hold at most 3 stories.' using errcode = 'check_violation';
  end if;
  if cardinality(picks) <> (select count(distinct pick) from unnest(picks) as pick) then
    raise exception 'A story is in the list twice.' using errcode = 'check_violation';
  end if;
  -- Step 3: every story must come from this prompt and be open to everyone.
  select public.prompt_pick_refusal(prompt_id, pick) into refused
  from unnest(picks) as pick
  where public.prompt_pick_refusal(prompt_id, pick) is not null
  limit 1;
  if refused is not null then
    raise exception 'A story in the list can''t be picked: %.', refused using errcode = 'check_violation';
  end if;
  -- Step 4: take the old picks out (kept as a record) and put the new ones in, in order.
  select coalesce(array_agg(prompt_picks.story_id order by prompt_picks.position), '{}')
  into before_list
  from public.prompt_picks
  where prompt_picks.writing_prompt_id = prompt_id and prompt_picks.removed_at is null;
  update public.prompt_picks set removed_at = now(), updated_at = now()
  where prompt_picks.writing_prompt_id = prompt_id and prompt_picks.removed_at is null;
  for pick_position in 1 .. cardinality(picks) loop
    insert into public.prompt_picks (writing_prompt_id, story_id, position, user_id)
    values (prompt_id, picks[pick_position], pick_position, (select auth.uid()));
  end loop;
  -- Step 5: the audit row with both lists, in the same transaction.
  perform public.log_staff_action('prompt_picks.set', 'writing_prompts', prompt_id::text, null, reason,
    jsonb_build_object('story_ids', to_jsonb(before_list)),
    jsonb_build_object('story_ids', to_jsonb(picks)));
end;
$$;

comment on function public.admin_set_prompt_picks(uuid, uuid[], text) is
  'Contest staff: replace a prompt''s picks (at most 3, each from the prompt and open to everyone), logged with before and after (NEWLOOK-3c).';

revoke all on function public.admin_set_prompt_picks(uuid, uuid[], text) from public;
grant execute on function public.admin_set_prompt_picks(uuid, uuid[], text) to authenticated;

-- Step 6: staff switch the section on or off from Staff › Hub.
-- admin_set_prompt_picks_shown: switch Prompt picks on the Writers' hub on or off.
-- Inputs: on or off. Returns: the new state.
-- Errors: insufficient_privilege without the contests area.
-- Where it fits: the switch on Staff › Hub › Prompt picks (the same flag shows in Settings).
create or replace function public.admin_set_prompt_picks_shown(turn_on boolean)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  was_on boolean;
begin
  -- Step 1: the Writers' hub staff only.
  if not public.staff_may('contests', 'act') then
    raise exception 'Only contest staff can switch prompt picks.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: the flag as it was, locked, then the change and its log line together.
  select feature_flags.is_enabled into was_on from public.feature_flags
  where feature_flags.key = 'prompt_picks' for update;
  update public.feature_flags set is_enabled = coalesce(turn_on, false), updated_at = now()
  where feature_flags.key = 'prompt_picks';
  perform public.log_staff_action('settings.flag', 'feature_flags', 'prompt_picks', null, null,
    jsonb_build_object('is_enabled', was_on), jsonb_build_object('is_enabled', coalesce(turn_on, false)));
  return coalesce(turn_on, false);
end;
$$;

comment on function public.admin_set_prompt_picks_shown(boolean) is
  'Contest staff: switch Prompt picks on the Writers'' hub on or off, logged like a Settings flag (NEWLOOK-3c).';

revoke all on function public.admin_set_prompt_picks_shown(boolean) from public;
grant execute on function public.admin_set_prompt_picks_shown(boolean) to authenticated;

-- Step 7: what a member sees on the Writers' hub.
-- hub_prompt_picks: the latest prompt's picks this member may see.
-- Inputs: none (the caller from the session). Returns: jsonb { prompt_id, prompt_ro, prompt_en,
-- stories: [{ story_id, slug, title, writer_handle, likes, reads }] } for the most recent prompt
-- that has started and has picks, or null when the switch is off, nothing is picked or every
-- pick is hidden from this member (the section then hides).
-- Where it fits: HubPromptPicks under the prompt of the week.
create or replace function public.hub_prompt_picks()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with caller as (
    select (select auth.uid()) as id
  ),
  blocked as (
    select blocks.blocked_user_id as person_id from public.blocks, caller where blocks.user_id = caller.id
    union
    select blocks.user_id from public.blocks, caller where blocks.blocked_user_id = caller.id
  ),
  latest_prompt as (
    -- The newest prompt that has started and still has picks.
    select writing_prompts.id, writing_prompts.prompt_ro, writing_prompts.prompt_en
    from public.writing_prompts
    where writing_prompts.deleted_at is null
      and writing_prompts.starts_on <= public.romania_today()
      and exists (select 1 from public.prompt_picks
                  where prompt_picks.writing_prompt_id = writing_prompts.id
                    and prompt_picks.removed_at is null)
    order by writing_prompts.starts_on desc
    limit 1
  ),
  shown as (
    select prompt_picks.position, (public.story_card_json(stories.id)) as card,
      public.story_like_total(stories.id) as likes, public.story_read_total(stories.id) as reads
    from latest_prompt
    join public.prompt_picks on prompt_picks.writing_prompt_id = latest_prompt.id
      and prompt_picks.removed_at is null
    join public.stories on stories.id = prompt_picks.story_id
    where public.prompt_pick_refusal(latest_prompt.id, stories.id) is null
      -- CLAUDE.md rule 18: never above the reader's rating; rule 6: never across a block.
      and public.rating_allows(stories.rating)
      and not exists (select 1 from blocked where blocked.person_id = stories.user_id)
      -- COUNTRY-1: never a story hidden in the reader's country.
      and not public.story_hidden_here(stories.hidden_in_countries, stories.user_id)
  )
  select case
    -- Signed in only, and only while staff keep the section on.
    when (select caller.id from caller) is null or not public.is_feature_enabled('prompt_picks') then null
    when not exists (select 1 from shown) then null
    else (
      select jsonb_build_object('prompt_id', latest_prompt.id, 'prompt_ro', latest_prompt.prompt_ro,
        'prompt_en', latest_prompt.prompt_en,
        'stories', (select jsonb_agg(jsonb_build_object('story_id', shown.card ->> 'id',
            'slug', shown.card ->> 'slug', 'title', shown.card ->> 'title',
            'writer_handle', shown.card -> 'writer' ->> 'handle',
            'likes', shown.likes, 'reads', shown.reads) order by shown.position) from shown))
      from latest_prompt)
    end;
$$;

comment on function public.hub_prompt_picks() is
  'Members: the most recent prompt''s picks this member may see (rating, blocks, country), or null while the switch is off or nothing shows (NEWLOOK-3c, board A03).';

revoke all on function public.hub_prompt_picks() from public;
grant execute on function public.hub_prompt_picks() to authenticated;

/*
 * data_export_held_tables: redefined in full with prompt_picks added (NEWLOOK-3c). Every staff
 * table with a user_id is listed here or in data_export_tables() (database test 298); the staff
 * member who chose a pick is not data about their account, so the row is left out with the reason.
 * Who calls it: export_held_about_of() and test 298. What it calls: nothing.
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
    ('guide_reviews', false, 'user_id is the staff member who asked for a guide''s review, not data about their account; the guide itself is staff-written site copy'),
    ('interface_text_overrides', false, 'user_id is the admin who edited interface text, not data about their account'),
    ('list_page_backgrounds', false, 'user_id is the admin who chose a genre or tag page background, not data about their account'),
    ('list_page_lines', false, 'user_id is the admin who wrote the line under a genre or tag page''s title, not data about their account'),
    ('moderated_items', true, null),
    ('on_call_rota', true, null),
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

comment on function public.data_export_held_tables() is
  'Internal: every staff table with a user_id and whether Download my data''s "held_about_you" includes it, or why not (QA-7, LOGS-1a, LOOK-4a, S1-E11-33, S1-E11-42, NEWLOOK-3c, user stories 1.4, 1.6 and 1.9; GDPR art. 15).';
revoke execute on function public.data_export_held_tables() from public, anon, authenticated;
