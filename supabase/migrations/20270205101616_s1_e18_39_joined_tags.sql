/*
 * Migration: tags that are translations of each other become one tag (story S1-E18-39, epic S1-E18).
 *
 * Why: the site had two tags for one thing, "winter" on English stories and "iarnă" on Romanian
 * ones, so a reader who opened one never saw the other's stories (Robert, 28 Dec 2026, 07:38 UTC:
 * "They should be joined because they are technically translation of the same one."). The pairs and
 * their names in ten languages come from the LANGUAGES thread; the ninth pair, Humour and Humor, was
 * decided by BUILD ORDER the same day.
 *
 * What it does, in this order:
 *   1. joined_tags and joined_tag_stories: which tag went into which one, and on which stories the
 *      old tag was. Old addresses and old names lead to the joined tag through joined_tags, and
 *      both tables together are what somebody needs to take a wrong join apart again.
 *   2. joined_tag_id(), and the three functions that look up a tag by a name or an address.
 *   3. The two lists of member tables (Download my data, Delete my account) name the new table.
 *   4. join_tags(): moves everything that points at the old tag, then deletes the old tag. It stays
 *      in the database, so the next pair is one line in a migration.
 *   5. The nine pairs. A pair that a database doesn't have (a new local one) is skipped.
 *
 * What it never touches: titles, chapters and dates of stories. No story looks "updated".
 * Who runs it: Supabase's GitHub integration when main changes. It changes tags and story_tags, so
 * the classics load must be quiet (release group 2).
 * Guarded by supabase/tests/database/710-joined-tags.test.sql.
 */

/* ---------- 1. What was joined ---------- */

create table public.joined_tags (
  id uuid primary key default gen_random_uuid(),
  -- The old name as it was written, and the form names are compared in (normalise_tag()).
  name text not null,
  normalised_name text not null,
  -- The tag that stayed.
  tag_id uuid not null references public.tags (id) on delete cascade,
  -- The whole old tag, kept to undo a join, and the names both tags had in every language before it.
  -- A word that was a name of either one still finds the tag that stayed (tag_for_name()).
  old_tag jsonb not null,
  old_names jsonb not null default '{}'::jsonb,
  kept_names jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  constraint joined_tags_normalised_name_key unique (normalised_name),
  constraint joined_tags_normalised_name_matches check (normalised_name = public.normalise_tag(name))
);
comment on table public.joined_tags is
  'kind: platform
Tags that were joined into another tag because both meant the same: an old name or address leads to the tag that stayed (S1-E18-39).';
create index joined_tags_tag_id_idx on public.joined_tags (tag_id);

create table public.joined_tag_stories (
  joined_tag_id uuid not null references public.joined_tags (id) on delete cascade,
  story_id uuid not null references public.stories (id) on delete cascade,
  -- The story's writer, as in story_tags (CLAUDE.md rule 15).
  user_id uuid not null references public.profiles (id) on delete cascade,
  -- True when the story had both tags, so an undo gives the old one back and keeps the other.
  had_both boolean not null,
  -- When the old tag was put on the story.
  tagged_at timestamptz not null,
  created_at timestamptz not null default now(),
  primary key (joined_tag_id, story_id)
);
comment on table public.joined_tag_stories is
  'kind: user_action
The stories that had a tag when it was joined into another one, so a wrong join can be undone (S1-E18-39).';
create index joined_tag_stories_story_id_idx on public.joined_tag_stories (story_id);
create index joined_tag_stories_user_id_idx on public.joined_tag_stories (user_id);

alter table public.joined_tags enable row level security;
alter table public.joined_tag_stories enable row level security;

/**
 * Policy joined_tags_select_staff: staff who see the tag pages read which tags were joined.
 * Why: the same rule as tags_select_staff. Everyone else gets the tag that stayed, through the
 * functions below. Only join_tags() writes.
 */
create policy joined_tags_select_staff
  on public.joined_tags
  for select
  to authenticated
  using ((select public.staff_may('moderation', 'view')));
comment on policy joined_tags_select_staff on public.joined_tags is
  'Allows staff who may view moderation to read which tags were joined; only join_tags() writes (S1-E18-39).';

/**
 * Policy joined_tag_stories_select_staff: the same staff read which stories had the old tag.
 * Why: they need it to take a wrong join apart. Only join_tags() writes.
 */
create policy joined_tag_stories_select_staff
  on public.joined_tag_stories
  for select
  to authenticated
  using ((select public.staff_may('moderation', 'view')));
comment on policy joined_tag_stories_select_staff on public.joined_tag_stories is
  'Allows staff who may view moderation to read which stories had a joined tag; only join_tags() writes (S1-E18-39).';

revoke all on public.joined_tags, public.joined_tag_stories from anon, authenticated;
grant select on public.joined_tags, public.joined_tag_stories to authenticated;

/* ---------- 2. An old name or address finds the joined tag ---------- */

/**
 * joined_tag_id: the tag an old tag was joined into.
 * Input: typed_name, the old tag as an address or a person writes it ("iarnă", "Iarna").
 * Returns: the id of the tag that stayed, or null when no joined tag had that name.
 * Who calls it: topic_ids_of() and story_list_search_head(), for old addresses.
 */
create or replace function public.joined_tag_id(typed_name text)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select joined_tags.tag_id from public.joined_tags
  where joined_tags.normalised_name = public.normalise_tag(typed_name);
$$;
comment on function public.joined_tag_id(text) is
  'Internal: the tag that an old tag was joined into, by the old name, or null (S1-E18-39).';
revoke all on function public.joined_tag_id(text) from public, anon, authenticated;

/** tag_for_name: the tag a name stands for in any language (CMS-1e, S1-E18-19). New in S1-E18-39:
 *  the old word finds the tag that stayed, and so does, last of all, a name that either tag had in
 *  another language before the join. */
create or replace function public.tag_for_name(typed_name text, preferred_language text DEFAULT NULL::text, include_waiting boolean DEFAULT false)
 RETURNS uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  -- S1-E18-19: the name as typed, then its American and British spelling ("humour" is "Humor").
  with wanted as (
    select spelled.normalised, spelled.place
    from unnest(public.english_spellings(public.normalise_tag(typed_name)))
      with ordinality as spelled (normalised, place)
  )
  select found.tag_id from (
    -- The tag's own stored form (as first typed, or the seeded English name).
    select tags.id as tag_id, 0 as rank_order, wanted.place as spelling_place
    from public.tags, wanted
    where tags.normalised_name = wanted.normalised
    union all
    -- S1-E18-39: the stored form of a tag that was joined into another one counts as that one's own,
    -- so an old word or address finds what it always found.
    select joined_tags.tag_id, 1, wanted.place
    from public.joined_tags, wanted
    where joined_tags.normalised_name = wanted.normalised
    union all
    -- Its name in any language; the preferred language first.
    select tag_names.tag_id, case when tag_names.language_code = preferred_language then 2 else 3 end, wanted.place
    from public.tag_names, wanted
    where tag_names.normalised_name = wanted.normalised
    union all
    -- S1-E18-39: last, a name either tag had in some language before the two were joined.
    select joined_tags.tag_id, 4, wanted.place
    from public.joined_tags
    cross join lateral (
      select value from jsonb_each_text(joined_tags.old_names)
      union all
      select value from jsonb_each_text(joined_tags.kept_names)
    ) as earlier_name
    join wanted on wanted.normalised = public.normalise_tag(earlier_name.value)
  ) as found
  join public.tags on tags.id = found.tag_id
  where tags.status = 'approved' or (include_waiting and tags.status = 'waiting')
  order by (tags.status = 'approved') desc, found.rank_order = 4, found.spelling_place, found.rank_order
  limit 1;
$function$;

/** topic_ids_of: the genre or tag behind a followed topic's key (TOPIC-1, S1-E18-19). New in
 *  S1-E18-39: the key may be the old address of a joined tag. */
create or replace function public.topic_ids_of(topic_kind text, topic_key text)
 RETURNS TABLE(category_id uuid, tag_id uuid)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  -- Step 1: a genre, by its slug.
  if topic_kind = 'category' then
    return query select categories.id, null::uuid from public.categories where categories.slug = topic_key;
    return;
  end if;
  -- Step 2: a tag, by any look-alike of its name, and only once staff approved it (CMS-1e).
  if topic_kind = 'tag' then
    return query select null::uuid, tags.id from public.tags
      -- S1-E18-19: in either English spelling, the one as typed first.
      where (tags.normalised_name = any (public.english_spellings(public.normalise_tag(topic_key)))
          -- S1-E18-39: or by the name of a tag that was joined into it.
          or tags.id = public.joined_tag_id(topic_key))
        and tags.status = 'approved'
      order by tags.normalised_name = public.normalise_tag(topic_key) desc,
        tags.normalised_name = any (public.english_spellings(public.normalise_tag(topic_key))) desc
      limit 1;
    return;
  end if;
  raise exception 'Only a genre or a tag can be followed.' using errcode = 'invalid_parameter_value';
end;
$function$;

/** story_list_search_head: what a category, tag, genre or mood page says to search engines
 *  (SEO-FIX-5, S1-E18-19). New in S1-E18-39: the old address of a joined tag finds the tag that
 *  stayed. The answer carries that tag's own name, so server/list-page-head.ts forwards to it. */
create or replace function public.story_list_search_head(list_kind text, list_key text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  found_category_id uuid;
  found_category_slug text;
  found_tag_id uuid;
  found_tag_name text;
  found_genre_slug text;
  found_genre_name text;
  found_mood_slug text;
  found_mood_name text;
  listed_ids uuid[];
begin
  -- Step 1: find the list; anything else has no head.
  if list_kind = 'category' then
    select categories.id, categories.slug into found_category_id, found_category_slug
    from public.categories where categories.slug = list_key;
    if found_category_id is null then return null; end if;
    listed_ids := public.searchable_stories_among(array(
      select stories.id from public.stories where stories.category_id = found_category_id));
  elsif list_kind = 'tag' then
    select tags.id, tags.name into found_tag_id, found_tag_name
    from public.tags
    -- Only an approved tag: a waiting one is seen by its writer alone, a rejected one by nobody
    -- (CMS-1e).
    -- S1-E18-19: an address with the other English spelling finds the tag too; the name in the
    -- answer is the tag's own, so the server forwards "/discover/t/Humour" to it.
    -- S1-E18-39: so does the address of a tag that was joined into this one ("/discover/t/iarnă").
    where (tags.normalised_name = any (public.english_spellings(public.normalise_tag(list_key)))
        or tags.id = public.joined_tag_id(list_key))
      and tags.status = 'approved'
    order by tags.normalised_name = public.normalise_tag(list_key) desc,
      tags.normalised_name = any (public.english_spellings(public.normalise_tag(list_key))) desc
    limit 1;
    if found_tag_id is null then return null; end if;
    listed_ids := public.searchable_stories_among(array(
      select story_tags.story_id from public.story_tags where story_tags.tag_id = found_tag_id));
  elsif list_kind = 'genre' then
    -- SEO-FIX-6: a genre for every age only. An 18+ genre (Erotica) gets no page of its own for
    -- search engines: visitors and under-18s can't open it, so it would be an empty page.
    select genres.slug, genres.name_ro into found_genre_slug, found_genre_name
    from public.genres
    where genres.slug = list_key and genres.minimum_rating = 'all_ages';
    if found_genre_slug is null then return null; end if;
    -- The GIN index on genre_slugs finds the stories (S1-E3-01).
    listed_ids := public.searchable_stories_among(array(
      select stories.id from public.stories where stories.genre_slugs @> array[found_genre_slug]));
  elsif list_kind = 'mood' then
    -- MOODS-3: a mood page, "/discover/m/<mood>", one of the twelve moods (MOODS-1).
    select moods.slug, moods.name_ro into found_mood_slug, found_mood_name
    from public.moods where moods.slug = list_key;
    if found_mood_slug is null then return null; end if;
    -- The GIN index on mood_slugs finds the stories (MOODS-1).
    listed_ids := public.searchable_stories_among(array(
      select stories.id from public.stories where stories.mood_slugs @> array[found_mood_slug]));
  else
    return null;
  end if;
  -- Step 2: the count, whether the page may be listed and the newest stories.
  return jsonb_build_object(
    'kind', list_kind,
    'key', coalesce(found_category_slug, found_tag_name, found_genre_slug, found_mood_slug),
    'name', coalesce(found_tag_name, found_genre_name, found_mood_name),
    'story_count', cardinality(listed_ids),
    -- The line staff wrote under the page's title (BOOKS-A06, BOOKS-A09), in Romanian, the
    -- language the app opens in, or English; null when there is none.
    'line', public.list_page_line(list_kind, list_key, 'ro') ->> 'line',
    -- MOODS-3 (Robert, 17 Dec 2026: a page may be listed from one story): a mood page too.
    'is_listed', case when list_kind in ('category', 'mood') then cardinality(listed_ids) >= 1
                      else cardinality(listed_ids) >= public.tag_page_story_minimum() end,
    'stories', coalesce((
      select jsonb_agg(jsonb_build_object('title', newest.title, 'slug', newest.slug)
                       order by newest.first_published_at desc)
      from (
        select stories.title, stories.slug, stories.first_published_at
        from public.stories
        where stories.id = any (listed_ids)
        order by stories.first_published_at desc nulls last
        limit 12
      ) as newest
    ), '[]'::jsonb)
  );
end;
$function$;

/* ---------- 3. The two lists every table about a member is on ---------- */

/** account_deletion_rules(): what deleting an account does to each table (S1-E13-03), with joined_tag_stories added. */
create or replace function public.account_deletion_rules()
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
    ('age_proof_files', 'delete', 1, 'the files themselves leave Storage through the sweep (storage_files_to_sweep())'),
    ('age_proof_guardian_links', 'delete', 1, null),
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
    ('follows_series', 'delete', 1, null),
    ('follows_stories', 'delete', 1, null),
    ('follows_users', 'own_step', 0, 'deleted both ways: whom the person followed and who followed them'),
    ('forum_post_revisions', 'own_step', 0, 'earlier versions are deleted with the account, unless a case holds the post'),
    ('forum_posts', 'own_step', 0, 'kept, shown as "Deleted account" (Robert, 16 Oct 2026, Q47); one the person or staff had already taken down loses its words, unless under an open case'),
    ('forum_read_marks', 'delete', 1, null),
    ('forum_post_votes', 'delete', 1, null),
    ('forum_thread_follows', 'delete', 1, null),
    ('forum_thread_reads', 'delete', 1, null),
    ('forum_threads', 'own_step', 0, 'kept, its starter shown as "Deleted account" (Q47); one already taken down, with nobody else''s posts, is deleted unless under an open case'),
    ('historical_document_acceptances', 'delete', 1, null),
    ('home_comment_picks', 'delete', 1, null),
    ('identity_link_requests', 'delete', 1, null),
    ('invites', 'kept', 0, 'invites staff made; purged 90 days after they expire (docs/retention.md)'),
    ('joined_tag_stories', 'own_step', 0, 'deleted with their story, unless the story is kept for a case'),
    ('kept_sketches', 'delete', 1, null),
    ('landing_page_reminders', 'delete', 1, null),
    ('learning_path_progress', 'delete', 1, null),
    ('library_entries', 'delete', 1, null),
    ('live_session_reminders', 'delete', 1, null),
    ('manual_age_checks', 'delete', 1, null),
    ('member_hints', 'delete', 1, null),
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
    ('reading_goals', 'delete', 1, null),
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
    ('story_series_item_uses', 'delete', 1, null),
    ('story_tags', 'own_step', 0, 'deleted with their story, unless the story is kept for a case'),
    ('teacher_checks', 'delete', 1, null),
    ('topic_follows', 'delete', 1, null),
    ('username_approvals', 'delete', 1, null),
    ('waitlist_entries', 'delete', 1, null),
    ('writer_ranks', 'delete', 1, null),
    ('writer_spotlights', 'delete', 1, null),
    ('writing_days', 'delete', 1, null),
    ('writing_habits', 'delete', 1, null);
$function$;

/** data_export_tables(): what Download my data includes (S1-E13-02), with joined_tag_stories added and left out. */
create or replace function public.data_export_tables()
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
    ('age_proof_files', false, 'a proof-of-age document is deleted as soon as staff decide; only the result is kept, and it is in the account part'),
    ('age_proof_guardian_links', false, 'holds a parent''s or guardian''s email and a link token, not the member''s own data; deleted with the account'),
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
    ('follows_series', true, null),
    ('follows_stories', true, null),
    ('follows_users', true, null),
    ('forum_post_revisions', true, null),
    ('forum_posts', true, null),
    ('forum_read_marks', true, null),
    ('forum_post_votes', true, null),
    ('forum_thread_follows', true, null),
    ('forum_thread_reads', true, null),
    ('forum_threads', true, null),
    ('historical_document_acceptances', true, null),
    ('home_comment_picks', true, null),
    ('identity_link_requests', false, 'a ten-minute step while connecting a way to log in; the ways to log in are in the account part'),
    ('invites', true, null),
    ('joined_tag_stories', false, 'which stories had a tag before it was joined into another one; the file lists the tags each story has now'),
    ('kept_sketches', true, null),
    ('landing_page_reminders', true, null),
    ('learning_path_progress', true, null),
    ('library_entries', true, null),
    ('live_session_reminders', true, null),
    ('manual_age_checks', true, null),
    ('member_hints', true, null),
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
    ('reading_goals', true, null),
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
    ('story_series_item_uses', true, null),
    ('story_tags', true, null),
    ('teacher_checks', true, null),
    ('topic_follows', true, null),
    ('username_approvals', false, 'a moderator''s note that a name was refused by mistake; the name itself is in the profile'),
    ('waitlist_entries', true, null),
    ('writer_spotlights', true, null),
    ('writing_days', true, null),
    ('writing_habits', true, null),
    ('writer_ranks', false, 'worked out from the person''s published chapters, which are in the export; the rank itself shows on the profile');
$function$;

/* ---------- 4. Joining two tags ---------- */

/**
 * move_tag_links: points everything except stories from one tag to another.
 * Inputs: kept_id, the tag that stays; old_id and old_normalised, the tag that goes.
 * What moves: follows, picked topics, page backgrounds and lines, the rank badges a writer picked
 * and the tags a sponsor chose. Where the tag that stays has the same row already, the old one goes
 * when join_tags() deletes the old tag.
 * Who calls it: join_tags() only.
 */
create or replace function public.move_tag_links(kept_id uuid, old_id uuid, old_normalised text)
returns void
language plpgsql
set search_path = ''
as $$
declare
  kept_normalised text := (select tags.normalised_name from public.tags where tags.id = kept_id);
begin
  -- Step 1: members who follow the old tag or picked it follow the joined one, once.
  update public.topic_follows set tag_id = kept_id
  where topic_follows.tag_id = old_id and not exists (
    select 1 from public.topic_follows as same
    where same.tag_id = kept_id and same.user_id = topic_follows.user_id);
  update public.reading_preferences set tag_id = kept_id
  where reading_preferences.tag_id = old_id and not exists (
    select 1 from public.reading_preferences as same
    where same.tag_id = kept_id and same.user_id = reading_preferences.user_id
      and same.preference_kind = reading_preferences.preference_kind);
  -- Step 2: the background and the line staff chose for the tag's page.
  update public.list_page_backgrounds set tag_id = kept_id
  where list_page_backgrounds.tag_id = old_id and not exists (
    select 1 from public.list_page_backgrounds as same
    where same.tag_id = kept_id
      and same.market_country is not distinct from list_page_backgrounds.market_country);
  update public.list_page_lines set tag_id = kept_id
  where list_page_lines.tag_id = old_id and not exists (
    select 1 from public.list_page_lines as same
    where same.tag_id = kept_id and same.language = list_page_lines.language);
  -- Step 3: the badges a writer picked keep their order, each tag once.
  update public.stories set rank_badge_tag_ids = array(
    select picked.tag_id
    from unnest(array_replace(stories.rank_badge_tag_ids, old_id, kept_id))
      with ordinality as picked (tag_id, place)
    group by picked.tag_id order by min(picked.place))
  where stories.rank_badge_tag_ids @> array[old_id];
  -- Step 4: sponsors choose tags by name.
  update public.ad_bookings set target_tags = array(
    select distinct unnest(array_replace(ad_bookings.target_tags, old_normalised, kept_normalised)))
  where ad_bookings.target_tags @> array[old_normalised];
  update public.sponsor_campaigns set target_tags = array(
    select distinct unnest(array_replace(sponsor_campaigns.target_tags, old_normalised, kept_normalised)))
  where sponsor_campaigns.target_tags @> array[old_normalised];
end;
$$;
comment on function public.move_tag_links(uuid, uuid, text) is
  'Internal: moves follows, picked topics, page looks, rank badges and sponsor choices from one tag to another, for join_tags() (S1-E18-39).';
revoke all on function public.move_tag_links(uuid, uuid, text) from public, anon, authenticated;

/**
 * join_tags: makes one tag out of two that mean the same.
 * Inputs: kept_id, the tag that stays; old_id, the tag that goes.
 * What happens: the stories of the old tag carry the joined one, in the old tag's place, and a story
 * that had both keeps one. joined_tags remembers the old tag, so its name and address still work.
 * Returns: how many stories had the old tag.
 * Errors: check_violation when both are the same tag; no_data_found when one of them is missing.
 * Where the genre or mood link differs, the tag that stays keeps its own; the old one is in
 * joined_tags.old_tag.
 * Who calls it: a migration. Staff can't: joining is hard to take back.
 */
create or replace function public.join_tags(kept_id uuid, old_id uuid)
returns integer
language plpgsql
set search_path = ''
as $$
declare
  old_tag public.tags;
  joined_id uuid;
  story_count integer;
begin
  -- Step 1: two different tags.
  if kept_id = old_id then
    raise exception 'A tag can''t be joined with itself.' using errcode = 'check_violation';
  end if;
  select * into old_tag from public.tags where tags.id = old_id for update;
  if old_tag.id is null or not exists (select 1 from public.tags where tags.id = kept_id) then
    raise exception 'Both tags must exist to be joined.' using errcode = 'no_data_found';
  end if;
  -- Step 2: write down the old tag and its stories. Tags joined into the old one earlier move along.
  update public.joined_tags set tag_id = kept_id where joined_tags.tag_id = old_id;
  insert into public.joined_tags (name, normalised_name, tag_id, old_tag, old_names, kept_names)
  values (old_tag.name, old_tag.normalised_name, kept_id, to_jsonb(old_tag),
    coalesce((select jsonb_object_agg(tag_names.language_code, tag_names.name)
      from public.tag_names where tag_names.tag_id = old_id), '{}'::jsonb),
    coalesce((select jsonb_object_agg(tag_names.language_code, tag_names.name)
      from public.tag_names where tag_names.tag_id = kept_id), '{}'::jsonb))
  returning joined_tags.id into joined_id;
  insert into public.joined_tag_stories (joined_tag_id, story_id, user_id, had_both, tagged_at)
  select joined_id, story_tags.story_id, story_tags.user_id,
    exists (select 1 from public.story_tags as same
      where same.story_id = story_tags.story_id and same.tag_id = kept_id),
    story_tags.created_at
  from public.story_tags where story_tags.tag_id = old_id;
  get diagnostics story_count = row_count;
  -- Step 3: the stories. A story with both only loses the old tag.
  delete from public.story_tags using public.joined_tag_stories as noted
  where noted.joined_tag_id = joined_id and noted.had_both
    and story_tags.story_id = noted.story_id and story_tags.tag_id = old_id;
  update public.story_tags set tag_id = kept_id where story_tags.tag_id = old_id;
  -- Step 4: everything else, then the old tag and its names go.
  perform public.move_tag_links(kept_id, old_id, old_tag.normalised_name);
  delete from public.tags where tags.id = old_id;
  -- Step 5: the tag that stays takes what only the old one had.
  update public.tags
  set genre_slug = coalesce(tags.genre_slug, old_tag.genre_slug),
      mood_slug = coalesce(tags.mood_slug, old_tag.mood_slug),
      is_recommended = tags.is_recommended or old_tag.is_recommended,
      status = case when old_tag.status = 'approved' then 'approved' else tags.status end
  where tags.id = kept_id;
  -- Step 6: search writes these stories' words again within minutes (the job of S1-E18-16).
  insert into public.story_search_waiting (story_id)
  select story_tags.story_id from public.story_tags where story_tags.tag_id = kept_id
  on conflict (story_id) do nothing;
  return story_count;
end;
$$;
comment on function public.join_tags(uuid, uuid) is
  'Internal: joins two tags that mean the same, moves what points at the old one and remembers it in joined_tags (S1-E18-39).';
revoke all on function public.join_tags(uuid, uuid) from public, anon, authenticated;

/* ---------- 5. The nine pairs ---------- */

-- Search would write each story's words again for every row and every name that changes. join_tags()
-- leaves that to the job, so these triggers rest while this file runs. The one on stories rests so
-- that no story whose writer picked a badge looks changed today.
alter table public.story_tags disable trigger story_search_on_story_tag_change;
alter table public.tags disable trigger story_search_on_tag_change;
alter table public.tag_names disable trigger story_search_on_tag_name_change;
alter table public.stories disable trigger stories_set_updated_at;

do $$
declare
  pair record;
  kept_id uuid;
  old_id uuid;
begin
  for pair in select * from (values
    (1, 'Childhood', 'copilărie',
      '{"en": "Childhood", "ro": "Copilărie", "sv": "Barndom", "nb": "Barndom", "da": "Barndom", "de": "Kindheit", "fr": "Enfance", "es": "Infancia", "it": "Infanzia", "pt": "Infância"}'::jsonb),
    (2, 'Legend', 'legendă',
      '{"en": "Legend", "ro": "Legendă", "sv": "Sägner", "nb": "Sagn", "da": "Legende", "de": "Sage", "fr": "Légende", "es": "Leyenda", "it": "Leggenda", "pt": "Lenda"}'::jsonb),
    (3, 'Memory', 'memorie',
      '{"en": "Memory", "ro": "Memorie", "sv": "Minnen", "nb": "Minner", "da": "Minder", "de": "Erinnerung", "fr": "Mémoire", "es": "Memoria", "it": "Memoria", "pt": "Memória"}'::jsonb),
    (4, 'the sea', 'mare',
      '{"en": "The sea", "ro": "Marea", "sv": "Havet", "nb": "Havet", "da": "Havet", "de": "Das Meer", "fr": "La mer", "es": "El mar", "it": "Il mare", "pt": "O mar"}'::jsonb),
    (5, 'winter', 'iarnă',
      '{"en": "Winter", "ro": "Iarnă", "sv": "Vinter", "nb": "Vinter", "da": "Vinter", "de": "Winter", "fr": "Hiver", "es": "Invierno", "it": "Inverno", "pt": "Inverno"}'::jsonb),
    (6, 'small town', 'oraș mic',
      '{"en": "Small town", "ro": "Oraș mic", "sv": "Småstad", "nb": "Småby", "da": "Provinsby", "de": "Kleinstadt", "fr": "Petite ville", "es": "Ciudad pequeña", "it": "Piccola città", "pt": "Cidade pequena"}'::jsonb),
    (7, 'poetry', 'poezie',
      '{"en": "Poetry", "ro": "Poezie", "sv": "Poesi", "nb": "Poesi", "da": "Poesi", "de": "Poesie", "fr": "Poésie", "es": "Poesía", "it": "Poesia", "pt": "Poesia"}'::jsonb),
    (8, 'classic', 'clasic',
      '{"en": "Classic", "ro": "Clasic", "sv": "Klassiker", "nb": "Klassiker", "da": "Klassiker", "de": "Klassiker", "fr": "Classique", "es": "Clásico", "it": "Classico", "pt": "Clássico"}'::jsonb),
    -- Oscar, 28 Dec 2026: one English word in two spellings. The tag Humour has the ten names, so it stays.
    (9, 'Humour', 'Humor', '{"en": "Humor"}'::jsonb)
  ) as pairs (place, kept_name, old_name, names) order by pairs.place
  loop
    -- Step 1: both tags, by the name each was first written with. A database without them has nothing
    -- to join.
    select tags.id into kept_id from public.tags
    where tags.normalised_name = public.normalise_tag(pair.kept_name);
    select tags.id into old_id from public.tags
    where tags.normalised_name = public.normalise_tag(pair.old_name);
    if kept_id is null or old_id is null then
      continue;
    end if;
    perform public.join_tags(kept_id, old_id);
    -- Step 2: the names in ten languages. The old tag's names are free now. A name that a third tag
    -- holds in that language stays with it, and the joined tag keeps the name it has.
    insert into public.tag_names (tag_id, language_code, name, normalised_name)
    select kept_id, given.key, given.value, public.normalise_tag(given.value)
    from jsonb_each_text(pair.names) as given
    where exists (select 1 from public.languages where languages.code = given.key)
      and not exists (select 1 from public.tag_names as taken
        where taken.language_code = given.key and taken.tag_id <> kept_id
          and taken.normalised_name = public.normalise_tag(given.value))
    on conflict on constraint tag_names_one_per_language do update
      set name = excluded.name, normalised_name = excluded.normalised_name;
  end loop;
  -- Step 3: the tag Humour takes its American name, now that no other tag has it (Robert, 23 Dec
  -- 2026: American spelling). "/discover/t/Humour" forwards to "/discover/t/Humor", as before.
  update public.tags set name = 'Humor', normalised_name = public.normalise_tag('Humor')
  where tags.normalised_name = public.normalise_tag('Humour')
    and not exists (select 1 from public.tags as taken
      where taken.normalised_name = public.normalise_tag('Humor'));
end;
$$;

alter table public.stories enable trigger stories_set_updated_at;
alter table public.tag_names enable trigger story_search_on_tag_name_change;
alter table public.tags enable trigger story_search_on_tag_change;
alter table public.story_tags enable trigger story_search_on_story_tag_change;
