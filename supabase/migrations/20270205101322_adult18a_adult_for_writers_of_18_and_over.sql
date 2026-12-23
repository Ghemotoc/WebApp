/**
 * ADULT-18a: only writers of 18 and over may choose 18+ (Adult), for a story or for one chapter.
 * SHELF-18: only members of 18 and over have public bookshelves (section 4).
 *
 * Why: Robert, 22 Dec 2026, 23:36 UTC: "Only over-18s can access it. Anybody under 18 cannot." It
 * replaces the part of 2 Nov 2026 (ADMIN-2e1) that let writers of 16 and 17 rate a story 18+.
 *
 * What it does, for new choices only (nothing that exists is hidden here; that is ADULT-18b):
 * - writer_may_give_rating(): the one place that says which rating a writer's age allows. An
 *   unknown age counts as under 18. It is code, not a staff setting, so no click can lower it;
 * - a story can't be rated 18+, and an 18+ story, or one with an 18+ chapter out, can't be opened to
 *   more readers, by a writer under 18 (the trigger on stories);
 * - one chapter or poem can't be rated above what the writer's age allows (set_chapter_rating(),
 *   which had no check by age at all);
 * - an 18+ chapter can't be published or scheduled by them while the story isn't private.
 * Classics are outside the rule: the classics account is ours and has no age.
 *
 * Who calls it: create_story(), update_my_story(), set_my_story_visibility() and the staff tools
 *   reach the trigger; the chapter editor calls the three chapter functions.
 * Undo: put back story_rating_fits_writer() and its trigger from 20261220100001,
 *   set_chapter_rating() from 20270205101013, publish_chapter() and schedule_chapter() from
 *   20270205100552 and publish_due_chapters() from 20261024100001. No story or chapter was changed.
 *   The shelves this file makes private are listed in the audit log (reading_lists.made_private).
 */

/* ---------- 1. The rule ---------- */

/**
 * writer_may_give_rating: whether a writer's age lets them give a rating.
 * Input: writer_id, the story's owner; wanted, the rating. Returns: true when they may.
 * Rule: under 16, All ages and 13+ (Robert, 2 Nov 2026, 08:50); 18+ only from 18 (Robert, 22 Dec
 *   2026, 23:36 UTC), so an unknown age may not give 18+. An unknown age may still give 16+, as
 *   before: the account gate keeps such accounts read-only.
 * Internal: story_rating_fits_writer(), set_chapter_rating() and is_adult_chapter_refused().
 */
create function public.writer_may_give_rating(writer_id uuid, wanted public.story_rating)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when wanted in ('all_ages', '13_plus') then true
    -- The classics account publishes public-domain works and has no age.
    when exists (
      select 1 from public.profiles
      where profiles.id = writer_id
        and profiles.handle = (public.setting_value('classics_account_handle') #>> '{}')) then true
    when wanted = '16_plus' then public.age_band_of(writer_id) not in ('under_13', '13_to_15')
    else public.age_band_of(writer_id) = '18_plus'
  end;
$$;

comment on function public.writer_may_give_rating(uuid, public.story_rating) is
  'Internal: whether a writer''s age allows a rating; 18+ needs 18 and over, unknown is no (ADULT-18a).';
revoke execute on function public.writer_may_give_rating(uuid, public.story_rating) from public, anon, authenticated;

/**
 * chapter_own_rating_shown: the rating a chapter carries by itself, above its story's: its own, or
 *   the own rating of the chapter it translates when that is higher (a translation keeps none).
 * Input: chapter, the row. Returns: the rating, or null when neither has one.
 * Internal: story_rating_fits_writer() and is_adult_chapter_refused().
 */
create function public.chapter_own_rating_shown(chapter public.chapters)
returns public.story_rating
language sql
stable
security definer
set search_path = ''
as $$
  -- greatest() leaves out a null, so one rating is enough.
  select greatest(chapter.own_rating, (
    select originals.own_rating from public.chapters as originals
    where originals.id = chapter.translation_of_chapter_id));
$$;

comment on function public.chapter_own_rating_shown(public.chapters) is
  'Internal: a chapter''s own rating, or that of the chapter it translates when higher; null when neither has one (ADULT-18a).';
revoke execute on function public.chapter_own_rating_shown(public.chapters) from public, anon, authenticated;

/**
 * story_has_adult_chapter_out: whether a story has a published chapter that is 18+ by itself.
 * Input: target_story_id. Returns: true when one is out.
 * Internal: story_rating_fits_writer().
 */
create function public.story_has_adult_chapter_out(target_story_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.chapters
    where chapters.story_id = target_story_id
      and chapters.status = 'published'
      and chapters.deleted_at is null
      and public.chapter_own_rating_shown(chapters) = '18_plus');
$$;

comment on function public.story_has_adult_chapter_out(uuid) is
  'Internal: whether a story has a published chapter that is 18+ by itself (ADULT-18a).';
revoke execute on function public.story_has_adult_chapter_out(uuid) from public, anon, authenticated;

/* ---------- 2. A whole story ---------- */

/**
 * story_rating_fits_writer: refuses a rating the writer is too young to give, and opening an 18+
 *   story they already have, or a story with an 18+ chapter out, to more readers.
 * Trigger: before insert or update of rating or visibility on stories.
 * A save that changes neither goes through, so a writer can still edit an 18+ story they made
 *   before the rule, or keep it private. The under-16 limit on 16+ stays as it was: every save.
 * Errors: check_violation with the hint "rating_too_high_for_age".
 */
create or replace function public.story_rating_fits_writer()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  is_new_choice boolean := true;
begin
  -- Step 1: under 16, never 16+ (Robert, 2 Nov 2026, 08:50).
  if new.rating = '16_plus' and not public.writer_may_give_rating(new.user_id, '16_plus') then
    raise exception 'A writer under 16 can rate a story All ages or 13+ only.'
      using errcode = 'check_violation', hint = 'rating_too_high_for_age';
  end if;
  -- Step 2: for 18+, only a new choice counts: a new story, a raised rating or more readers
  -- (the enum runs from public to private, so a smaller value means more readers).
  if tg_op = 'UPDATE' then
    is_new_choice := new.rating is distinct from old.rating or new.visibility < old.visibility;
  end if;
  if new.rating = '18_plus' and is_new_choice
     and not public.writer_may_give_rating(new.user_id, '18_plus') then
    raise exception 'Only a writer of 18 and over can publish an 18+ story.'
      using errcode = 'check_violation', hint = 'rating_too_high_for_age';
  end if;
  -- Step 3: a story with a lower rating can hold one 18+ chapter that is already out, so opening it
  -- to more readers is refused too. A draft or scheduled one is stopped when it would go out.
  if tg_op = 'UPDATE' and new.visibility < old.visibility
     and public.story_has_adult_chapter_out(new.id)
     and not public.writer_may_give_rating(new.user_id, '18_plus') then
    raise exception 'Only a writer of 18 and over can publish an 18+ chapter.'
      using errcode = 'check_violation', hint = 'rating_too_high_for_age';
  end if;
  return new;
end;
$$;

comment on function public.story_rating_fits_writer() is
  'Trigger: 16+ from 16, 18+ from 18, and no opening an 18+ story, or one with an 18+ chapter out, to more readers under 18 (Robert, 2 Nov and 22 Dec 2026).';

drop trigger stories_rating_fits_writer on public.stories;
create trigger stories_rating_fits_writer
  before insert or update of rating, visibility on public.stories
  for each row execute function public.story_rating_fits_writer();

/* ---------- 3. One chapter ---------- */

/**
 * is_adult_chapter_refused: whether a chapter may not go out because it is 18+ and its writer
 *   isn't 18 and over. A private story is let through: only its writer opens it.
 * Input: chapter, the row. Returns: true when it must not be published or scheduled.
 * Internal: publish_chapter(), schedule_chapter() and publish_due_chapters().
 */
create function public.is_adult_chapter_refused(chapter public.chapters)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.stories
    where stories.id = chapter.story_id
      and stories.visibility <> 'private'
      and greatest(stories.rating, public.chapter_own_rating_shown(chapter)) = '18_plus'
      and not public.writer_may_give_rating(stories.user_id, '18_plus'));
$$;

comment on function public.is_adult_chapter_refused(public.chapters) is
  'Internal: true for an 18+ chapter of a story that isn''t private by a writer not known to be 18 and over (ADULT-18a).';
revoke execute on function public.is_adult_chapter_refused(public.chapters) from public, anon, authenticated;

/**
 * set_chapter_rating: gives one chapter or poem its own rating, the book's or higher (board D15,
 *   NEWLOOK-7b). New in ADULT-18a: never higher than the writer's age allows.
 * Input: chapter_code; new_rating (null, or the book's own, for "Same as the book").
 * Returns: 'ok', 'not_found', 'below_book' or 'too_high_for_age'.
 * Errors: insufficient_privilege when signed out.
 */
create or replace function public.set_chapter_rating(chapter_code text, new_rating story_rating)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
as $$
declare
  caller_id uuid := (select auth.uid());
  book_rating public.story_rating;
begin
  if caller_id is null then
    raise exception 'Sign in to change a chapter.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 1: the caller's own live chapter and its book's rating.
  select stories.rating into book_rating
  from public.chapters join public.stories on stories.id = chapters.story_id
  where chapters.code = chapter_code and chapters.user_id = caller_id and chapters.deleted_at is null;
  if not found then
    return 'not_found';
  end if;
  -- Step 2: the same as the book or higher, never lower.
  if new_rating is not null and new_rating < book_rating then
    return 'below_book';
  end if;
  -- Step 3 (ADULT-18a): the same limits by age as a whole story, unless it only goes back to the book's.
  if new_rating > book_rating and not public.writer_may_give_rating(caller_id, new_rating) then
    return 'too_high_for_age';
  end if;
  update public.chapters
  set own_rating = case when new_rating is null or new_rating = book_rating then null else new_rating end,
      updated_at = now()
  where chapters.code = chapter_code and chapters.user_id = caller_id and chapters.deleted_at is null;
  return 'ok';
end;
$$;

/**
 * publish_chapter: puts the writer's own chapter out now (S1-E3-03, CALM-6, board D06). New in
 *   ADULT-18a: answers 'adult_needs_18' for an 18+ chapter by a writer under 18.
 */
create or replace function public.publish_chapter(chapter_code text, as_last boolean DEFAULT false, tell_followers boolean DEFAULT true)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
as $$
declare
  chapter public.chapters := public.my_live_chapter(chapter_code);
  refusal text := public.chapter_gate_outcome(chapter);
begin
  -- Step 1: the caller's own live chapter, a draft or scheduled one with words in it.
  if refusal is not null then
    return jsonb_build_object('outcome', refusal);
  end if;
  if chapter.status = 'published' then
    return jsonb_build_object('outcome', 'wrong_state');
  end if;
  if btrim(chapter.draft_body) = '' then
    return jsonb_build_object('outcome', 'empty');
  end if;
  -- ADULT-18a: an 18+ chapter goes out only for a writer of 18 and over, unless the story is private.
  if public.is_adult_chapter_refused(chapter) then
    return jsonb_build_object('outcome', 'adult_needs_18');
  end if;
  -- TRANSLATE-1a: a translation goes out only after the chapter it translates.
  if chapter.translation_of_chapter_id is not null and not exists (
      select 1 from public.chapters as originals
      where originals.id = chapter.translation_of_chapter_id
        and originals.status = 'published' and originals.deleted_at is null) then
    return jsonb_build_object('outcome', 'original_not_published');
  end if;
  -- Step 2 (CALM-6): the mark only fits a chapter with nothing out or scheduled after it.
  if as_last then
    if public.has_chapter_out_after(chapter.story_id, chapter.position) then
      return jsonb_build_object('outcome', 'not_last');
    end if;
    perform public.mark_chapter_last(chapter);
  end if;
  -- Step 3 (board D06): the writer's "Tell followers" choice, read by chapter_publish_now().
  update public.chapters set tell_followers = coalesce(publish_chapter.tell_followers, true)
  where chapters.id = chapter.id;
  -- Step 4: out now; a marked chapter turns the story Completed (chapter_publish_now()).
  perform public.chapter_publish_now(chapter);
  -- Step 5 (CALM-6, step 7): a chapter out after the marked one takes that mark off.
  perform public.check_last_chapter_mark(chapter.story_id);
  return jsonb_build_object('outcome', 'ok', 'published_at', now());
end;
$$;

/**
 * schedule_chapter: schedules the writer's own chapter (S1-E3-03, CALM-6, board D06). New in
 *   ADULT-18a: answers 'adult_needs_18' for an 18+ chapter by a writer under 18.
 */
create or replace function public.schedule_chapter(chapter_code text, publish_at timestamp with time zone, as_last boolean DEFAULT false, tell_followers boolean DEFAULT true)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
as $$
declare
  chapter public.chapters := public.my_live_chapter(chapter_code);
  refusal text := public.chapter_gate_outcome(chapter);
begin
  -- Step 1: the caller's own live chapter, not yet out, with words in it and a time ahead.
  if refusal is not null then
    return jsonb_build_object('outcome', refusal);
  end if;
  if chapter.status = 'published' then
    return jsonb_build_object('outcome', 'wrong_state');
  end if;
  if btrim(chapter.draft_body) = '' then
    return jsonb_build_object('outcome', 'empty');
  end if;
  -- ADULT-18a: an 18+ chapter goes out only for a writer of 18 and over, unless the story is private.
  if public.is_adult_chapter_refused(chapter) then
    return jsonb_build_object('outcome', 'adult_needs_18');
  end if;
  if publish_at is null or publish_at <= now() or publish_at > now() + interval '1 year' then
    return jsonb_build_object('outcome', 'bad_time');
  end if;
  -- TRANSLATE-1a: a translation goes out only after the chapter it translates.
  if chapter.translation_of_chapter_id is not null and not exists (
      select 1 from public.chapters as originals
      where originals.id = chapter.translation_of_chapter_id
        and originals.status = 'published' and originals.deleted_at is null) then
    return jsonb_build_object('outcome', 'original_not_published');
  end if;
  -- Step 2 (CALM-6): the mark only fits a chapter with nothing out or scheduled after it.
  if as_last then
    if public.has_chapter_out_after(chapter.story_id, chapter.position) then
      return jsonb_build_object('outcome', 'not_last');
    end if;
    perform public.mark_chapter_last(chapter);
  end if;
  -- Step 3: scheduled, with the "Tell followers" choice kept for publish_due_chapters().
  update public.chapters set status = 'scheduled', scheduled_for = publish_at,
    tell_followers = coalesce(schedule_chapter.tell_followers, true)
  where chapters.id = chapter.id;
  -- Step 4 (CALM-6, step 7): a chapter scheduled after the marked one takes that mark off.
  perform public.check_last_chapter_mark(chapter.story_id);
  return jsonb_build_object('outcome', 'ok', 'scheduled_for', publish_at);
end;
$$;

/**
 * publish_due_chapters: the scheduled job that puts due chapters out (S1-E3-03). New in ADULT-18a:
 *   an 18+ chapter of a writer under 18 stays scheduled instead.
 * Returns: how many went out.
 */
create or replace function public.publish_due_chapters()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
as $$
declare
  due public.chapters;
  published_count integer := 0;
begin
  for due in
    select chapters.* from public.chapters
    join public.stories on stories.id = chapters.story_id
    where chapters.status = 'scheduled'
      and chapters.scheduled_for <= now()
      and chapters.deleted_at is null
      and stories.deleted_at is null
      and public.account_state(chapters.user_id) = 'active'
      -- ADULT-18a: one scheduled before the rule waits until its writer may publish it.
      and not public.is_adult_chapter_refused(chapters)
    order by chapters.scheduled_for
    for update of chapters skip locked
  loop
    perform public.chapter_publish_now(due);
    published_count := published_count + 1;
  end loop;
  return published_count;
end;
$$;

comment on function public.set_chapter_rating(text, public.story_rating) is
  'Gives the caller''s own chapter its own rating, the book''s or higher and never above what the writer''s age allows: ok | not_found | below_book | too_high_for_age (board D15, ADULT-18a).';
comment on function public.publish_chapter(text, boolean, boolean) is
  'Puts the caller''s own chapter live now, as the last when as_last, telling followers unless tell_followers is false: {outcome: ok | not_active | not_found | empty | wrong_state | adult_needs_18 | original_not_published | not_last} (S1-E3-03, CALM-6, board D06, ADULT-18a).';
comment on function public.schedule_chapter(text, timestamptz, boolean, boolean) is
  'Schedules the caller''s own draft chapter, as the last when as_last, keeping the Tell followers choice: {outcome: ok | not_active | not_found | empty | wrong_state | adult_needs_18 | bad_time | original_not_published | not_last} (S1-E3-03, CALM-6, board D06, ADULT-18a).';

/* ---------- 4. Bookshelves (SHELF-18) ---------- */

/**
 * reading_list_is_public: whether a bookshelf is public today: its owner made it public and is
 *   18 or over. An unknown age counts as under 18.
 * Rule (Robert, 4 Dec 2026, 11:17 UTC): bookshelves are private by default, "with no switch under
 *   18 and nothing turning public on its own at 18".
 * Input: target, the row. Returns: true when other people may see it.
 * Internal: reading_list_is_visible(), reading_list_is_searchable(), profile_activity() and
 *   profile_bookshelves(). No one else reads is_public for other people.
 */
create function public.reading_list_is_public(target public.reading_lists)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select target.is_public and public.age_band_of(target.user_id) = '18_plus';
$$;

comment on function public.reading_list_is_public(public.reading_lists) is
  'Internal: a bookshelf its owner made public, and only while the owner is known to be 18 or over (SHELF-18).';
revoke execute on function public.reading_list_is_public(public.reading_lists) from public, anon, authenticated;

/**
 * update_reading_list: renames the caller's own bookshelf or changes who sees it (GAPS-6). New in
 *   SHELF-18: refuses to make one public under 18 or at an unknown age, hint "public_needs_18".
 */
create or replace function public.update_reading_list(list_id uuid, new_name text DEFAULT NULL::text, make_public boolean DEFAULT NULL::boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
as $$
declare
  caller_id uuid := (select auth.uid());
  target public.reading_lists;
  clean_name text;
  will_be_public boolean;
begin
  -- Step 1: signed in, and one change to this person's lists at a time.
  if caller_id is null then
    raise exception 'Log in to change a reading list.' using errcode = 'insufficient_privilege';
  end if;
  perform pg_advisory_xact_lock(hashtext('reading_lists:' || caller_id::text));
  select * into target from public.reading_lists
  where id = list_id and user_id = caller_id and deleted_at is null;
  if not found then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: the name, when it changes: valid, and not another of the caller's lists' (a list may
  -- change its own capitals).
  clean_name := case when new_name is null then target.name else public.clean_reading_list_name(new_name) end;
  if exists (select 1 from public.reading_lists
             where user_id = caller_id and deleted_at is null and id <> target.id
               and lower(name) = lower(clean_name)) then
    raise exception 'You already have a list with that name.'
      using errcode = 'check_violation', hint = 'name_taken';
  end if;
  -- Step 3: a public list needs an active account.
  will_be_public := coalesce(make_public, target.is_public);
  if will_be_public and (make_public is true or new_name is not null) and not public.is_active_member() then
    raise exception 'Your account can''t make a list public right now.'
      using errcode = 'insufficient_privilege', hint = 'not_active';
  end if;
  -- Step 4 (SHELF-18): only a member of 18 and over makes a bookshelf public.
  if make_public is true and public.age_band_of(caller_id) <> '18_plus' then
    raise exception 'Bookshelves can be public from 18.'
      using errcode = 'check_violation', hint = 'public_needs_18';
  end if;
  -- Step 5: save.
  update public.reading_lists set name = clean_name, is_public = will_be_public where id = target.id;
  return jsonb_build_object('outcome', 'ok', 'name', clean_name, 'is_public', will_be_public);
end;
$$;

/** reading_list_is_visible: whether the caller may open a bookshelf (GAPS-6); public means reading_list_is_public() since SHELF-18. */
create or replace function public.reading_list_is_visible(target reading_lists)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
as $$
  select target.deleted_at is null
    and (
      target.user_id = (select auth.uid())
      or (public.reading_list_is_public(target)
          and not public.is_moderated_away('reading_list', target.id)
          and not public.is_blocked_with(target.user_id))
    );
$$;

/** reading_list_is_searchable: whether search engines may list a bookshelf; public means reading_list_is_public() since SHELF-18. */
create or replace function public.reading_list_is_searchable(target_list_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
as $$
  select coalesce((
    select public.reading_list_is_public(reading_lists) and reading_lists.deleted_at is null
      and not public.is_moderated_away('reading_list', reading_lists.id)
      and public.profile_is_searchable(reading_lists.user_id)
      and exists (select 1 from public.reading_list_stories
                  where reading_list_stories.list_id = reading_lists.id
                    and public.story_is_searchable(reading_list_stories.story_id))
    from public.reading_lists where reading_lists.id = target_list_id), false);
$$;

/** profile_activity: a writer's profile numbers; public shelves are counted by reading_list_is_public() since SHELF-18. */
create or replace function public.profile_activity(wanted_handle text, wanted_language text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
as $$
declare
  writer public.profiles;
begin
  -- Step 1: the live profile behind the username, shown to this caller.
  select * into writer from public.profile_for_handle(wanted_handle);
  if not found or not public.profile_is_shown_to_caller(writer) then
    return null;
  end if;
  -- Step 2: the numbers and lines, each limited to what the caller may see.
  return jsonb_build_object(
    'following', (select count(*) from public.follows_users
      join public.profiles as followed on followed.id = follows_users.followed_user_id
      where follows_users.user_id = writer.id and followed.deleted_at is null),
    'public_bookshelves', (select count(*) from public.reading_lists
      where reading_lists.user_id = writer.id and public.reading_list_is_public(reading_lists)
        and public.reading_list_is_visible(reading_lists)),
    'post_count', (select count(*) from public.forum_posts
      join public.forum_threads on forum_threads.id = forum_posts.thread_id
      where forum_posts.user_id = writer.id
        and public.forum_thread_is_shown(forum_threads)
        and public.forum_post_state_for_caller(forum_posts) = 'live'),
    'recent_posts', public.profile_recent_posts_json(writer.id, wanted_language, 3),
    'spaces', (select coalesce(jsonb_agg(jsonb_build_object('name', spaces.name, 'slug', spaces.slug)
        order by spaces.name), '[]'::jsonb)
      from public.spaces
      where spaces.user_id = writer.id and spaces.kind = 'open' and spaces.archived_at is null
        and public.space_card_visible(spaces)));
end;
$$;

/** profile_bookshelves: a writer's public shelves, by reading_list_is_public() since SHELF-18. */
create or replace function public.profile_bookshelves(wanted_handle text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
as $$
declare
  writer public.profiles;
begin
  -- Step 1: the live profile behind the username, shown to this caller.
  select * into writer from public.profile_for_handle(wanted_handle);
  if not found or not public.profile_is_shown_to_caller(writer) then
    return null;
  end if;
  -- Step 2: the public bookshelves the caller may see.
  return (
    select coalesce(jsonb_agg(public.reading_list_json(reading_lists)
      order by reading_lists.updated_at desc, reading_lists.id), '[]'::jsonb)
    from public.reading_lists
    where reading_lists.user_id = writer.id and public.reading_list_is_public(reading_lists)
      and public.reading_list_is_visible(reading_lists));
end;
$$;

/*
 * The shelves that are public today and belong to members known to be under 18 become private, so
 * none turns public by itself on an 18th birthday. An unknown age changes nothing here: the
 * functions above already hide the shelf from others.
 * Before the change, one audit row a shelf records it (the undo; no name of the shelf is kept).
 */
insert into public.audit_log (actor, action, target_type, target_id, target_user_id, reason, before_values, after_values)
select 'system', 'reading_lists.made_private', 'reading_lists', reading_lists.id::text, reading_lists.user_id,
  'SHELF-18: bookshelves are private under 18 (Robert, 4 Dec 2026).',
  jsonb_build_object('is_public', true), jsonb_build_object('is_public', false)
from public.reading_lists
where reading_lists.is_public and public.age_band_of(reading_lists.user_id) in ('under_13', '13_to_15', '16_to_17');

update public.reading_lists set is_public = false
where reading_lists.is_public and public.age_band_of(reading_lists.user_id) in ('under_13', '13_to_15', '16_to_17');
