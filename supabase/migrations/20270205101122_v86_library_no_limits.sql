/*
 * V86: the Library without plan limits (Robert, 12 Dec 2026, 10:34 to 10:37 UTC; boards C01, C02,
 * C03, C07, C08 and E44 of the new-look canvas).
 *
 * Why: every member has every Premium feature free until payments exist (PREMIUM-1,
 * premium_open_to_all), and Premium keeps bookshelves without a limit (board E44: "3 shelves of 10
 * on the free plan, 10 shelves on Pro, no limit on Premium"). CALM-4 capped bookshelves at 3 of 10
 * for everyone, so today's members met a free-plan limit while nobody is on a free plan. This
 * lifts the cap the way plans intend: the limits only apply to an account without Premium, and
 * today that is nobody.
 *
 * What it changes:
 * 1. can_use_premium() learns one more feature on its fixed list, library_unlimited (bookshelves
 *    and books on them without a limit).
 * 2. create_reading_list() and set_story_in_reading_list() check the two limits
 *    (reading_lists_max, reading_list_stories_max) only when the caller can't use
 *    library_unlimited. The settings stay, as what the free plan keeps once premium closes.
 * 3. reading_list_json() draws a bookshelf's latest 20 covers, the most one shelf of stories shows
 *    (CLAUDE.md rule 20), instead of as many as the free limit allowed.
 * 4. The two settings' descriptions say they apply once premium closes.
 * Nothing is deleted: a member keeps every bookshelf and every book, as before.
 * Who calls it: the Library (my_reading_lists()), the bookshelf page (reading_list_page()), the
 * Add to a bookshelf panel (story_reading_lists(), set_story_in_reading_list()) and the New
 * bookshelf form (create_reading_list()). What it calls: setting_value(), has_pro() through
 * is_premium_writer().
 */

/* ---------- 1. The premium feature ---------- */

/**
 * can_use_premium: may the signed-in account use this premium feature? The one question every
 * premium feature asks (PREMIUM-1). V86 adds library_unlimited: bookshelves without the free
 * plan's limits.
 * Inputs: feature, one of atlas_series, atlas_pdf, story_stats_deep, atlas_unlimited,
 * library_unlimited.
 * Returns: true while premium_open_to_all is on, or when the account has premium (Pro today);
 * false when signed out.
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
     or feature not in ('atlas_series', 'atlas_pdf', 'story_stats_deep', 'atlas_unlimited',
                        'library_unlimited') then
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
  'May the signed-in account use this premium feature (atlas_series, atlas_pdf, story_stats_deep, atlas_unlimited, library_unlimited)? True for everyone while premium_open_to_all is on (PREMIUM-1; library_unlimited V86).';

/* ---------- 2. Making a bookshelf ---------- */

/**
 * create_reading_list: makes a private, empty bookshelf (reading list) for the caller (GAPS-6).
 * V86: the free plan's limit on bookshelves (reading_lists_max) applies only to an account
 * without Premium, and every member has Premium until payments exist (board E44).
 * Inputs: list_name, 1 to 60 characters of plain text.
 * Returns: {"id": <the new list's id>}.
 * Errors: insufficient_privilege when signed out; check_violation with hint name_length,
 * name_html (clean_reading_list_name()), name_taken, or too_many_lists (free plan only).
 */
create or replace function public.create_reading_list(list_name text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  clean_name text;
  most_lists integer := coalesce(public.setting_value('reading_lists_max') #>> '{}', '30')::integer;
  new_id uuid;
begin
  -- Step 1: signed in, with a real name.
  if caller_id is null then
    raise exception 'Log in to make a reading list.' using errcode = 'insufficient_privilege';
  end if;
  clean_name := public.clean_reading_list_name(list_name);
  -- Step 2: one change to this person's lists at a time, so two presses of "Create" at the same
  -- moment can't both pass the checks below.
  perform pg_advisory_xact_lock(hashtext('reading_lists:' || caller_id::text));
  if exists (select 1 from public.reading_lists
             where user_id = caller_id and deleted_at is null and lower(name) = lower(clean_name)) then
    raise exception 'You already have a list with that name.'
      using errcode = 'check_violation', hint = 'name_taken';
  end if;
  -- Step 3: the free plan's limit, only for an account without Premium (V86; board E44).
  if not public.can_use_premium('library_unlimited')
     and (select count(*) from public.reading_lists
          where user_id = caller_id and deleted_at is null) >= most_lists then
    raise exception 'You can have at most % reading lists.', most_lists
      using errcode = 'check_violation', hint = 'too_many_lists';
  end if;
  -- Step 4: the list, private until its owner says otherwise.
  insert into public.reading_lists (user_id, name) values (caller_id, clean_name)
  returning id into new_id;
  return jsonb_build_object('id', new_id);
end;
$$;

comment on function public.create_reading_list(text) is
  'Makes a private, empty reading list (bookshelf) for the caller; the free plan''s limit applies only without Premium (GAPS-6; V86).';

/* ---------- 3. Putting a story on a bookshelf ---------- */

/**
 * set_story_in_reading_list: puts a story on one of the caller's bookshelves or takes it off
 * (GAPS-6). V86: the free plan's limit on books per bookshelf (reading_list_stories_max) applies
 * only to an account without Premium, and every member has Premium until payments exist.
 * Inputs: list_id, story_slug, is_in (true puts it on, anything else takes it off).
 * Returns: {"outcome": "ok", "in_list": <boolean>} or {"outcome": "not_found"} for a list that
 * isn't the caller's.
 * Errors: insufficient_privilege when signed out; no_data_found for a story the caller can't
 * read; check_violation with hint too_many_stories (free plan only).
 */
create or replace function public.set_story_in_reading_list(list_id uuid, story_slug text, is_in boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  target_story_id uuid;
  most_stories integer := coalesce(public.setting_value('reading_list_stories_max') #>> '{}', '200')::integer;
begin
  -- Step 1: signed in, and the caller's own list. The lock makes two presses at the same moment
  -- wait for each other, so the count below is true.
  if caller_id is null then
    raise exception 'Log in to keep reading lists.' using errcode = 'insufficient_privilege';
  end if;
  perform pg_advisory_xact_lock(hashtext('reading_lists:' || caller_id::text));
  if not exists (select 1 from public.reading_lists
                 where id = list_id and user_id = caller_id and deleted_at is null) then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: taking a story out works on any story in the list.
  if is_in is not true then
    delete from public.reading_list_stories as entries
    using public.stories
    where stories.id = entries.story_id and stories.slug = story_slug and entries.list_id = set_story_in_reading_list.list_id;
    update public.reading_lists set updated_at = now() where id = list_id;
    return jsonb_build_object('outcome', 'ok', 'in_list', false);
  end if;
  -- Step 3: a story the caller may read, with something published.
  select story.id into target_story_id from public.reader_visible_story(story_slug) as story;
  if target_story_id is null or not public.story_has_readable_chapter(target_story_id) then
    raise exception 'There is no such story.' using errcode = 'no_data_found';
  end if;
  -- Step 4: room in the list, unless the story is already in it. Only an account without
  -- Premium has a limit (V86; board E44).
  if not public.can_use_premium('library_unlimited')
     and not exists (select 1 from public.reading_list_stories as entries
                     where entries.list_id = set_story_in_reading_list.list_id and entries.story_id = target_story_id)
     and (select count(*) from public.reading_list_stories as entries
          where entries.list_id = set_story_in_reading_list.list_id) >= most_stories then
    raise exception 'A reading list holds at most % stories.', most_stories
      using errcode = 'check_violation', hint = 'too_many_stories';
  end if;
  -- Step 5: in, once; the list counts as changed, so it moves to the top of the Library's rows.
  insert into public.reading_list_stories (list_id, user_id, story_id)
  values (list_id, caller_id, target_story_id)
  on conflict on constraint reading_list_stories_once_per_list do nothing;
  update public.reading_lists set updated_at = now() where id = list_id;
  return jsonb_build_object('outcome', 'ok', 'in_list', true);
end;
$$;

comment on function public.set_story_in_reading_list(uuid, text, boolean) is
  'Puts a story in one of the caller''s reading lists (bookshelves) or takes it out; the free plan''s limit applies only without Premium (GAPS-6; V86).';

/* ---------- 4. A bookshelf's covers ---------- */

/**
 * reading_list_json: a bookshelf (reading list) with its owner, its count and its latest covers,
 * as this caller may see them (GAPS-6; CALM-4). V86: a bookshelf has no fixed number of places
 * any more, so it draws its latest 20 covers, the most one shelf of stories shows (CLAUDE.md rule
 * 20); its count says how many there are and its page lists every entry.
 * Inputs: the reading list row. Returns: the list as jsonb (id, name, is_public, is_own, owner,
 * story_count, covers). Who calls it: my_reading_lists(), reading_list_page() and
 * profile_bookshelves().
 */
create or replace function public.reading_list_json(target public.reading_lists)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with listed as (
    select shown.id, entries.created_at as added_at
    from public.listed_stories('reading_list', target.id::text, null, null, null) as shown
    join public.reading_list_stories as entries
      on entries.list_id = target.id and entries.story_id = shown.id
  )
  select jsonb_build_object(
    'id', target.id,
    'name', target.name,
    'is_public', target.is_public,
    'is_own', target.user_id = (select auth.uid()),
    'owner', (select jsonb_build_object('handle', profiles.handle, 'pen_name', profiles.pen_name)
              from public.profiles where profiles.id = target.user_id),
    'story_count', (select count(*) from listed),
    -- The latest 20: one shelf of stories shows at most 20 (CLAUDE.md rule 20).
    'covers', (select coalesce(jsonb_agg(public.story_card_json(latest.id) order by latest.added_at desc), '[]'::jsonb)
               from (select listed.id, listed.added_at from listed
                     order by listed.added_at desc
                     limit 20) as latest));
$$;

comment on function public.reading_list_json(public.reading_lists) is
  'Internal: a bookshelf (reading list) with its owner, its count and its latest 20 covers, as this caller may see them (GAPS-6; CALM-4; V86).';

/* ---------- 5. The settings, as the free plan's limits ---------- */

update public.settings
set description = 'The most bookshelves (reading lists) one member keeps on the free plan, once premium closes; Premium has no limit (CALM-4; V86).'
where key = 'reading_lists_max';

update public.settings
set description = 'The most books one bookshelf (reading list) holds on the free plan, once premium closes; Premium has no limit (CALM-4; V86).'
where key = 'reading_list_stories_max';
