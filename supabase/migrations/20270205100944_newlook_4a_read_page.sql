-- newlook_4a_read_page: the database part of the Read page as board A04 (NEWLOOK-4a).
--
-- Story: NEWLOOK-4 (bundle 4 of the website new look, split 4a to 4e by the builder; handover doc
-- linked in design/README.md). Robert, 5 Dec 2026, 17:03 UTC: every feature a board shows is
-- built, the database part included.
--
-- Board A04 draws three things the database didn't give yet:
--   1. Each New and rising writers card says "2 stories · 640 followers" under a line of the
--      writer's own words; the Writers to follow this week box does the same. So the writer cards
--      (rising_writers(), and suggested_writer_card() behind writers_to_follow_now()) gain the
--      profile headline (C04), how many stories this reader may see and the public follower total.
--   2. Every card in Read's rows and on the list pages says "18k reads". The reads were on a
--      search's rows only (story_list_row_extras(), user story 1.8); now every list carries them.
--   3. The rows run Following, Popular, Classics, New and rising writers, then one row a category.
--      The discover_shelves setting takes that order; staff still change it in Staff › Settings
--      (S1-E5-03, Q46).
--
-- What it adds or changes:
--   writer_card_extras()      new, internal: headline, story_count and follower_count for a card
--   rising_writers()          redefined: each card adds writer_card_extras()
--   suggested_writer_card()   redefined: the same, so writers_to_follow_now() answers it too
--   story_list_row_extras()   redefined: the reads total on every list, not only a search
--   setting discover_shelves  board A04's order
-- Rules it follows: never a user ID in an answer (CLAUDE.md rule 15); the story count counts only
-- what this reader may read (rule 18, rating_allows()); the follower total is the public one the
-- profile shows (follower_count_of(), S1-E6-05). Who calls it: src/features/discovery/api/
-- risingWriters.ts and storyLists.ts. Tests: 480-newlook-4a-read-page.test.sql.

/* ---------- 1. The headline and the totals under a writer's name ---------- */

/**
 * writer_card_extras: what a writer card adds under the name (board A04).
 * Input: person_id, the writer.
 * Returns: jsonb with headline (their profile headline, C04; null when empty), story_count (their
 *   stories anyone may find that this reader may read: public, not class-only, with a readable
 *   chapter, not moderated or restricted, and a rating the reader is old enough for) and
 *   follower_count (the public follower total, follower_count_of()). Never the user ID.
 * Errors: none; a missing person gives nulls and zeros.
 * Where it fits: rising_writers() and suggested_writer_card() add it to each card.
 */
create or replace function public.writer_card_extras(person_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    -- Step 1: the writer's own one line (C04); an empty headline reads as none.
    'headline', (select nullif(profiles.headline, '') from public.profiles
                 where profiles.id = person_id and profiles.deleted_at is null),
    -- Step 2: the stories this reader could open, the same test the cards' latest_story uses.
    'story_count', (select count(*)::integer from public.stories
                    where stories.user_id = person_id
                      and stories.deleted_at is null and stories.visibility = 'public'
                      and not stories.class_only
                      and public.story_has_readable_chapter(stories.id)
                      and not public.is_moderated_away('story', stories.id)
                      and not exists (select 1 from public.story_restrictions
                                      where story_restrictions.story_id = stories.id
                                        and story_restrictions.lifted_at is null)
                      and public.rating_allows(stories.rating)),
    -- Step 3: the public follower total the profile shows (S1-E6-05).
    'follower_count', public.follower_count_of(person_id));
$$;

comment on function public.writer_card_extras(uuid) is
  'Internal: a writer card''s headline, story count for this reader and follower total; never a user ID (NEWLOOK-4a, board A04).';
revoke execute on function public.writer_card_extras(uuid) from public, anon, authenticated;

/* ---------- 2. New and rising writers ---------- */

/**
 * rising_writers: as in 20270203110002_look4c_02_rising_writers, and each card also carries
 * headline, story_count and follower_count (writer_card_extras(), NEWLOOK-4a).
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
  -- Stories anyone may find: public, not class-only, readable, not moderated or restricted.
  open_stories as (
    select stories.* from public.stories
    where stories.deleted_at is null and stories.visibility = 'public' and not stories.class_only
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

/* ---------- 3. Writers to follow this week ---------- */

/**
 * suggested_writer_card: as in 20270205100454_books_a04_writers_to_follow, and the card also
 * carries headline, story_count and follower_count (writer_card_extras(), NEWLOOK-4a), so
 * writers_to_follow_now() answers them without a change of its own.
 */
create or replace function public.suggested_writer_card(person_id uuid, followers_gained bigint)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with open_stories as (
    -- The writer's stories anyone may find, the same test rising_writers() uses.
    select stories.* from public.stories
    where stories.user_id = person_id
      and stories.deleted_at is null and stories.visibility = 'public' and not stories.class_only
      and public.story_has_readable_chapter(stories.id)
      and not public.is_moderated_away('story', stories.id)
      and not exists (select 1 from public.story_restrictions
                      where story_restrictions.story_id = stories.id and story_restrictions.lifted_at is null)
  )
  select jsonb_build_object(
      'handle', profiles.handle,
      'display_name', coalesce(nullif(profiles.pen_name, ''), profiles.handle),
      'category_slug', (select categories.slug from open_stories
                        join public.categories on categories.id = open_stories.category_id
                        group by categories.slug order by count(*) desc, categories.slug limit 1),
      'latest_story', (select public.story_card_json(open_stories.id) from open_stories
                       where public.rating_allows(open_stories.rating)
                       order by open_stories.last_chapter_published_at desc nulls last limit 1),
      'followers_this_week', case when followers_gained >= 5 then followers_gained end,
      'is_following', exists (select 1 from public.follows_users
                              where follows_users.user_id = (select auth.uid())
                                and follows_users.followed_user_id = person_id))
    -- NEWLOOK-4a (board A04): the headline and the two totals under the name.
    || public.writer_card_extras(person_id)
  from public.profiles
  where profiles.id = person_id and profiles.deleted_at is null and profiles.handle is not null;
$$;

comment on function public.suggested_writer_card(uuid, bigint) is
  'Internal: one suggested writer''s card for this reader, the rising_writers() shape with headline and totals; never a user ID (user story 1.4, NEWLOOK-4a).';

/* ---------- 4. Reads on every list ---------- */

/**
 * story_list_row_extras: the fields a story list adds to its cards. Board A04 (and A05, A06,
 * A09) print "18k reads" on every card, so every list now adds the story's public reads total
 * (story_read_total(), BOOKS-B2), not only a search (user story 1.8). The list_kind input stays so
 * a later list can add fields of its own.
 * Inputs: list_kind, the list; target_story_id, the story. Returns: jsonb { reads }.
 * Where it fits: browse_stories() merges it into each card.
 */
create or replace function public.story_list_row_extras(list_kind text, target_story_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('reads', public.story_read_total(target_story_id));
$$;

comment on function public.story_list_row_extras(text, uuid) is
  'Internal: the fields a story list adds to its cards: the reads total, on every list (user story 1.8, NEWLOOK-4a).';

/* ---------- 5. Board A04's row order ---------- */

update public.settings
set value = '["following", "popular", "classics", "writers", "categories"]'::jsonb,
    description = 'Discover''s shelves, top to bottom (S1-E5-03, Q46; board A04''s order since NEWLOOK-4a). Words: following, picked, popular, rising, shared, new, completed, updated, classics, writers, categories.',
    updated_at = now()
where key = 'discover_shelves';
