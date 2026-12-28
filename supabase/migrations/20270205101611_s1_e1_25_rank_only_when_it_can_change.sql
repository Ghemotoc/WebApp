-- s1_e1_25_rank_only_when_it_can_change: a writer's rank is worked out again only when it can change.
--
-- Story: S1-E1-25. Who calls it: the triggers on public.chapters and public.stories.
-- Why: refresh_writer_rank() counts every published chapter the writer has. For a member that is a
--   handful of rows, for the classics account it is the whole library. Two moments counted for nothing:
--   1. Erasing a chapter that no reader could see: one that was deleted before, a draft, or one that goes
--      with its deleted story. The nightly cleaning (purge_deleted_stories(), purge_deleted_chapters())
--      erases such chapters only, and it counted once for each of them.
--   2. Removing a classic with the loader, which works the rank out itself, once, at the end of each part.
--      Its switch (S1-E11-16) was read for chapters and not for stories.
-- What stays: a member's rank changes at once when a story or a live chapter is deleted or restored.
-- Personal data: none. Undo: put the two trigger functions back and drop writer_rank_refresh_is_skipped().

/**
 * writer_rank_refresh_is_skipped: true while the classics loader asked to work the rank out itself.
 *
 * Inputs: none; it reads classics.skip_writer_rank, which the loader sets for its own transaction.
 * Returns: true only when the switch is on and the session did not come through the API. Members and
 *   staff reach the database as "authenticator", so setting the switch from the app does nothing.
 * Errors: none. Internal: called by the two triggers below.
 */
create function public.writer_rank_refresh_is_skipped() returns boolean
language sql stable set search_path = ''
as $$
  select coalesce(current_setting('classics.skip_writer_rank', true), '') = 'on'
    and session_user not in ('authenticator', 'anon', 'authenticated', 'service_role');
$$;

revoke execute on function public.writer_rank_refresh_is_skipped() from public, anon, authenticated;
comment on function public.writer_rank_refresh_is_skipped() is
  'Internal: true while the classics loader works the writer''s rank out itself (classics.skip_writer_rank); never for a session from the API (S1-E11-16, S1-E1-25).';

/**
 * chapters_refresh_writer_rank: trigger on public.chapters that works the writer's rank out again when a
 * chapter is added, published, changed in length or deleted (S1-E8-09).
 *
 * Inputs: the changed chapter row (new, or old when the row is erased).
 * Returns: null (an AFTER trigger). Errors: none of its own; refresh_writer_rank()'s errors pass through.
 */
create or replace function public.chapters_refresh_writer_rank() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  -- Step 1: the classics loader works the rank out itself, once, at the end (S1-E11-16).
  if public.writer_rank_refresh_is_skipped() then
    return null;
  end if;
  if tg_op <> 'DELETE' then
    perform public.refresh_writer_rank(new.user_id);
    return null;
  end if;
  -- Step 2: an erased chapter that didn't count takes nothing away: it was deleted before, or a draft.
  if old.deleted_at is not null or old.status <> 'published' then
    return null;
  end if;
  -- Step 3: nor does one whose story is deleted. When the story's row is erased with it, that row is gone
  -- already; only deleted stories are erased (purge_deleted_stories(), delete_account_stories()).
  if not exists (select 1 from public.stories
                 where stories.id = old.story_id and stories.deleted_at is null) then
    return null;
  end if;
  perform public.refresh_writer_rank(old.user_id);
  return null;
end;
$$;

comment on function public.chapters_refresh_writer_rank() is
  'Trigger: works out the writer''s rank again when a chapter is published, changed or deleted (S1-E8-09). Not when an erased chapter didn''t count (S1-E1-25), and not while the classics loader does it itself (S1-E11-16).';

/**
 * stories_refresh_writer_rank: trigger on public.stories that works the writer's rank out again when a
 * story is deleted or restored (S1-E8-09).
 *
 * Inputs: the changed story row. Returns: null (an AFTER trigger).
 * Errors: none of its own; refresh_writer_rank()'s errors pass through.
 */
create or replace function public.stories_refresh_writer_rank() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  -- The classics loader works the rank out itself, once, at the end (S1-E1-25).
  if public.writer_rank_refresh_is_skipped() then
    return null;
  end if;
  perform public.refresh_writer_rank(new.user_id);
  return null;
end;
$$;

comment on function public.stories_refresh_writer_rank() is
  'Trigger: works out the writer''s rank again when a story is deleted or restored (S1-E8-09). Not while the classics loader does it itself (S1-E1-25).';
