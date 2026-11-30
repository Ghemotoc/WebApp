/*
 * PREMIUM-2a, part 2 of 2: a writer's series of books (story PREMIUM-2, "Series with one shared
 * Atlas"; Robert, 30 Nov 2026; boards E39 Make a series, E40 Series Atlas, B20 the reader's series
 * page; spec https://claude.ai/artifact/T7RShs71Zb2YecrjZaPXVo).
 *
 * What this part builds (the shared Atlas items, joining with merge and the reader Atlas labels
 * come in PREMIUM-2b to 2d):
 * - story_series: a writer's series, a name of up to 120 characters and an address of its own.
 * - story_series_stories: the writer's own stories in it, in order; a story is in one series at
 *   most.
 * - The writer's functions: my_series(), series_suggestions() (old plans' series_name, read once to
 *   suggest a series), create_series(), rename_series(), move_series_book(), add_series_story(),
 *   remove_series_story(), set_series_on_reader_page(), delete_series() and series_atlas().
 * - The reader's functions: public_series() (the series page, a book above the reader's age left
 *   out entirely) and story_series_line() ("Book 2 of …" on a story page).
 * - Reporting: story_series is reportable (CLAUDE.md rule 6), and both tables are in Download my
 *   data and in Delete my account.
 *
 * Premium (PREMIUM-1): making a series and adding a book use can_use_premium('atlas_series'),
 * which is open to every writer while premium_open_to_all is on. After a downgrade a series stays
 * and reads as before; only making one or adding a book stops (spec, PREMIUM-2).
 *
 * Who calls it: src/features/series/api/series.ts. What it calls: can_use_premium(),
 * plan_story_readable(), is_moderated_away(), is_blocked_with().
 */

-- ---------------------------------------------------------------------------------------------
-- 1. The tables
-- ---------------------------------------------------------------------------------------------

create table public.story_series (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id),
  name text not null check (char_length(name) between 1 and 120 and name = btrim(name)),
  slug text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  -- Series settings (board E40): the writer may keep the series page off for readers.
  shows_on_reader_page boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.story_series is
  'kind: user_content; reportable: story_series. A writer''s series of their own stories, sharing one Atlas (PREMIUM-2).';

create index story_series_user_id on public.story_series (user_id);
create trigger story_series_set_updated_at
  before update on public.story_series
  for each row execute function public.set_updated_at();
create trigger story_series_refuse_user_id_change
  before update of user_id on public.story_series
  for each row execute function public.refuse_user_id_change();

alter table public.story_series enable row level security;

-- Allows: the writer, reading their own series (also for Download my data). Why: it is their own
-- work. Readers read a series only through public_series(), which leaves out what they may not see.
create policy story_series_select_own on public.story_series
  for select to authenticated
  using (user_id = (select auth.uid()));

-- Allows: our moderation team. Why: a series' name is shown to readers and can be reported, so a
-- moderator must be able to read it to decide (CLAUDE.md rule 6).
create policy story_series_select_moderators on public.story_series
  for select to authenticated
  using (public.staff_may('moderation', 'view'));

grant select on public.story_series to authenticated;

create table public.story_series_stories (
  series_id uuid not null references public.story_series (id) on delete cascade,
  -- One series at most per story (spec, PREMIUM-2).
  story_id uuid not null unique references public.stories (id) on delete cascade,
  user_id uuid not null references public.profiles (id),
  position integer not null check (position >= 1),
  created_at timestamptz not null default now(),
  primary key (series_id, story_id)
);

comment on table public.story_series_stories is
  'kind: user_action. Which of the writer''s stories are in a series, and in what order (PREMIUM-2).';

create index story_series_stories_user_id on public.story_series_stories (user_id);

alter table public.story_series_stories enable row level security;

-- Allows: the writer, reading the books of their own series (also for Download my data). Why: it
-- is their own choice. Readers see the order only through public_series().
create policy story_series_stories_select_own on public.story_series_stories
  for select to authenticated
  using (user_id = (select auth.uid()));

grant select on public.story_series_stories to authenticated;

-- ---------------------------------------------------------------------------------------------
-- 2. Small helpers
-- ---------------------------------------------------------------------------------------------

/*
 * series_slug_for(name): the first free address for a new series ("the-salt-mine-books",
 * "the-salt-mine-books-2"), like space_slug_for() does for spaces.
 * Input: the series' name. Returns: a free slug. Fits in: create_series().
 */
create function public.series_slug_for(name text)
returns text
language plpgsql
stable
set search_path = ''
as $$
declare
  base text := left(btrim(regexp_replace(public.name_slug(name), '[^a-z0-9]+', '-', 'g'), '-'), 60);
  candidate text;
  attempt integer := 1;
begin
  -- Step 1: a name of only marks or one letter still gets an address.
  base := btrim(base, '-');
  if char_length(base) < 2 then
    base := 'series';
  end if;
  -- Step 2: the first free one.
  candidate := base;
  while exists (select 1 from public.story_series where story_series.slug = candidate) loop
    attempt := attempt + 1;
    candidate := base || '-' || attempt;
  end loop;
  return candidate;
end;
$$;

comment on function public.series_slug_for(text) is
  'The first free address for a new series (PREMIUM-2a). Called by create_series().';

revoke execute on function public.series_slug_for(text) from public, anon, authenticated;

/*
 * my_series_id(series_slug): the signed-in writer's own series with that address, or null.
 * Fits in: every writer function below.
 */
create function public.my_series_id(series_slug text)
returns uuid
language sql
stable
set search_path = ''
as $$
  select story_series.id from public.story_series
  where story_series.slug = series_slug and story_series.user_id = (select auth.uid());
$$;

comment on function public.my_series_id(text) is
  'The signed-in writer''s own series with this address, or null (PREMIUM-2a).';

revoke execute on function public.my_series_id(text) from public, anon;

/*
 * require_series_premium(): refuses when the writer can't use series (PREMIUM-1's one check).
 * Raises insufficient_privilege with the hint 'premium', which the screen turns into the Premium
 * note (board E44). Fits in: create_series(), add_series_story().
 */
create function public.require_series_premium()
returns void
language plpgsql
stable
set search_path = ''
as $$
begin
  if not public.can_use_premium('atlas_series') then
    raise exception 'Series are part of premium.' using errcode = 'insufficient_privilege', hint = 'premium';
  end if;
end;
$$;

comment on function public.require_series_premium() is
  'Refuses with hint premium when the writer can''t use series (PREMIUM-1, PREMIUM-2a).';

revoke execute on function public.require_series_premium() from public, anon, authenticated;

/*
 * require_free_story(target_story_id): refuses a story that isn't the writer's own live story, or
 * that is already in a series (spec: one series at most, only own stories).
 * Fits in: create_series(), add_series_story().
 */
create function public.require_free_story(target_story_id uuid)
returns void
language plpgsql
stable
set search_path = ''
as $$
begin
  if not exists (select 1 from public.stories
                 where stories.id = target_story_id and stories.user_id = (select auth.uid())
                   and stories.deleted_at is null) then
    raise exception 'Only your own stories can be in your series.' using errcode = 'insufficient_privilege';
  end if;
  if exists (select 1 from public.story_series_stories where story_series_stories.story_id = target_story_id) then
    raise exception 'A story can be in one series.' using errcode = 'check_violation', hint = 'in_another_series';
  end if;
end;
$$;

comment on function public.require_free_story(uuid) is
  'Refuses a story that is not the writer''s own, or is already in a series (PREMIUM-2a).';

revoke execute on function public.require_free_story(uuid) from public, anon, authenticated;

/*
 * clean_series_name(wanted): the name trimmed, refused when empty or over 120 characters.
 * Fits in: create_series(), rename_series().
 */
create function public.clean_series_name(wanted text)
returns text
language plpgsql
immutable
set search_path = ''
as $$
declare
  cleaned text := btrim(coalesce(wanted, ''));
begin
  if cleaned = '' then
    raise exception 'Give the series a name.' using errcode = 'check_violation', hint = 'name_required';
  end if;
  if char_length(cleaned) > 120 then
    raise exception 'A series name has up to 120 characters.' using errcode = 'check_violation', hint = 'name_too_long';
  end if;
  return cleaned;
end;
$$;

comment on function public.clean_series_name(text) is
  'A series name trimmed, refused when empty or over 120 characters (PREMIUM-2a).';

revoke execute on function public.clean_series_name(text) from public, anon, authenticated;

/*
 * renumber_series(target_series_id): positions 1, 2, 3… in the current order, so a book leaving
 * never leaves a gap. Fits in: remove_series_story(), move_series_book().
 */
create function public.renumber_series(target_series_id uuid)
returns void
language sql
set search_path = ''
as $$
  update public.story_series_stories as books
  set position = ordered.new_position
  from (
    select story_id, row_number() over (order by position, created_at)::integer as new_position
    from public.story_series_stories where series_id = target_series_id
  ) as ordered
  where books.series_id = target_series_id and books.story_id = ordered.story_id
    and books.position <> ordered.new_position;
$$;

comment on function public.renumber_series(uuid) is
  'Numbers a series'' books 1, 2, 3… in their order (PREMIUM-2a).';

revoke execute on function public.renumber_series(uuid) from public, anon, authenticated;

-- ---------------------------------------------------------------------------------------------
-- 3. The writer's functions
-- ---------------------------------------------------------------------------------------------

/*
 * my_series(): the signed-in writer's series, each with its books in order (the Atlas list, the
 * story switcher and E39's "already in another series").
 * Returns: jsonb array of {id, slug, name, showsOnReaderPage, books: [{storyId, slug, title,
 * position}]}. Raises: insufficient_privilege when signed out.
 */
create function public.my_series()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Step 1: a signed-in writer.
  if (select auth.uid()) is null then
    raise exception 'Sign in to see your series.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: every series of theirs, the books in order (deleted stories left out).
  return coalesce((
    select jsonb_agg(jsonb_build_object(
        'id', series.id, 'slug', series.slug, 'name', series.name,
        'showsOnReaderPage', series.shows_on_reader_page,
        'books', coalesce((
          select jsonb_agg(jsonb_build_object('storyId', stories.id, 'slug', stories.slug,
              'title', stories.title, 'position', books.position) order by books.position)
          from public.story_series_stories as books
          join public.stories on stories.id = books.story_id and stories.deleted_at is null
          where books.series_id = series.id), '[]'::jsonb))
      order by lower(series.name))
    from public.story_series as series
    where series.user_id = (select auth.uid())), '[]'::jsonb);
end;
$$;

comment on function public.my_series() is
  'The signed-in writer''s series with their books in order (PREMIUM-2a; boards E39, E40).';

revoke execute on function public.my_series() from public, anon;
grant execute on function public.my_series() to authenticated;

/*
 * series_suggestions(): the old plans' "Series" field (story_plans.series_name), read to suggest a
 * series: each name two or more of the writer's free stories share (spec: "Old
 * story_plans.series_name read once to suggest a series"; board E39). Nothing is made.
 * Returns: jsonb array of {name, storyIds}. Raises: insufficient_privilege when signed out.
 */
create function public.series_suggestions()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    raise exception 'Sign in to see your series.' using errcode = 'insufficient_privilege';
  end if;
  -- One suggestion per name (compared without case or spaces around it), for stories not yet in a
  -- series; the name is the one the most recently edited plan wrote.
  return coalesce((
    select jsonb_agg(jsonb_build_object('name', grouped.name, 'storyIds', grouped.story_ids)
      order by grouped.name)
    from (
      select (array_agg(btrim(plans.series_name) order by plans.updated_at desc))[1] as name,
        array_agg(plans.story_id order by stories.created_at) as story_ids
      from public.story_plans as plans
      join public.stories on stories.id = plans.story_id and stories.deleted_at is null
      where plans.user_id = (select auth.uid()) and btrim(plans.series_name) <> ''
        and not exists (select 1 from public.story_series_stories as books where books.story_id = plans.story_id)
      group by lower(btrim(plans.series_name))
      having count(*) >= 2
    ) as grouped), '[]'::jsonb);
end;
$$;

comment on function public.series_suggestions() is
  'Series names two or more of the writer''s plans already share, to suggest a series (PREMIUM-2a).';

revoke execute on function public.series_suggestions() from public, anon;
grant execute on function public.series_suggestions() to authenticated;

/*
 * create_series(series_name, story_ids): makes a series of the writer's own stories, in the order
 * given (board E39's Next).
 * Inputs: a name (1 to 120 characters) and one or more story IDs in order.
 * Returns: the new series' address. Raises: insufficient_privilege (signed out, not premium with
 * hint premium, or someone else's story); check_violation (no name, too long, no story, or a story
 * already in a series, with hints name_required, name_too_long, no_books, in_another_series).
 */
create function public.create_series(series_name text, story_ids uuid[])
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  cleaned text;
  new_series_id uuid;
  new_slug text;
  story_index integer;
begin
  -- Step 1: a signed-in writer who can use series (PREMIUM-1).
  if (select auth.uid()) is null then
    raise exception 'Sign in to make a series.' using errcode = 'insufficient_privilege';
  end if;
  perform public.require_series_premium();
  -- Step 2: a name and at least one book, each the writer's own and in no other series.
  cleaned := public.clean_series_name(series_name);
  if coalesce(cardinality(story_ids), 0) = 0 then
    raise exception 'Choose a story for the series.' using errcode = 'check_violation', hint = 'no_books';
  end if;
  -- Step 3: the series, then its books in the order given.
  new_slug := public.series_slug_for(cleaned);
  insert into public.story_series (user_id, name, slug)
  values ((select auth.uid()), cleaned, new_slug)
  returning id into new_series_id;
  for story_index in 1 .. cardinality(story_ids) loop
    perform public.require_free_story(story_ids[story_index]);
    insert into public.story_series_stories (series_id, story_id, user_id, position)
    values (new_series_id, story_ids[story_index], (select auth.uid()), story_index);
  end loop;
  return new_slug;
end;
$$;

comment on function public.create_series(text, uuid[]) is
  'Makes a series of the writer''s own stories in order; premium atlas_series (PREMIUM-2a, board E39).';

revoke execute on function public.create_series(text, uuid[]) from public, anon;
grant execute on function public.create_series(text, uuid[]) to authenticated;

/*
 * rename_series(series_slug, new_name): renames the writer's own series (Series settings, E40).
 * The address stays, so shared links keep working. Allowed after a downgrade too.
 * Raises: check_violation (no such series, or the name rules of create_series()).
 */
create function public.rename_series(series_slug text, new_name text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_series_id uuid := public.my_series_id(series_slug);
begin
  if target_series_id is null then
    raise exception 'There is no such series.' using errcode = 'check_violation', hint = 'not_found';
  end if;
  update public.story_series set name = public.clean_series_name(new_name) where id = target_series_id;
end;
$$;

comment on function public.rename_series(text, text) is
  'Renames the writer''s own series; its address stays (PREMIUM-2a, board E40).';

revoke execute on function public.rename_series(text, text) from public, anon;
grant execute on function public.rename_series(text, text) to authenticated;

/*
 * move_series_book(series_slug, target_story_id, direction): Earlier or Later on a book (board
 * E40); it swaps places with its neighbour, which changes the order readers see.
 * Inputs: 'earlier' or 'later'. Returns nothing; at either end nothing changes.
 * Raises: check_violation (no such series or book, or another direction).
 */
create function public.move_series_book(series_slug text, target_story_id uuid, direction text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_series_id uuid := public.my_series_id(series_slug);
  current_position integer;
  neighbour_story_id uuid;
begin
  -- Step 1: the writer's own series and a book in it.
  if target_series_id is null or direction not in ('earlier', 'later') then
    raise exception 'There is no such series.' using errcode = 'check_violation', hint = 'not_found';
  end if;
  perform public.renumber_series(target_series_id);
  select position into current_position from public.story_series_stories
  where series_id = target_series_id and story_id = target_story_id;
  if current_position is null then
    raise exception 'That story is not in this series.' using errcode = 'check_violation', hint = 'not_found';
  end if;
  -- Step 2: the neighbour on that side, if there is one, swaps places with it.
  select story_id into neighbour_story_id from public.story_series_stories
  where series_id = target_series_id
    and position = current_position + case when direction = 'earlier' then -1 else 1 end;
  if neighbour_story_id is null then
    return;
  end if;
  update public.story_series_stories
  set position = case when story_id = target_story_id
                      then current_position + case when direction = 'earlier' then -1 else 1 end
                      else current_position end
  where series_id = target_series_id and story_id in (target_story_id, neighbour_story_id);
end;
$$;

comment on function public.move_series_book(text, uuid, text) is
  'Moves a book one place earlier or later in the writer''s series (PREMIUM-2a, board E40).';

revoke execute on function public.move_series_book(text, uuid, text) from public, anon;
grant execute on function public.move_series_book(text, uuid, text) to authenticated;

/*
 * add_series_story(series_slug, target_story_id): Add a story on the series Atlas (board E40); the
 * book joins at the end. Premium atlas_series: after a downgrade this stops.
 * Raises: as create_series(), plus check_violation not_found for an unknown series.
 */
create function public.add_series_story(series_slug text, target_story_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_series_id uuid := public.my_series_id(series_slug);
begin
  if target_series_id is null then
    raise exception 'There is no such series.' using errcode = 'check_violation', hint = 'not_found';
  end if;
  perform public.require_series_premium();
  perform public.require_free_story(target_story_id);
  insert into public.story_series_stories (series_id, story_id, user_id, position)
  values (target_series_id, target_story_id, (select auth.uid()),
          coalesce((select max(position) from public.story_series_stories where series_id = target_series_id), 0) + 1);
end;
$$;

comment on function public.add_series_story(text, uuid) is
  'Adds one of the writer''s stories at the end of their series; premium atlas_series (PREMIUM-2a).';

revoke execute on function public.add_series_story(text, uuid) from public, anon;
grant execute on function public.add_series_story(text, uuid) to authenticated;

/*
 * remove_series_story(series_slug, target_story_id): a book leaves the series (Series settings,
 * E40). The story and its own Atlas are untouched; the others close the gap. Allowed after a
 * downgrade. (PREMIUM-2b adds the copies of shared items the book used.)
 * Raises: check_violation not_found.
 */
create function public.remove_series_story(series_slug text, target_story_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_series_id uuid := public.my_series_id(series_slug);
begin
  if target_series_id is null then
    raise exception 'There is no such series.' using errcode = 'check_violation', hint = 'not_found';
  end if;
  delete from public.story_series_stories where series_id = target_series_id and story_id = target_story_id;
  if not found then
    raise exception 'That story is not in this series.' using errcode = 'check_violation', hint = 'not_found';
  end if;
  perform public.renumber_series(target_series_id);
end;
$$;

comment on function public.remove_series_story(text, uuid) is
  'A book leaves the writer''s series; the story itself is untouched (PREMIUM-2a, board E40).';

revoke execute on function public.remove_series_story(text, uuid) from public, anon;
grant execute on function public.remove_series_story(text, uuid) to authenticated;

/*
 * set_series_on_reader_page(series_slug, is_shown): Series settings' "Show on the reader page"
 * (board E40). Off: public_series() answers not_found and no story page names the series.
 * Raises: check_violation not_found.
 */
create function public.set_series_on_reader_page(series_slug text, is_shown boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_series_id uuid := public.my_series_id(series_slug);
begin
  if target_series_id is null then
    raise exception 'There is no such series.' using errcode = 'check_violation', hint = 'not_found';
  end if;
  update public.story_series set shows_on_reader_page = coalesce(is_shown, true) where id = target_series_id;
end;
$$;

comment on function public.set_series_on_reader_page(text, boolean) is
  'Shows or hides the writer''s series page for readers (PREMIUM-2a, board E40).';

revoke execute on function public.set_series_on_reader_page(text, boolean) from public, anon;
grant execute on function public.set_series_on_reader_page(text, boolean) to authenticated;

/*
 * delete_series(series_slug): deletes the writer's series. Its books stay, each a story of its own
 * again (board E40: "books and items are kept").
 * Raises: check_violation not_found.
 */
create function public.delete_series(series_slug text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_series_id uuid := public.my_series_id(series_slug);
begin
  if target_series_id is null then
    raise exception 'There is no such series.' using errcode = 'check_violation', hint = 'not_found';
  end if;
  -- The books' rows go with the series (on delete cascade); the stories are untouched.
  delete from public.story_series where id = target_series_id;
end;
$$;

comment on function public.delete_series(text) is
  'Deletes the writer''s series; every book stays as a story of its own (PREMIUM-2a, board E40).';

revoke execute on function public.delete_series(text) from public, anon;
grant execute on function public.delete_series(text) to authenticated;

/*
 * series_atlas(series_slug): the series Atlas home for its writer (board E40): the series and its
 * books in order, each with its state, chapters and rating.
 * Returns: jsonb {outcome: ok, series: {...}, books: [...]} or {outcome: not_found}.
 * Raises: insufficient_privilege when signed out.
 */
create function public.series_atlas(series_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  target_series_id uuid;
begin
  -- Step 1: a signed-in writer and their own series.
  if (select auth.uid()) is null then
    raise exception 'Sign in to see your series.' using errcode = 'insufficient_privilege';
  end if;
  target_series_id := public.my_series_id(series_slug);
  if target_series_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: the series and its books, in order.
  return (select jsonb_build_object(
    'outcome', 'ok',
    'series', jsonb_build_object('id', series.id, 'slug', series.slug, 'name', series.name,
      'showsOnReaderPage', series.shows_on_reader_page),
    'books', coalesce((
      select jsonb_agg(jsonb_build_object(
          'storyId', stories.id, 'slug', stories.slug, 'title', stories.title,
          'position', books.position, 'completionStatus', stories.completion_status,
          'rating', stories.rating,
          'chapterCount', (select count(*) from public.chapters
                           where chapters.story_id = stories.id and chapters.deleted_at is null
                             and chapters.translation_of_chapter_id is null))
        order by books.position)
      from public.story_series_stories as books
      join public.stories on stories.id = books.story_id and stories.deleted_at is null
      where books.series_id = series.id), '[]'::jsonb))
    from public.story_series as series where series.id = target_series_id);
end;
$$;

comment on function public.series_atlas(text) is
  'The writer''s series Atlas home: the series and its books in order (PREMIUM-2a, board E40).';

revoke execute on function public.series_atlas(text) from public, anon;
grant execute on function public.series_atlas(text) to authenticated;

-- ---------------------------------------------------------------------------------------------
-- 4. The reader's functions
-- ---------------------------------------------------------------------------------------------

/*
 * series_listed_book(target_story_id): whether this reader may see a book listed on a series page.
 * A book above the reader's age, private or unlisted, moderated away or by a blocked writer is left
 * out entirely (board B20: "a reader of 15 never sees a 16+ book here").
 * Fits in: public_series(), story_series_line().
 */
create function public.series_listed_book(target_story_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.plan_story_readable(target_story_id)
    and exists (select 1 from public.stories
                where stories.id = target_story_id and stories.visibility = 'public');
$$;

comment on function public.series_listed_book(uuid) is
  'Whether this reader may see a book listed on a series page: readable, public, allowed for their age (PREMIUM-2a).';

revoke execute on function public.series_listed_book(uuid) from public, anon, authenticated;

/*
 * public_series(series_slug): the reader's series page (board B20): the series' name, its writer
 * (handle and pen name, never the user ID), and the books this reader may see, in order, with
 * their totals. A series its writer keeps off the reader page, one our moderators hid, one by a
 * blocked writer or one with no book this reader may see answers not_found.
 * Returns: jsonb {outcome: ok, series, writer, books, totals} or {outcome: not_found}.
 */
create function public.public_series(series_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  target public.story_series;
  listed_books jsonb;
begin
  -- Step 1: a series shown to readers, not hidden by moderators, not by someone blocked.
  select * into target from public.story_series where story_series.slug = series_slug;
  if target.id is null or not target.shows_on_reader_page
     or public.is_moderated_away('story_series', target.id)
     or public.is_blocked_with(target.user_id) then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: the books this reader may see, in the writer's order; the book number is its place in
  -- the whole series, so "Book 2" stays Book 2 even when Book 1 is left out for this reader.
  select coalesce(jsonb_agg(jsonb_build_object(
      'storyId', numbered.id, 'slug', numbered.slug, 'title', numbered.title,
      'bookNumber', numbered.book_number, 'blurb', numbered.blurb,
      'completionStatus', numbered.completion_status, 'rating', numbered.rating,
      'genreSlugs', numbered.genre_slugs, 'languageCode', numbered.language_code,
      -- The cover, shaped as the screens draw it (CALM-4: look and title font).
      'coverKind', numbered.cover_kind, 'coverStyle', numbered.cover_style,
      'titleFont', numbered.cover_title_font,
      'drawnCover', case when numbered.cover_kind = 'drawn' and numbered.cover_design is not null
                          and numbered.cover_background is not null and numbered.cover_accent is not null
                         then jsonb_build_object('design', numbered.cover_design,
                           'background', numbered.cover_background, 'accent', numbered.cover_accent) end,
      'chapterCount', (select count(*) from public.chapters
                       where chapters.story_id = numbered.id and chapters.status = 'published'
                         and chapters.deleted_at is null and chapters.translation_of_chapter_id is null
                         and not public.is_moderated_away('chapter', chapters.id)))
      order by numbered.book_number), '[]'::jsonb)
    into listed_books
  from (
    select stories.*, row_number() over (order by books.position)::integer as book_number
    from public.story_series_stories as books
    join public.stories on stories.id = books.story_id and stories.deleted_at is null
    where books.series_id = target.id
  ) as numbered
  where public.series_listed_book(numbered.id);
  if jsonb_array_length(listed_books) = 0 then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 3: the page.
  return jsonb_build_object(
    'outcome', 'ok',
    'series', jsonb_build_object('id', target.id, 'slug', target.slug, 'name', target.name),
    'writer', (select jsonb_build_object('handle', profiles.handle, 'penName', profiles.pen_name)
               from public.profiles where profiles.id = target.user_id),
    'books', listed_books,
    'isMine', target.user_id = (select auth.uid()));
end;
$$;

comment on function public.public_series(text) is
  'The reader''s series page: the books this reader may see, in order (PREMIUM-2a, board B20).';

revoke execute on function public.public_series(text) from public;
grant execute on function public.public_series(text) to anon, authenticated;

/*
 * story_series_line(story_slug): "Book 2 of The Salt Mine books" on a story page (board B20), or
 * null when the story is in no series this reader may see.
 * Returns: jsonb {seriesSlug, seriesName, bookNumber} or null.
 */
create function public.story_series_line(story_slug text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('seriesSlug', series.slug, 'seriesName', series.name,
      'bookNumber', (select count(*) from public.story_series_stories as earlier
                     join public.stories as earlier_stories
                       on earlier_stories.id = earlier.story_id and earlier_stories.deleted_at is null
                     where earlier.series_id = series.id and earlier.position <= books.position))
  from public.stories
  join public.story_series_stories as books on books.story_id = stories.id
  join public.story_series as series on series.id = books.series_id
  where stories.slug = story_slug and stories.deleted_at is null
    and series.shows_on_reader_page
    and not public.is_moderated_away('story_series', series.id)
    and public.series_listed_book(stories.id);
$$;

comment on function public.story_series_line(text) is
  '"Book 2 of …" for a story page, when the story is in a series this reader may see (PREMIUM-2a).';

revoke execute on function public.story_series_line(text) from public;
grant execute on function public.story_series_line(text) to anon, authenticated;

-- ---------------------------------------------------------------------------------------------
-- 5. Registered everywhere a user-content table must be: reporting (CLAUDE.md rule 6; the
--    branches below are the only change to these functions), Download my data and Delete my
--    account (S1-E13-02, S1-E13-03).
-- ---------------------------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.reportable_item_owner(item_type reportable_type, item_reference text)
 RETURNS TABLE(item_id uuid, owner_user_id uuid)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  is_row_id boolean := item_reference ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';
begin
  case item_type
    when 'profile' then
      return query
        select profiles.id, profiles.id from public.profiles
        where profiles.handle_skeleton = public.username_skeleton(btrim(item_reference, ' @'))
          and profiles.deleted_at is null;
    -- A story or a chapter by its row ID, and only once readers can see it: published and not
    -- deleted, so a draft's existence never leaks.
    when 'story' then
      return query
        select stories.id, stories.user_id from public.stories
        where is_row_id and stories.id = item_reference::uuid
          and stories.first_published_at is not null
          and stories.deleted_at is null;
    when 'chapter' then
      return query
        select chapters.id, chapters.user_id from public.chapters
        join public.stories on stories.id = chapters.story_id
        where is_row_id and chapters.id = item_reference::uuid
          and chapters.status = 'published'
          and chapters.deleted_at is null
          and stories.deleted_at is null;
    when 'comment' then
      return query
        select comments.id, comments.user_id from public.comments
        join public.chapters on chapters.id = comments.chapter_id
        join public.stories on stories.id = chapters.story_id
        where is_row_id and comments.id = item_reference::uuid
          and comments.deleted_at is null
          and chapters.deleted_at is null
          and stories.deleted_at is null;
    when 'picture' then
      return query
        select picture_checks.id, picture_checks.user_id from public.picture_checks
        where is_row_id and picture_checks.id = item_reference::uuid
          and picture_checks.status in ('passed', 'approved')
          and picture_checks.deleted_at is null;
    when 'embed' then
      return query
        select chapter_embeds.id, chapter_embeds.user_id from public.chapter_embeds
        join public.chapters on chapters.id = chapter_embeds.chapter_id
        join public.stories on stories.id = chapters.story_id
        where is_row_id and chapter_embeds.id = item_reference::uuid
          and chapter_embeds.deleted_at is null
          and chapters.status = 'published'
          and chapters.deleted_at is null
          and stories.deleted_at is null;
    -- A Story Atlas item only while readers can see it, so a private one never leaks (S1-E17-34).
    when 'atlas_item' then
      return query
        select item_reference::uuid, item.owner_user_id
        from public.plan_item_row(case when is_row_id then item_reference::uuid end) as item
        where public.plan_item_is_public(item_reference::uuid);
    -- A private message only for the two people in its chat, so its existence never leaks to
    -- anyone else (S1-E9-01). Deleted ones can't be reported.
    when 'message' then
      return query
        select messages.id, messages.user_id from public.messages
        join public.conversations on conversations.id = messages.conversation_id
        where is_row_id and messages.id = item_reference::uuid
          and messages.deleted_at is null
          and (select auth.uid()) in (conversations.user_id, conversations.recipient_user_id);
    -- A forum thread or post only while readers can see it: not deleted, in a live thread and
    -- forum, so a deleted one's existence never leaks (S1-E8-02).
    when 'forum_thread' then
      return query
        select forum_threads.id, forum_threads.user_id from public.forum_threads
        join public.forums on forums.id = forum_threads.forum_id
        where is_row_id and forum_threads.id = item_reference::uuid
          and forum_threads.deleted_at is null and forums.deleted_at is null;
    when 'forum_post' then
      return query
        select forum_posts.id, forum_posts.user_id from public.forum_posts
        join public.forum_threads on forum_threads.id = forum_posts.thread_id
        join public.forums on forums.id = forum_threads.forum_id
        where is_row_id and forum_posts.id = item_reference::uuid
          and forum_posts.deleted_at is null and forum_threads.deleted_at is null
          and forums.deleted_at is null;
    -- A space only while the reporter may see that it exists, so a hidden under-16 space never
    -- leaks to an adult through the report form (S1-E8-06).
    when 'space' then
      return query
        select spaces.id, spaces.user_id from public.spaces
        where is_row_id and spaces.id = item_reference::uuid and public.space_card_visible(spaces);
    -- A note with a request to join only for the people who decide that space's requests, so a
    -- note never reaches anyone else through the report form (IDEA-20261102-9).
    when 'space_join_note' then
      return query
        select space_join_notes.id, space_join_notes.user_id from public.space_join_notes
        join public.spaces on spaces.id = space_join_notes.space_id
        where is_row_id and space_join_notes.id = item_reference::uuid
          and space_join_notes.deleted_at is null and spaces.deleted_at is null
          and public.space_may_act(spaces, 'members');
    -- A reading list only while the reporter may see it: someone else's public list, so a private
    -- list's existence never leaks through the report form (GAPS-6).
    when 'reading_list' then
      return query
        select reading_lists.id, reading_lists.user_id from public.reading_lists
        where is_row_id and reading_lists.id = item_reference::uuid
          and reading_lists.is_public and public.reading_list_is_visible(reading_lists);
    -- A note with class points only for the chapter's writer, the one person who reads it, so
    -- nobody else can reach a note, or learn who wrote it, through the report form (S1-E8-13).
    when 'class_point_note' then
      return query
        select gifts.id, gifts.user_id from public.class_point_gifts as gifts
        where is_row_id and gifts.id = item_reference::uuid
          and gifts.note is not null and gifts.removed_at is null
          and gifts.receiver_user_id = (select auth.uid());
    -- A teacher's private note only for the pupil it was written to (S1-E8-14).
    when 'class_teacher_note' then
      return query
        select marks.id, marks.user_id from public.class_teacher_points as marks
        where is_row_id and marks.id = item_reference::uuid
          and marks.note is not null
          and marks.pupil_user_id = (select auth.uid());
    -- A class competition (its name and criteria) for a member of that class, who can read it;
    -- its "owner" is the teacher who wrote it (S1-E8-15).
    when 'class_competition' then
      return query
        select competitions.id, competitions.user_id from public.class_competitions as competitions
        join public.spaces on spaces.id = competitions.space_id
        where is_row_id and competitions.id = item_reference::uuid
          and public.space_may_read(spaces);
    -- A series (its name) while this reporter may see its page: shown to readers, not hidden by
    -- moderators, with a book they may see (PREMIUM-2a); its owner is the writer.
    when 'story_series' then
      return query
        select series.id, series.user_id from public.story_series as series
        where is_row_id and series.id = item_reference::uuid
          and (public.public_series(series.slug) ->> 'outcome') = 'ok';
  end case;
  if not found then
    raise exception 'There is no such % to report.', item_type using errcode = 'check_violation';
  end if;
end;
$function$;

CREATE OR REPLACE FUNCTION public.reportable_item_summary(item_type reportable_type, item_id uuid)
 RETURNS text
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  summary text;
begin
  case item_type
    when 'profile' then
      select '@' || coalesce(profiles.handle, '…') into summary
      from public.profiles where profiles.id = item_id;
    when 'story' then
      select stories.title into summary from public.stories where stories.id = item_id;
    when 'chapter' then
      select format('Chapter %s of %s', chapters.position, stories.title) into summary
      from public.chapters join public.stories on stories.id = chapters.story_id
      where chapters.id = item_id;
    when 'comment' then
      select format('Comment on chapter %s of %s: %s', chapters.position, stories.title,
          case when char_length(comments.body) > 80 then left(comments.body, 80) || '…' else comments.body end)
        into summary
      from public.comments
      join public.chapters on chapters.id = comments.chapter_id
      join public.stories on stories.id = chapters.story_id
      where comments.id = item_id;
    when 'picture' then
      select case picture_checks.kind
          when 'cover' then format('Cover picture of %s', coalesce(stories.title, 'a story'))
          when 'avatar' then format('Profile picture of @%s', coalesce(profiles.handle, '…'))
          when 'chapter_picture' then format('Picture in chapter %s of %s',
            coalesce(chapters.position::text, '?'), coalesce(stories.title, 'a story'))
          else format('Picture (%s)', picture_checks.kind) end
        into summary
      from public.picture_checks
      left join public.stories on stories.id = picture_checks.story_id
      left join public.chapters on chapters.id = picture_checks.chapter_id
      left join public.profiles on profiles.id = picture_checks.user_id
      where picture_checks.id = item_id;
    when 'embed' then
      select format('%s from %s in chapter %s of %s',
          case when chapter_embeds.service in ('spotify', 'apple_music') then 'Music' else 'Video' end,
          case chapter_embeds.service when 'youtube' then 'YouTube' when 'vimeo' then 'Vimeo'
            when 'loom' then 'Loom' when 'spotify' then 'Spotify' else 'Apple Music' end,
          chapters.position, stories.title)
        into summary
      from public.chapter_embeds
      join public.chapters on chapters.id = chapter_embeds.chapter_id
      join public.stories on stories.id = chapters.story_id
      where chapter_embeds.id = item_id;
    when 'atlas_item' then
      select format('%s "%s" in the world of %s',
          case item.item_kind when 'character' then 'Character' when 'relationship' then 'Relationship between'
            when 'section' then 'World section' when 'entry' then 'World entry' else 'Timeline event' end,
          item.title, stories.title)
        into summary
      from public.plan_item_row(item_id) as item
      join public.stories on stories.id = item.story_id;
    when 'message' then
      select format('Private message from @%s: %s', coalesce(profiles.handle, '…'),
          case when char_length(messages.body) > 80 then left(messages.body, 80) || '…' else messages.body end)
        into summary
      from public.messages
      left join public.profiles on profiles.id = messages.user_id
      where messages.id = item_id;
    when 'forum_thread' then
      select format('Forum thread "%s"', forum_threads.title) into summary
      from public.forum_threads where forum_threads.id = item_id;
    when 'forum_post' then
      select format('Post #%s in "%s": %s', forum_posts.post_number, forum_threads.title,
          case when char_length(forum_posts.body) > 80 then left(forum_posts.body, 80) || '…' else forum_posts.body end)
        into summary
      from public.forum_posts join public.forum_threads on forum_threads.id = forum_posts.thread_id
      where forum_posts.id = item_id;
    when 'space' then
      select format('Space "%s"', spaces.name) into summary from public.spaces where spaces.id = item_id;
    when 'space_join_note' then
      select format('Note asking to join "%s": %s', spaces.name,
          case when char_length(space_join_notes.note) > 80 then left(space_join_notes.note, 80) || '…' else space_join_notes.note end)
        into summary
      from public.space_join_notes join public.spaces on spaces.id = space_join_notes.space_id
      where space_join_notes.id = item_id;
    when 'reading_list' then
      select format('Reading list "%s"', reading_lists.name) into summary
      from public.reading_lists where reading_lists.id = item_id;
    when 'class_point_note' then
      select format('Note with class points on chapter %s of %s: %s', chapters.position, stories.title,
          case when char_length(gifts.note) > 80 then left(gifts.note, 80) || '…' else gifts.note end)
        into summary
      from public.class_point_gifts as gifts
      join public.chapters on chapters.id = gifts.chapter_id
      join public.stories on stories.id = chapters.story_id
      where gifts.id = item_id;
    when 'class_teacher_note' then
      select format('Teacher''s note in the class "%s": %s', spaces.name,
          case when char_length(marks.note) > 80 then left(marks.note, 80) || '…' else marks.note end)
        into summary
      from public.class_teacher_points as marks
      join public.spaces on spaces.id = marks.space_id
      where marks.id = item_id;
    when 'class_competition' then
      select format('Class competition "%s" in the class "%s"', competitions.name, spaces.name)
        into summary
      from public.class_competitions as competitions
      join public.spaces on spaces.id = competitions.space_id
      where competitions.id = item_id;
    when 'story_series' then
      select format('Series "%s"', series.name) into summary
      from public.story_series as series
      where series.id = item_id;
  end case;
  return coalesce(summary, '(gone)');
end;
$function$;

CREATE OR REPLACE FUNCTION public.data_export_tables()
 RETURNS TABLE(table_name text, is_included boolean, why_left_out text)
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  values
    ('account_deletions', true, null),
    ('account_last_used', true, null),
    ('age_check_attempts', true, null),
    ('age_check_sessions', false, 'a short-lived link to a Yoti session, deleted once the result is stored; the result is in the account part'),
    ('appeals', true, null),
    ('blocks', true, null),
    ('canva_connections', false, 'holds the keys to the person''s own Canva account, which must never leave the server'),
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
    ('follows_stories', true, null),
    ('follows_users', true, null),
    ('forum_post_revisions', true, null),
    ('forum_posts', true, null),
    ('forum_read_marks', true, null),
    ('forum_post_votes', true, null),
    ('forum_thread_follows', true, null),
    ('forum_thread_reads', true, null),
    ('forum_threads', true, null),
    ('home_comment_picks', true, null),
    ('identity_link_requests', false, 'a ten-minute step while connecting a way to log in; the ways to log in are in the account part'),
    ('invites', true, null),
    ('landing_page_reminders', true, null),
    ('learning_path_progress', true, null),
    ('library_entries', true, null),
    ('live_session_reminders', true, null),
    ('manual_age_checks', true, null),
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
    ('story_tags', true, null),
    ('teacher_checks', true, null),
    ('topic_follows', true, null),
    ('username_approvals', false, 'a moderator''s note that a name was refused by mistake; the name itself is in the profile'),
    ('waitlist_entries', true, null),
    ('writer_spotlights', true, null),
    ('writing_days', true, null),
    ('writer_ranks', false, 'worked out from the person''s published chapters, which are in the export; the rank itself shows on the profile');
$function$;

CREATE OR REPLACE FUNCTION public.account_deletion_rules()
 RETURNS TABLE(table_name text, action text, step integer, why text)
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  values
    ('account_deletions', 'kept', 0, 'the record that the account was deleted, with no personal data in it'),
    ('account_last_used', 'delete', 1, null),
    ('age_check_attempts', 'delete', 1, null),
    ('age_check_sessions', 'delete', 1, null),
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
    ('follows_stories', 'delete', 1, null),
    ('follows_users', 'own_step', 0, 'deleted both ways: whom the person followed and who followed them'),
    ('forum_post_revisions', 'own_step', 0, 'deleted with the account''s posts, unless a case holds the post'),
    ('forum_posts', 'own_step', 0, 'words erased unless under an open case; the post keeps its number as a "Post deleted" marker so the thread''s numbering stays'),
    ('forum_read_marks', 'delete', 1, null),
    ('forum_post_votes', 'delete', 1, null),
    ('forum_thread_follows', 'delete', 1, null),
    ('forum_thread_reads', 'delete', 1, null),
    ('forum_threads', 'own_step', 0, 'deleted when nobody else posted in it; otherwise kept for the other people''s replies, its starter shown as a deleted account'),
    ('home_comment_picks', 'delete', 1, null),
    ('identity_link_requests', 'delete', 1, null),
    ('invites', 'kept', 0, 'invites staff made; purged 90 days after they expire (docs/retention.md)'),
    ('landing_page_reminders', 'delete', 1, null),
    ('learning_path_progress', 'delete', 1, null),
    ('library_entries', 'delete', 1, null),
    ('live_session_reminders', 'delete', 1, null),
    ('manual_age_checks', 'delete', 1, null),
    ('member_last_active', 'delete', 1, null),
    ('messages', 'own_step', 0, 'the person''s own messages are deleted, unless reported and still held (S1-E9-02)'),
    ('moderator_mail_messages', 'kept', 0, 'a moderation record, purged a year after the thread was last updated (docs/retention.md)'),
    ('moderator_mail_threads', 'kept', 0, 'a moderation record, purged a year after it was last updated (docs/retention.md)'),
    ('notification_email_settings', 'delete', 1, null),
    ('notifications', 'delete', 1, null),
    ('parental_consents', 'delete', 1, null),
    ('picture_checks', 'own_step', 0, 'deleted unless a case or an authority''s order keeps the picture'),
    ('quote_cards', 'delete', 1, null),
    ('rate_limit_events', 'delete', 1, null),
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
    ('story_tags', 'own_step', 0, 'deleted with their story, unless the story is kept for a case'),
    ('teacher_checks', 'delete', 1, null),
    ('topic_follows', 'delete', 1, null),
    ('username_approvals', 'delete', 1, null),
    ('waitlist_entries', 'delete', 1, null),
    ('writer_ranks', 'delete', 1, null),
    ('writer_spotlights', 'delete', 1, null),
    ('writing_days', 'delete', 1, null);
$function$;
