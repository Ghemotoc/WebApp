-- CHAPTER-KINDS part b (Robert, 30 Nov 2026): the reader's saved places and Discover's
-- Continue reading card say "Prologue" or "chapter 3" by kind, as the reader already does.
--
-- What it does:
--   1. chapter_kind_place_json(): one chapter's kind, its number among chapters and the "of N"
--      of the marked last chapter, reading a translation's kind from its original.
--   2. latest_place_json() adds those three to every saved place (Library, story page, Discover),
--      and the next chapter's kind and number for "Continue" and "… is out".
--   3. my_library() passes them on in each card's place.
--   4. my_discover_cards() names the new chapter ("The epilogue is out") by its kind.
--   5. notification_json() adds the chapter's kind, so "published the epilogue of …" reads right.
-- Who calls it: src/features/library/api/library.ts and src/features/discovery/api/discoverCards.ts.
-- What it calls: chapter_kind_number_through() and story_last_kind_number() from CHAPTER-KINDS.

/**
 * chapter_kind_place_json: what a screen needs to name one chapter by its kind.
 * Inputs: the chapter (an original or a translation). Returns: {kind, kind_number,
 * last_kind_number}; kind_number is null for the named kinds, last_kind_number null while no last
 * chapter is marked. Errors: none; an unknown chapter gives null.
 * Where it fits: latest_place_json() and my_discover_cards(). A translation's kind and numbers
 * are its original's, as in get_chapter(), so both editions say "chapter 3" for the same chapter.
 */
create or replace function public.chapter_kind_place_json(target_chapter_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'kind', originals.kind,
    'kind_number', case when originals.kind = 'chapter'
      then public.chapter_kind_number_through(originals.story_id, originals.position) end,
    'last_kind_number', public.story_last_kind_number(originals.story_id))
  from public.chapters
  -- The original: the chapter itself, or the one it translates.
  join public.chapters as originals
    on originals.id = coalesce(chapters.translation_of_chapter_id, chapters.id)
  where chapters.id = target_chapter_id;
$$;

comment on function public.chapter_kind_place_json(uuid) is
  'Internal: a chapter''s kind, number among chapters and "of N", read from its original (CHAPTER-KINDS).';
revoke all on function public.chapter_kind_place_json(uuid) from public, anon, authenticated;

/**
 * latest_place_json: the caller's latest readable place in a story (S1-E4-03), now with the
 * chapter's kind, its number among chapters and the "of N" among chapters (CHAPTER-KINDS).
 * Inputs: the story. Returns: the place, or null. Errors: none.
 * Where it fits: my_library(), story_library_state(), my_discover_cards().
 * number, total and last_chapter_number stay: they count every kind, for progress and arrows.
 */
create or replace function public.latest_place_json(target_story_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'chapter_code', chapters.code,
    'number', place.number,
    'total', place.total,
    -- CALM-6: "of N" only while a last chapter is marked; total stays for the progress line.
    'last_chapter_number', public.story_last_chapter_number(chapters.story_id),
    'percent', positions.percent,
    'device_kind', positions.device_kind,
    'saved_at', positions.updated_at,
    'next_code', next_chapter.code,
    -- CHAPTER-KINDS: the next chapter's kind and number, for "Continue the epilogue".
    'next_kind', public.chapter_kind_place_json(next_chapter.id) -> 'kind',
    'next_kind_number', public.chapter_kind_place_json(next_chapter.id) -> 'kind_number')
    -- CHAPTER-KINDS: this chapter's kind, kind_number and last_kind_number.
    || coalesce(public.chapter_kind_place_json(chapters.id), '{}'::jsonb)
  from public.reading_positions as positions
  join public.chapters on chapters.id = positions.chapter_id
  cross join lateral public.chapter_place(chapters.id) as place
  -- The next readable chapter, if there is one.
  left join lateral (
    select later.id, later.code from public.chapters as later
    where later.story_id = chapters.story_id and later.position > chapters.position
      and public.chapter_is_readable(later.id)
    order by later.position limit 1
  ) as next_chapter on true
  where positions.user_id = (select auth.uid())
    and positions.story_id = target_story_id
    and public.chapter_is_readable(chapters.id)
  order by positions.updated_at desc
  limit 1;
$$;

/**
 * my_library: the caller's library: shelf sizes, the stories to continue and their places
 * (S1-E4-03). Each card's place now carries the chapter's kind and numbers (CHAPTER-KINDS).
 * Inputs: none. Returns: {counts, continue_reading, places}. Errors: insufficient_privilege when
 * signed out. Where it fits: the Library page (src/features/library/api/library.ts).
 */
create or replace function public.my_library()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  counts jsonb;
  continuing jsonb;
  places jsonb;
begin
  if caller_id is null then
    raise exception 'Log in to see your library.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 1: each shelf's size, counted as the shelves list them.
  select jsonb_object_agg(shelf_name, (select count(*) from public.listed_stories('library', shelf_name, null, null, null)))
  into counts
  from unnest(array['reading', 'saved', 'finished']) as shelf_name;
  -- Step 2: the stories being read, with the latest place first.
  select coalesce(jsonb_agg(jsonb_build_object('story', public.story_card_json(found.id), 'place', found.place)
      order by found.place ->> 'saved_at' desc), '[]'::jsonb)
  into continuing
  from (
    select with_place.id, with_place.place
    from (
      select listed.id, public.latest_place_json(listed.id) as place
      from public.listed_stories('library', 'reading', null, null, null) as listed
    ) as with_place
    where with_place.place is not null
    order by with_place.place ->> 'saved_at' desc
    limit 4
  ) as found;
  -- Step 3: "Chapter n of N" (or "Prologue") for every card.
  select coalesce(jsonb_object_agg(found.slug, jsonb_build_object('number', found.place -> 'number', 'total', found.place -> 'total',
    -- CALM-6: "of N" only while a last chapter is marked.
    'last_chapter_number', found.place -> 'last_chapter_number',
    -- CHAPTER-KINDS: the kind and the numbers among chapters only.
    'kind', found.place -> 'kind',
    'kind_number', found.place -> 'kind_number',
    'last_kind_number', found.place -> 'last_kind_number',
    -- Design books item 16: a chapter came out after the reader last read, so the cover shows a dot.
    'has_new_chapter', coalesce(found.last_chapter_published_at > (found.place ->> 'saved_at')::timestamptz, false)
    )), '{}'::jsonb)
  into places
  from (
    select stories.slug, stories.last_chapter_published_at, public.latest_place_json(stories.id) as place
    from public.library_entries
    join public.stories on stories.id = library_entries.story_id
    where library_entries.user_id = caller_id
  ) as found
  where found.place is not null;
  return jsonb_build_object('counts', counts, 'continue_reading', continuing, 'places', places);
end;
$$;

/**
 * my_discover_cards: Discover's cards for the caller (S1-E5-12): the latest unfinished story,
 * the latest draft chapter and whether they may write. The new chapter of "Chapter n is out" now
 * carries its kind and number among chapters, so a new epilogue is named (CHAPTER-KINDS).
 * Inputs: none. Returns: {continue_reading, draft, may_write}. Errors: insufficient_privilege
 * when signed out. Where it fits: src/features/discovery/api/discoverCards.ts.
 */
create or replace function public.my_discover_cards()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  continuing jsonb;
  draft jsonb;
begin
  if caller_id is null then
    raise exception 'Log in to see your cards.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 1: the unfinished story read most recently, among those the reader may still read.
  select jsonb_build_object(
      'story', public.story_card_json(found.id),
      'place', found.place,
      -- "Chapter n is out": the next readable chapter came out after the reader last read.
      'new_chapter_number', case when found.new_chapter_id is not null
        then (found.place ->> 'number')::integer + 1 end,
      -- CHAPTER-KINDS: the same chapter's kind and number among chapters.
      'new_chapter_kind', public.chapter_kind_place_json(found.new_chapter_id) -> 'kind',
      'new_chapter_kind_number', public.chapter_kind_place_json(found.new_chapter_id) -> 'kind_number')
  into continuing
  from (
    select with_place.id, with_place.place,
      (select later.id from public.chapters as later
       where later.code = with_place.place ->> 'next_code'
         and later.first_published_at > (with_place.place ->> 'saved_at')::timestamptz) as new_chapter_id
    from (
      select listed.id, public.latest_place_json(listed.id) as place
      from public.listed_stories('library', 'reading', null, null, null) as listed
    ) as with_place
  ) as found
  where found.place is not null
    -- A story read to the end of its last chapter is finished, not unfinished (95%, the same
    -- line the Library uses for a finished chapter: src/features/library/lib/places.ts).
    and not ((found.place ->> 'percent')::numeric >= 95 and found.place ->> 'next_code' is null)
  order by found.place ->> 'saved_at' desc
  limit 1;
  -- Step 2: the draft chapter saved most recently, in a story the member still has.
  select jsonb_build_object(
      'story_slug', stories.slug,
      'story_title', stories.title,
      'chapter_code', chapters.code,
      'title', chapters.draft_title,
      'number', (select count(*) from public.chapters as earlier
                 where earlier.story_id = chapters.story_id and earlier.deleted_at is null
                   and earlier.position <= chapters.position),
      -- CHAPTER-KINDS: a draft prologue says "Prologue", not "Chapter 1".
      'kind', chapters.kind,
      'kind_number', case when chapters.kind = 'chapter' then
        (select count(*) from public.chapters as earlier
         where earlier.story_id = chapters.story_id and earlier.deleted_at is null
           and earlier.kind = 'chapter' and earlier.position <= chapters.position) end,
      'word_count', chapters.word_count,
      'saved_at', chapters.updated_at)
  into draft
  from public.chapters
  join public.stories on stories.id = chapters.story_id and stories.deleted_at is null
  where chapters.user_id = caller_id and chapters.status = 'draft' and chapters.deleted_at is null
  order by chapters.updated_at desc
  limit 1;
  -- Step 3: the three answers together.
  return jsonb_build_object('continue_reading', continuing, 'draft', draft,
    'may_write', public.is_active_member());
end;
$$;

/*
 * notification_json: one notification as the screen draws it (S1-E7-01, E11), now with the
 * chapter's kind and number among chapters (CHAPTER-KINDS). Everything else is as in E11.
 * Who calls it: my_notifications() → useNotifications → notificationText.ts.
 */
CREATE OR REPLACE FUNCTION "public"."notification_json"("target" "public"."notifications") RETURNS "jsonb"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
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
    -- CHAPTER-KINDS: the chapter's kind and number among chapters, for "the prologue of …".
    'chapter', (select jsonb_build_object('code', chapters.code, 'title', chapters.published_title,
                  'position', chapters.position)
                  || coalesce(public.chapter_kind_place_json(chapters.id), '{}'::jsonb)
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
    -- E11: the comment itself, while it is still up, so the link opens the chapter at that
    -- comment (or reply) instead of at the top of the comments. Its ID is the comment's, never a
    -- person's (CLAUDE.md rule 15).
    'comment_id', (select comments.id from public.comments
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
$$;

