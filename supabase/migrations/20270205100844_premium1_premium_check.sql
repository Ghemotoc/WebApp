-- premium1_premium_check: one premium check that every premium feature asks (PREMIUM-1; Robert,
-- 30 Nov 2026, spec "Build: series Atlas, Atlas PDF and premium story stats"; boards E44 and the
-- "Free while we test" notice).
--
-- What it adds:
-- 1. Two settings: premium_open_to_all (on until payments exist, so every premium feature works
--    for everyone) and premium_free_limits (what the free plan keeps once premium closes).
-- 2. is_premium_writer(): false for everyone until paid plans exist (the plans story replaces it).
-- 3. can_use_premium(feature): the one question every premium feature asks. Features are a fixed
--    list: atlas_series, atlas_pdf, story_stats_deep, atlas_unlimited.
-- 4. free_limit() and free_limit_reached(): the free limits, enforced only once premium closes.
-- 5. my_premium(): what the screens need in one read (usePremium()).
-- 6. The Story Atlas's add functions check the free limits, and today's cap of 12 on groups and
--    acts goes, for everyone (Robert, 30 Nov 2026).
-- Ads are not touched: being open to all never removes ads (is_premium_reader() stays false),
-- and scheduling stays open to everyone. Nothing a writer already made is deleted or hidden when
-- a limit starts: a limit only stops new items.
-- Who calls it: src/features/premium (usePremium) and the Atlas screens through the functions
-- below. What it calls: settings, auth.uid().

/* ---------- 1. The settings ---------- */

insert into public.settings (key, value, is_public, description) values
  ('premium_open_to_all', 'true'::jsonb, true,
   'While true, every premium feature is open to everyone with a "Free while we test" notice, and no free limit is enforced. Turned off once payments exist (PREMIUM-1; Robert, 30 Nov 2026).'),
  ('premium_free_limits',
   '{"characters": 5, "world_entries": 30, "ideas": 10, "detail_groups": 3, "acts": 3}'::jsonb, true,
   'What the free plan keeps per story once premium closes: characters, Story world entries, ideas, groups of the writer''s own details and acts (PREMIUM-1; Robert, 30 Nov 2026).')
on conflict (key) do nothing;

/* ---------- 2. Who has premium ---------- */

/**
 * is_premium_writer: true when the signed-in writer pays for premium (Writer, or Reader and
 * Writer). Paid plans don't exist yet, so it is false for everyone; the plans story replaces the
 * body and nothing else changes.
 * Inputs: none (the signed-in writer). Returns: false for now. Internal: can_use_premium().
 */
create or replace function public.is_premium_writer()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  -- No paid plans yet: nobody is premium. A signed-out visitor never is.
  select auth.uid() is not null and false;
$$;
comment on function public.is_premium_writer() is
  'Internal: true when the signed-in writer has premium; false for everyone until paid plans exist (PREMIUM-1).';
revoke execute on function public.is_premium_writer() from public, anon, authenticated;

/* ---------- 3. The one premium check ---------- */

/**
 * can_use_premium: may the signed-in account use this premium feature? The one question every
 * premium feature asks, in the database and (through my_premium) on screen, so switching premium
 * on when payments exist is one change and no screen guesses (PREMIUM-1).
 * Inputs: feature, one of atlas_series, atlas_pdf, story_stats_deep, atlas_unlimited.
 * Returns: true while premium_open_to_all is on, or when the writer has premium; false when
 * signed out.
 * Errors: invalid_parameter_value for a feature not on the list, so a typo never opens or closes
 * a feature silently.
 */
create or replace function public.can_use_premium(feature text)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Step 1: only the features on the fixed list.
  if feature is null
     or feature not in ('atlas_series', 'atlas_pdf', 'story_stats_deep', 'atlas_unlimited') then
    raise exception 'Unknown premium feature.' using errcode = 'invalid_parameter_value';
  end if;
  -- Step 2: a signed-out visitor never uses a premium feature.
  if auth.uid() is null then
    return false;
  end if;
  -- Step 3: open to everyone until payments exist; otherwise only premium writers.
  return coalesce((public.setting_value('premium_open_to_all'))::boolean, false)
    or public.is_premium_writer();
end;
$$;
comment on function public.can_use_premium(text) is
  'May the signed-in account use this premium feature (atlas_series, atlas_pdf, story_stats_deep, atlas_unlimited)? True for everyone while premium_open_to_all is on (PREMIUM-1).';
revoke execute on function public.can_use_premium(text) from public, anon;
grant execute on function public.can_use_premium(text) to authenticated;

/* ---------- 4. The free limits ---------- */

/**
 * free_limit: how many of one kind of Atlas item the free plan keeps per story.
 * Inputs: limit_name, one of characters, world_entries, ideas, detail_groups, acts.
 * Returns: the number from the premium_free_limits setting. Errors: invalid_parameter_value
 * for a name that isn't in the setting. Internal: the Atlas add functions.
 */
create or replace function public.free_limit(limit_name text)
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  kept integer := (public.setting_value('premium_free_limits') ->> limit_name)::integer;
begin
  if kept is null then
    raise exception 'Unknown free limit.' using errcode = 'invalid_parameter_value';
  end if;
  return kept;
end;
$$;
comment on function public.free_limit(text) is
  'Internal: how many of one kind of Atlas item the free plan keeps per story (PREMIUM-1).';
revoke execute on function public.free_limit(text) from public, anon, authenticated;

/**
 * free_limit_reached: true when adding one more item would go past a free limit: the writer
 * can't use atlas_unlimited (premium is closed and they don't have it) and already has as many
 * as the free plan keeps. Items made before stay; only new ones stop.
 * Inputs: limit_name (see free_limit), current_count, how many the story has now.
 * Returns: true when the add must be refused. Internal: the Atlas add functions.
 */
create or replace function public.free_limit_reached(limit_name text, current_count integer)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select current_count >= public.free_limit(limit_name)
    and not public.can_use_premium('atlas_unlimited');
$$;
comment on function public.free_limit_reached(text, integer) is
  'Internal: true when a free writer is at a free limit and premium is closed (PREMIUM-1).';
revoke execute on function public.free_limit_reached(text, integer) from public, anon, authenticated;

/* ---------- 5. What the screens read ---------- */

/**
 * my_premium: everything a screen needs to know about premium in one read, for usePremium().
 * Inputs: none (the signed-in account).
 * Returns: { openToAll, features: { atlas_series, atlas_pdf, story_stats_deep, atlas_unlimited },
 *   freeLimits: { characters, world_entries, ideas, detail_groups, acts } }.
 * Errors: insufficient_privilege when signed out.
 */
create or replace function public.my_premium()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'Sign in to see premium.' using errcode = 'insufficient_privilege';
  end if;
  return jsonb_build_object(
    'openToAll', coalesce((public.setting_value('premium_open_to_all'))::boolean, false),
    'features', jsonb_build_object(
      'atlas_series', public.can_use_premium('atlas_series'),
      'atlas_pdf', public.can_use_premium('atlas_pdf'),
      'story_stats_deep', public.can_use_premium('story_stats_deep'),
      'atlas_unlimited', public.can_use_premium('atlas_unlimited')),
    'freeLimits', public.setting_value('premium_free_limits'));
end;
$$;
comment on function public.my_premium() is
  'What the signed-in account may use of premium, whether premium is open to all and the free limits (PREMIUM-1).';
revoke execute on function public.my_premium() from public, anon;
grant execute on function public.my_premium() to authenticated;

/* ---------- 6. The Atlas add functions check the free limits ---------- */

/**
 * create_story_character: Adds a character to one of the caller's story plans and returns its ID (S1-E17-08). The free plan keeps 5 once premium closes (PREMIUM-1, hint free_limit).
 * Errors: as before, plus check_violation with hint free_limit when a free writer is at a free
 * limit and premium is closed. Called by the Story Atlas screens.
 */
create or replace function public.create_story_character(story_slug text, character_name text, character_role text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  target_story_id uuid;
  new_id uuid;
begin
  -- Step 1: a signed-in writer and their own live story.
  if caller_id is null then
    raise exception 'Sign in to add a character.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_live_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: the bounds on one story's cast, one add at a time so two presses at once can't both
  -- slip under a limit. The free plan keeps 5 once premium closes (PREMIUM-1); characters made
  -- before then all stay and stay editable.
  perform pg_advisory_xact_lock(hashtext('story_characters:' || target_story_id::text));
  if public.free_limit_reached('characters',
       (select count(*)::integer from public.story_characters where story_id = target_story_id)) then
    raise exception 'The free plan keeps % characters per story. Premium has no limit.',
      public.free_limit('characters')
      using errcode = 'check_violation', hint = 'free_limit';
  end if;
  if (select count(*) from public.story_characters where story_id = target_story_id) >= 500 then
    raise exception 'A story can hold at most 500 characters.'
      using errcode = 'check_violation', hint = 'too_many_characters';
  end if;
  -- Step 3: the character; the table's checks refuse an empty name or an unknown role.
  insert into public.story_characters (story_id, user_id, name, role)
  values (target_story_id, caller_id, btrim(character_name), character_role)
  returning id into new_id;
  return jsonb_build_object('outcome', 'ok', 'id', new_id);
end;
$$;
comment on function public.create_story_character(story_slug text, character_name text, character_role text) is
  'Adds a character to one of the caller''s story plans and returns its ID (S1-E17-08). The free plan keeps 5 once premium closes (PREMIUM-1, hint free_limit).';

/**
 * create_bible_entry: Adds an entry to one of the caller's bible sections (S1-E17-18). The free plan keeps 30 Story world entries once premium closes (PREMIUM-1, hint free_limit).
 * Errors: as before, plus check_violation with hint free_limit when a free writer is at a free
 * limit and premium is closed. Called by the Story Atlas screens.
 */
create or replace function public.create_bible_entry(section_id uuid, entry_title text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_section public.story_bible_sections;
  new_id uuid;
begin
  if (select auth.uid()) is null then
    raise exception 'Sign in to change your story bible.' using errcode = 'insufficient_privilege';
  end if;
  target_section := public.my_bible_section(section_id);
  if target_section.id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- One add at a time per story, so two presses at once can't both slip under a limit.
  perform pg_advisory_xact_lock(hashtext('story_bible_entries:' || target_section.story_id::text));
  -- The free plan keeps 30 Story world entries once premium closes (PREMIUM-1).
  if public.free_limit_reached('world_entries',
       (select count(*)::integer from public.story_bible_entries where story_id = target_section.story_id)) then
    raise exception 'The free plan keeps % Story world entries per story. Premium has no limit.',
      public.free_limit('world_entries')
      using errcode = 'check_violation', hint = 'free_limit';
  end if;
  if (select count(*) from public.story_bible_entries where story_id = target_section.story_id) >= 2000 then
    raise exception 'A bible can hold at most 2,000 entries.' using errcode = 'check_violation', hint = 'too_many_entries';
  end if;
  insert into public.story_bible_entries (story_id, user_id, section_id, title)
  values (target_section.story_id, target_section.user_id, target_section.id,
    btrim(public.normalise_romanian_letters(coalesce(entry_title, ''))))
  returning id into new_id;
  return jsonb_build_object('outcome', 'ok', 'id', new_id);
end;
$$;
comment on function public.create_bible_entry(section_id uuid, entry_title text) is
  'Adds an entry to one of the caller''s bible sections (S1-E17-18). The free plan keeps 30 Story world entries once premium closes (PREMIUM-1, hint free_limit).';

/**
 * add_story_idea: Adds a question, idea, to-do or decision to one of the caller's stories (S1-E17-27). The free plan keeps 10 once premium closes (PREMIUM-1, hint free_limit).
 * Errors: as before, plus check_violation with hint free_limit when a free writer is at a free
 * limit and premium is closed. Called by the Story Atlas screens.
 */
create or replace function public.add_story_idea(story_slug text, idea_kind text, idea_body text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_story_id uuid;
  new_id uuid;
begin
  if (select auth.uid()) is null then
    raise exception 'Sign in to add a note.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_planned_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- One add at a time per story, so two presses at once can't both slip under a limit.
  perform pg_advisory_xact_lock(hashtext('story_ideas:' || target_story_id::text));
  -- The free plan keeps 10 once premium closes (PREMIUM-1); notes made before then all stay.
  if public.free_limit_reached('ideas',
       (select count(*)::integer from public.story_ideas where story_ideas.story_id = target_story_id)) then
    raise exception 'The free plan keeps % ideas per story. Premium has no limit.', public.free_limit('ideas')
      using errcode = 'check_violation', hint = 'free_limit';
  end if;
  if (select count(*) from public.story_ideas where story_ideas.story_id = target_story_id) >= 1000 then
    raise exception 'A story can hold at most 1,000 notes.' using errcode = 'check_violation', hint = 'too_many_ideas';
  end if;
  insert into public.story_ideas (story_id, user_id, kind, body)
  values (target_story_id, (select auth.uid()), idea_kind, public.plan_text(idea_body))
  returning id into new_id;
  return jsonb_build_object('outcome', 'ok', 'id', new_id);
end;
$$;
comment on function public.add_story_idea(story_slug text, idea_kind text, idea_body text) is
  'Adds a question, idea, to-do or decision to one of the caller''s stories (S1-E17-27). The free plan keeps 10 once premium closes (PREMIUM-1, hint free_limit).';

/**
 * add_character_detail: Adds one of the caller's own details to every character sheet of a story (GAPS-1). Since PREMIUM-1 groups of the writer's own have no cap; the free plan keeps 3 once premium closes (hint free_limit).
 * Errors: as before, plus check_violation with hint free_limit when a free writer is at a free
 * limit and premium is closed. Called by the Story Atlas screens.
 */
create or replace function public.add_character_detail(story_slug text, field_name text, sheet_group text, own_group text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  target_story_id uuid;
  wanted_group text := nullif(btrim(coalesce(own_group, '')), '');
  wanted_name text := btrim(coalesce(field_name, ''));
  new_id uuid;
begin
  -- Step 1: a signed-in writer and their own live story.
  if caller_id is null then
    raise exception 'Sign in to add a detail.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_live_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- One change to a story's details at a time: two presses of "Add" at the same moment wait
  -- for each other, so the checks below see the first one's detail (break test, 10 Nov 2026).
  perform pg_advisory_xact_lock(hashtext('story_character_fields:' || target_story_id::text));
  -- Step 2: one place at most.
  if sheet_group is not null and wanted_group is not null then
    raise exception 'A detail sits in one place.'
      using errcode = 'check_violation', hint = 'two_places';
  end if;
  -- A group that differs only in capitals is the same group: the detail joins it under the
  -- spelling it already has, so a sheet never shows "Magic" and "magic" as two cards.
  if wanted_group is not null then
    wanted_group := coalesce(
      (select fields.own_group from public.story_character_fields as fields
       where fields.story_id = target_story_id and lower(fields.own_group) = lower(wanted_group)
       order by fields.position limit 1),
      wanted_group);
  end if;
  -- One name once in a place (removed details included: they come back from the at-a-glance
  -- page), so two boxes with the same label never sit side by side.
  if exists (select 1 from public.story_character_fields as fields
             where fields.story_id = target_story_id
               and lower(fields.name) = lower(wanted_name)
               and fields.sheet_group is not distinct from add_character_detail.sheet_group
               and fields.own_group is not distinct from wanted_group) then
    raise exception 'This place already has a detail with that name.'
      using errcode = 'check_violation', hint = 'detail_name_taken';
  end if;
  -- Step 3: the bounds. 40 details as in add_character_field(), hidden ones included (they keep
  -- their values). Groups of the writer's own have no cap of their own since PREMIUM-1 (Robert,
  -- 30 Nov 2026: "the cap of 12 goes now"); the free plan keeps 3 once premium closes.
  if (select count(*) from public.story_character_fields where story_id = target_story_id) >= 40 then
    raise exception 'A story can hold at most 40 character fields of your own.'
      using errcode = 'check_violation', hint = 'too_many_fields';
  end if;
  if wanted_group is not null
     and not exists (select 1 from public.story_character_fields as fields
                     where fields.story_id = target_story_id and fields.own_group = wanted_group)
     and (select count(distinct fields.own_group) from public.story_character_fields as fields
          where fields.story_id = target_story_id) >= public.free_limit('detail_groups')
     and not public.can_use_premium('atlas_unlimited') then
    raise exception 'The free plan keeps % groups of your own details per story. Premium has no limit.',
      public.free_limit('detail_groups')
      using errcode = 'check_violation', hint = 'free_limit';
  end if;
  -- Step 4: the detail, after the others.
  insert into public.story_character_fields (story_id, user_id, position, name, sheet_group, own_group)
  values (target_story_id, caller_id,
    coalesce((select max(position) from public.story_character_fields where story_id = target_story_id), 0) + 1,
    wanted_name, sheet_group, wanted_group)
  returning id into new_id;
  return jsonb_build_object('outcome', 'ok', 'id', new_id);
end;
$$;
comment on function public.add_character_detail(story_slug text, field_name text, sheet_group text, own_group text) is
  'Adds one of the caller''s own details to every character sheet of a story (GAPS-1). Since PREMIUM-1 groups of the writer''s own have no cap; the free plan keeps 3 once premium closes (hint free_limit).';

/**
 * add_plan_act: Adds an act to the caller's own story plan, after the acts it has (GAPS-2a). Since PREMIUM-1 there is no cap of 12; the free plan keeps 3 once premium closes (hint free_limit).
 * Errors: as before, plus check_violation with hint free_limit when a free writer is at a free
 * limit and premium is closed. Called by the Story Atlas screens.
 */
create or replace function public.add_plan_act(story_slug text, act_name text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  target_story_id uuid;
  new_id uuid;
begin
  -- Step 1: a signed-in writer and their own live story.
  if caller_id is null then
    raise exception 'Sign in to add an act.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_live_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- One change to a story's acts at a time: two presses of "Add" at the same moment wait for
  -- each other, so the checks below see the first one's act (break test, 10 Nov 2026).
  perform pg_advisory_xact_lock(hashtext('story_plan_acts:' || target_story_id::text));
  -- Step 2: one name once, capitals aside, so two columns never carry the same heading.
  if exists (select 1 from public.story_plan_acts as acts
             where acts.story_id = target_story_id
               and lower(acts.name) = lower(btrim(coalesce(act_name, '')))) then
    raise exception 'This story already has an act with that name.'
      using errcode = 'check_violation', hint = 'name_taken';
  end if;
  -- The bounds. The cap of 12 acts went in PREMIUM-1 (Robert, 30 Nov 2026); 100 stays as a
  -- guard against a runaway script, far past any real board. The free plan keeps 3 once premium
  -- closes; acts made before then all stay.
  if (select count(*) from public.story_plan_acts where story_id = target_story_id) >= 100 then
    raise exception 'A story can hold at most 100 acts.'
      using errcode = 'check_violation', hint = 'too_many_acts';
  end if;
  if public.free_limit_reached('acts',
       (select count(*)::integer from public.story_plan_acts where story_id = target_story_id)) then
    raise exception 'The free plan keeps % acts per story. Premium has no limit.', public.free_limit('acts')
      using errcode = 'check_violation', hint = 'free_limit';
  end if;
  -- Step 3: the act, after the others.
  insert into public.story_plan_acts (story_id, user_id, position, name)
  values (target_story_id, caller_id,
    coalesce((select max(position) from public.story_plan_acts where story_id = target_story_id), 0) + 1,
    btrim(act_name))
  returning id into new_id;
  return jsonb_build_object('outcome', 'ok', 'id', new_id);
end;
$$;
comment on function public.add_plan_act(story_slug text, act_name text) is
  'Adds an act to the caller''s own story plan, after the acts it has (GAPS-2a). Since PREMIUM-1 there is no cap of 12; the free plan keeps 3 once premium closes (hint free_limit).';
