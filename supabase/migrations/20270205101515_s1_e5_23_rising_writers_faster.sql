/*
 * S1-E5-23: "New and rising writers" answers at once, however many classics the site holds.
 *
 * Why: on 24 Dec 2026 the live site needed 1.3 to 3.2 seconds to answer "nobody", close to the
 * 3 seconds a visitor's question may take, so it often failed and the browser asked again. The
 * database was free to choose its order, and it ran the costly checks (is this the classics
 * account, does the story have a readable chapter, how many days count as new) once for each of
 * the 21,742 classics.
 *
 * What it changes: the order of work inside rising_writers(), nothing else. It now starts from the
 * people, leaves out the classics account, and looks only at the stories of the writers who are
 * left. The three first steps are "materialized", which means the database works each one out once
 * and keeps the answer, so it can't mix the order again. Who may be suggested, the order of the
 * cards and what a card holds stay as in 20270205101048_switchfix_1_rising_writers_fast.sql.
 *
 * Who reads it: useRisingWriters (Read, the Writers' hub and Search). Tests: pgTAP 304 and 683.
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
  -- stories alone. Worked out once, not once per story (S1-E5-23).
  cutoff as materialized (
    select now() - make_interval(days => (public.setting_value('rising_writer_days'))::text::integer) as at
  ),
  -- S1-E5-23: start from the people, not from the stories. The classics account isn't a member
  -- who is rising, so it is left out here, before any of its thousands of books is read. The same
  -- rule as is_classics_account(), with the setting read once instead of once per person.
  members as materialized (
    select profiles.id from public.profiles
    where profiles.deleted_at is null
      and profiles.handle is distinct from
        (select public.setting_value('classics_account_handle') #>> '{}')
  ),
  candidates as materialized (
    select members.id as user_id from members
    where exists (select 1 from public.stories
      where stories.user_id = members.id and stories.deleted_at is null
        and stories.visibility = 'public' and not stories.class_only
        and stories.first_published_at >= (select cutoff.at from cutoff))
  ),
  -- Stories anyone may find: public, not class-only, readable, not moderated or restricted.
  -- The writers go in as one ready list, so the database opens only their stories, by index.
  open_stories as (
    select stories.* from public.stories
    where stories.user_id = any (array(select candidates.user_id from candidates))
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
  'New and rising writers: first chapter within rising_writer_days, best first, for this reader, with headline and totals; never a user ID (S1-E5-11, NEWLOOK-4a, S1-E5-23).';
