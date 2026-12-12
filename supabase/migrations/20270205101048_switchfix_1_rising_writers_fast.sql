/*
 * SWITCHFIX-1: rising_writers() answers in time on the live database.
 *
 * Why: after the switch-over (12 Dec 2026) the live site's Discover page got "canceling statement
 * due to statement timeout" (57014) from rising_writers(): the function ran
 * story_has_readable_chapter() and is_moderated_away() on every public story, thousands of
 * classics included, before keeping only writers whose first story is recent.
 *
 * What it changes: the same function as …101009_newlook_4a_read_page, with one step first: the
 * writers who have a public story first published inside rising_writer_days. A writer is rising
 * only when the earliest of their open stories is inside the window, so every rising writer has
 * such a story and the answer is exactly the same; the costly checks now run only on those
 * writers' stories. The classics account is left out: "New and rising writers" is for members, and its
 * books, loaded in Nov and Dec 2026, would otherwise make it a candidate with thousands of stories. Who reads it: useRisingWriters (Discover and the Writers' hub).
 */

create or replace function public.rising_writers(page_size integer default 20)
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
  -- SWITCHFIX-1: only writers with a public story first published inside the rising window can
  -- be rising, so find them from plain columns first and run the costly checks below on their
  -- stories alone (the classics account's thousands of stories timed out on the live site).
  cutoff as (
    select now() - make_interval(days => (public.setting_value('rising_writer_days'))::text::integer) as at
  ),
  candidates as (
    select distinct stories.user_id from public.stories, cutoff
    where stories.deleted_at is null and stories.visibility = 'public' and not stories.class_only
      and stories.first_published_at >= cutoff.at
      -- The classics account isn't a member who is rising: its books were loaded recently, so
      -- without this it would count as new and bring back its thousands of stories (SWITCHFIX-1).
      and not public.is_classics_account(stories.user_id)
  ),
  -- Stories anyone may find: public, not class-only, readable, not moderated or restricted.
  open_stories as (
    select stories.* from public.stories
    where stories.user_id in (select candidates.user_id from candidates)
      and stories.deleted_at is null and stories.visibility = 'public' and not stories.class_only
      and public.story_has_readable_chapter(stories.id)
      and not public.is_moderated_away('story', stories.id)
      and not exists (select 1 from public.story_restrictions
                      where story_restrictions.story_id = stories.id and story_restrictions.lifted_at is null)
  ),
  writers as (
    select open_stories.user_id,
      min(open_stories.first_published_at) as first_at,
      coalesce(sum(story_scores.score), 0) as score
    from open_stories left join public.story_scores on story_scores.story_id = open_stories.id
    group by open_stories.user_id
  ),
  rising as (
    select writers.*, profiles.handle, coalesce(nullif(profiles.pen_name, ''), profiles.handle) as display_name,
      (select count(*) from public.follows_users
       where follows_users.followed_user_id = writers.user_id
         and follows_users.created_at > now() - interval '7 days') as gained
    from writers
    join public.profiles on profiles.id = writers.user_id and profiles.deleted_at is null
    where writers.first_at >= now()
        - make_interval(days => (public.setting_value('rising_writer_days'))::text::integer)
      and profiles.handle is not null
      and writers.user_id is distinct from (select caller.id from caller)
      and not exists (select 1 from blocked where blocked.person_id = writers.user_id)
      and public.may_spotlight_writer(writers.user_id)
    order by writers.score desc, gained desc, profiles.handle
    limit least(greatest(coalesce(page_size, 20), 1), 20)
  )
  select coalesce(jsonb_agg(jsonb_build_object(
      'handle', rising.handle,
      'display_name', rising.display_name,
      'category_slug', (select categories.slug from open_stories
                        join public.categories on categories.id = open_stories.category_id
                        where open_stories.user_id = rising.user_id
                        group by categories.slug order by count(*) desc, categories.slug limit 1),
      'latest_story', (select public.story_card_json(open_stories.id) from open_stories
                       where open_stories.user_id = rising.user_id
                         and public.rating_allows(open_stories.rating)
                       order by open_stories.last_chapter_published_at desc nulls last limit 1),
      'followers_this_week', case when rising.gained >= 5 then rising.gained end,
      'is_following', exists (select 1 from public.follows_users, caller
                              where follows_users.user_id = caller.id
                                and follows_users.followed_user_id = rising.user_id))
      -- NEWLOOK-4a (board A04): the headline and the two totals under the name.
      || public.writer_card_extras(rising.user_id)
    order by rising.score desc, rising.gained desc, rising.handle), '[]'::jsonb)
  from rising;
$$;

comment on function public.rising_writers(integer) is
  'New and rising writers: first chapter within rising_writer_days, best first, for this reader, with headline and totals; never a user ID (S1-E5-11, NEWLOOK-4a).';
