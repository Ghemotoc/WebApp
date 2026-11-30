-- premium2d_02_follow_series: what readers see of a series (PREMIUM-2d, board E41 and the
-- series page).
--
-- Story: PREMIUM-2d (Robert, 30 Nov 2026). Who calls it: the series page (public_series(),
-- follow_series()), the reader's Atlas (public_plan_json()) and the notification jobs.
-- What it adds:
-- - follows_series: who follows which series, so they hear about a new book and its chapters;
-- - follow_series() and series_follow_state(): Follow the series and Following;
-- - reader_series_of(): the series a book belongs to, for "From the series · <name>";
-- - series_shared_characters(): the series characters in every book, for "In every book";
-- - a trigger that tells followers when a book joins the series ('series_new_book');
-- - the new kind in the notification settings, and followers in new_chapter_audience().
-- Under-18 protection: a follower only hears about a book their age allows (rating_fits_band).

-- ---------------------------------------------------------------------------------------------
-- 1. follows_series
-- ---------------------------------------------------------------------------------------------
create table public.follows_series (
  id uuid primary key default gen_random_uuid(),
  -- The reader who follows (CLAUDE.md rule 15: the owner column is user_id).
  user_id uuid not null references public.profiles (id),
  series_id uuid not null references public.story_series (id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint follows_series_one_per_pair unique (user_id, series_id)
);

comment on table public.follows_series is 'kind: user_action
Who follows which series (PREMIUM-2d), so they hear about a new book and its new chapters.';

create index follows_series_series_id on public.follows_series (series_id);

create trigger follows_series_set_updated_at before update on public.follows_series
  for each row execute function public.set_updated_at();
create trigger follows_series_refuse_user_id_change before update on public.follows_series
  for each row execute function public.refuse_user_id_change('user_id');

alter table public.follows_series enable row level security;

-- Who: the follower only. Why: what someone follows is private; writers see no list of names.
-- Changes go through follow_series() only, so there is no insert, update or delete policy.
create policy follows_series_select_own on public.follows_series
  for select to authenticated using (user_id = (select auth.uid()));

grant select on public.follows_series to authenticated;

-- ---------------------------------------------------------------------------------------------
-- 2. follow_series()
-- ---------------------------------------------------------------------------------------------
/**
 * Follow the series / Following on the series page (PREMIUM-2d).
 *
 * @param series_slug - the series' address
 * @param should_follow - true to follow, false to stop
 * @returns {following}
 * Errors: insufficient_privilege when signed out or the account can't follow (account gate);
 *   no_data_found when the series isn't shown to this reader.
 */
create function public.follow_series(series_slug text, should_follow boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  target public.story_series;
begin
  -- Step 1: signed in.
  if caller_id is null then
    raise exception 'Log in to follow a series.' using errcode = 'insufficient_privilege';
  end if;
  select * into target from public.story_series where story_series.slug = follow_series.series_slug;
  -- Step 2: stopping always works, even on a series the reader can no longer see.
  if not should_follow then
    delete from public.follows_series
    where follows_series.series_id = target.id and follows_series.user_id = caller_id;
    return jsonb_build_object('following', false);
  end if;
  -- Step 3: the series as the series page shows it: shown to readers, not hidden by moderators,
  -- not by someone blocked, with at least one book this reader may see.
  if target.id is null or not target.shows_on_reader_page
     or public.is_moderated_away('story_series', target.id)
     or public.is_blocked_with(target.user_id)
     or not exists (select 1 from public.story_series_stories as books
                    where books.series_id = target.id and public.series_listed_book(books.story_id)) then
    raise exception 'There is no such series.' using errcode = 'no_data_found';
  end if;
  -- Step 4: the account gate, then follow; twice changes nothing.
  if not public.is_active_member() then
    raise exception 'Your account can''t follow anything right now.' using errcode = 'insufficient_privilege';
  end if;
  insert into public.follows_series (user_id, series_id) values (caller_id, target.id)
  on conflict on constraint follows_series_one_per_pair do nothing;
  return jsonb_build_object('following', true);
end;
$$;

comment on function public.follow_series(text, boolean) is
  'Follows or unfollows a series by its address (PREMIUM-2d).';
revoke all on function public.follow_series(text, boolean) from public, anon;
grant execute on function public.follow_series(text, boolean) to authenticated;

/**
 * Whether the reader follows a series, for the Follow the series button (PREMIUM-2d).
 *
 * @param series_slug - the series' address
 * @returns true or false, or null when the series isn't shown to this reader
 */
create function public.series_follow_state(series_slug text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.follows_series
                 where follows_series.series_id = series.id
                   and follows_series.user_id = (select auth.uid()))
  from public.story_series as series
  where series.slug = series_follow_state.series_slug
    and series.shows_on_reader_page
    and not public.is_moderated_away('story_series', series.id)
    and not public.is_blocked_with(series.user_id)
    and exists (select 1 from public.story_series_stories as books
                where books.series_id = series.id and public.series_listed_book(books.story_id));
$$;

comment on function public.series_follow_state(text) is
  'Whether the caller follows a series, or null when it isn''t shown to them (PREMIUM-2d).';
revoke all on function public.series_follow_state(text) from public;
grant execute on function public.series_follow_state(text) to anon, authenticated;

-- ---------------------------------------------------------------------------------------------
-- 3. reader_series_of()
-- ---------------------------------------------------------------------------------------------
/**
 * The series a book belongs to, as readers may see it, for "From the series · <name>" in the
 * reader's Atlas (PREMIUM-2d).
 *
 * @param target_story_id - the book
 * @returns {slug, name}, or null when the book is in no series or the series isn't shown
 */
create function public.reader_series_of(target_story_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('slug', series.slug, 'name', series.name)
  from public.story_series_stories as books
  join public.story_series as series on series.id = books.series_id
  where books.story_id = target_story_id
    and series.shows_on_reader_page
    and not public.is_moderated_away('story_series', series.id)
  limit 1;
$$;

comment on function public.reader_series_of(uuid) is
  'Internal: a book''s series as readers see it, or null (PREMIUM-2d).';
revoke all on function public.reader_series_of(uuid) from public, anon, authenticated;

-- ---------------------------------------------------------------------------------------------
-- 4. series_shared_characters()
-- ---------------------------------------------------------------------------------------------
/**
 * "In every book" on the series page (PREMIUM-2d): the series characters that appear in every
 * book this reader may see, from a book whose characters are public, and the book whose Atlas
 * "See the cast and places" opens.
 *
 * @param target_series_id - the series
 * @returns {characters: [{id, name}], atlasStorySlug} or null when no book shares its characters
 */
create function public.series_shared_characters(target_series_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with listed as (
    -- The books this reader may see, in the writer's order.
    select stories.id, stories.slug, books.position
    from public.story_series_stories as books
    join public.stories on stories.id = books.story_id
    where books.series_id = target_series_id and public.series_listed_book(stories.id)
  ),
  public_cast as (
    -- The listed books that show their characters to readers.
    select listed.* from listed
    join public.story_plans on story_plans.story_id = listed.id
    where 'characters' = any (story_plans.public_areas)
  ),
  shared as (
    -- Series characters made in a listed book and used by every other listed book, as long as
    -- they show (not private, not hidden by moderators, no spoiler past the reader's place).
    select characters.id, characters.name
    from public.story_characters as characters
    where characters.series_id = target_series_id
      and characters.story_id in (select public_cast.id from public_cast)
      and public.plan_item_shows(characters.id, characters.is_private,
                                 characters.show_from_chapter_id, false)
      and not exists (
        select 1 from listed
        where listed.id <> characters.story_id
          and not exists (select 1 from public.story_series_item_uses as uses
                          where uses.story_id = listed.id and uses.item_kind = 'character'
                            and uses.item_id = characters.id))
  )
  select case when exists (select 1 from shared) then jsonb_build_object(
    'characters', (select jsonb_agg(jsonb_build_object('id', shared.id, 'name', shared.name)
                                    order by shared.name) from shared),
    'atlasStorySlug', (select public_cast.slug from public_cast order by public_cast.position limit 1))
  end;
$$;

comment on function public.series_shared_characters(uuid) is
  'Internal: the series characters in every book a reader may see, for "In every book" (PREMIUM-2d).';
revoke all on function public.series_shared_characters(uuid) from public, anon, authenticated;

-- ---------------------------------------------------------------------------------------------
-- 5. A book joins: tell the series' followers
-- ---------------------------------------------------------------------------------------------
/**
 * Trigger: a book added to a series tells everyone who follows the series (PREMIUM-2d), when
 * the book is public, has a chapter to read and suits the follower's age. A book with nothing
 * published yet tells them with its first chapter instead (new_chapter_audience()).
 *
 * @returns the new row, unchanged
 */
create function public.notify_series_new_book()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  book public.stories;
  follower_id uuid;
begin
  -- Step 1: the book, only when readers can find it.
  select * into book from public.stories where stories.id = new.story_id;
  if book.id is null or book.deleted_at is not null or book.visibility <> 'public'
     or not public.story_has_readable_chapter(book.id)
     or public.is_moderated_away('story', book.id) then
    return new;
  end if;
  -- Step 2: the series, only when shown to readers.
  if not exists (select 1 from public.story_series
                 where story_series.id = new.series_id and story_series.shows_on_reader_page
                   and not public.is_moderated_away('story_series', story_series.id)) then
    return new;
  end if;
  -- Step 3: every follower the book's rating suits (rule 18); notify() skips blocks.
  for follower_id in
    select follows_series.user_id from public.follows_series
    where follows_series.series_id = new.series_id
      and follows_series.user_id <> book.user_id
      and public.rating_fits_band(book.rating, public.age_band_of(follows_series.user_id))
  loop
    perform public.notify(follower_id, 'series_new_book', book.user_id,
      jsonb_build_object('story_id', book.id, 'series_id', new.series_id));
  end loop;
  return new;
end;
$$;

comment on function public.notify_series_new_book() is
  'Internal trigger: a book joining a series notifies the series'' followers (PREMIUM-2d).';
revoke all on function public.notify_series_new_book() from public, anon, authenticated;

create trigger story_series_stories_notify_new_book after insert on public.story_series_stories
  for each row execute function public.notify_series_new_book();

-- ---------------------------------------------------------------------------------------------
-- 6. Redefinitions (each as it was, plus PREMIUM-2d)
-- ---------------------------------------------------------------------------------------------
/*
 * notification_category: as before, plus series_new_book under Stories (PREMIUM-2d).
 */
CREATE OR REPLACE FUNCTION public.notification_category(kind notification_kind)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select case kind
    when 'new_chapter' then 'stories'
    when 'new_follower' then 'follows'
    when 'moderation_decision' then 'staff'
    when 'report_outcome' then 'staff'
    when 'appeal_decided' then 'staff'
    when 'moderator_mail_reply' then 'staff'
    when 'tag_rejected' then 'staff'
    when 'age_check_decided' then 'staff'
    when 'age_check_18_invite' then 'staff'
    when 'parental_consent_agreed' then 'staff'
    when 'parental_consent_withdrawn' then 'staff'
    when 'login_method_added' then 'staff'
    when 'login_method_removed' then 'staff'
    when 'teacher_check_decided' then 'staff'
    when 'teacher_badge_removed' then 'staff'
    when 'data_export_ready' then 'staff'
    when 'stories_export_ready' then 'staff'
    when 'reading_reminder' then 'staff'
    when 'space_join_request' then 'follows'
    when 'space_join_approved' then 'follows'
    when 'customisation_change_requested' then 'staff'
    when 'certificate_issued' then 'staff'
    when 'class_archived' then 'staff'
    when 'story_changed_by_staff' then 'staff'
    when 'profile_changed_by_staff' then 'staff'
    when 'data_request_confirm' then 'staff'
    when 'data_request_extended' then 'staff'
    when 'data_request_copy_ready' then 'staff'
    when 'picture_opened_by_staff' then 'staff'
    when 'landing_entries_open' then 'stories'
    when 'live_session_soon' then 'stories'
    when 'rank_reached' then 'stories'
    when 'space_handover_offered' then 'follows'
    when 'space_moderator_invited' then 'follows'
    when 'story_featured' then 'stories'
    when 'spotlight_consent_agreed' then 'staff'
    when 'spotlight_consent_withdrawn' then 'staff'
    when 'waitlist_admitted' then 'staff'
    when 'home_comment_invited' then 'staff'
    when 'account_unused_month' then 'staff'
    when 'account_unused_week' then 'staff'
    when 'account_unused_nudge' then 'staff'
    when 'account_unused_closed' then 'staff'
    when 'class_competition_won' then 'staff'
    when 'class_competition_results' then 'staff'
    when 'class_readers_choice' then 'staff'
    when 'comments_resumed' then 'stories'
    when 'story_completed' then 'stories'
    when 'series_new_book' then 'stories'
    else 'replies'
  end;
$function$
;

/*
 * default_email_delivery: as before, plus series_new_book in the daily digest (PREMIUM-2d).
 */
CREATE OR REPLACE FUNCTION public.default_email_delivery(kind notification_kind)
 RETURNS email_delivery
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select case kind
    when 'comment_reply' then 'instant'
    when 'new_chapter' then 'daily'
    when 'story_completed' then 'daily'
    when 'series_new_book' then 'daily'
    when 'comment_on_chapter' then 'daily'
    when 'new_follower' then 'daily'
    when 'comment_reactions' then 'off'
  end::public.email_delivery;
$function$
;

/*
 * email_delivery_for: as before; series_new_book follows the reader's choice for new chapters (PREMIUM-2d).
 */
CREATE OR REPLACE FUNCTION public.email_delivery_for(target_user_id uuid, kind notification_kind)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select case
    when kind in ('moderation_decision', 'login_method_added', 'login_method_removed', 'class_archived',
                  'data_request_confirm', 'data_request_extended', 'data_request_copy_ready',
                  'picture_opened_by_staff', 'waitlist_admitted',
                  'account_unused_month', 'account_unused_week',
                  'account_unused_nudge', 'account_unused_closed') then 'required'
    else coalesce(
      (select settings.delivery from public.notification_email_settings as settings
       where settings.user_id = target_user_id
         -- BOOKS B06: "story finished" follows the reader's choice for new chapters, and so does
         -- a new book in a followed series (PREMIUM-2d).
         and settings.kind = case when email_delivery_for.kind in ('story_completed', 'series_new_book')
                                  then 'new_chapter'::public.notification_kind
                                  else email_delivery_for.kind end)::text,
      -- Design books S5: no instant email by default for a teenager; one digest a day instead.
      case
        when public.default_email_delivery(kind) = 'instant'
             and public.is_under_18_or_unknown(target_user_id) then 'daily'
        else public.default_email_delivery(kind)::text
      end)
  end;
$function$
;

/*
 * new_chapter_audience: as before, plus the followers of the book's series (PREMIUM-2d).
 */
CREATE OR REPLACE FUNCTION public.new_chapter_audience(target_story_id uuid)
 RETURNS SETOF uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  with story as (
    select stories.* from public.stories
    where stories.id = target_story_id and stories.visibility <> 'private'
  ),
  followers as (
    select follows_users.user_id from public.follows_users, story
    where follows_users.followed_user_id = story.user_id and story.visibility = 'public'
      and story.edition_of_story_id is null
    union
    select follows_stories.user_id from public.follows_stories, story
    where follows_stories.story_id = story.id
    union
    select follows_stories.user_id from public.follows_stories, story
    where story.edition_of_story_id is not null
      and follows_stories.story_id in (select public.story_family_ids(story.id))
    union
    -- PREMIUM-2d: the followers of a series hear about a new chapter of any of its books, when
    -- the series shows on the reader page and the book's rating fits their age (rule 18).
    select follows_series.user_id
    from public.follows_series, story, public.story_series_stories as books, public.story_series as series
    where books.story_id = story.id and series.id = books.series_id
      and follows_series.series_id = series.id and series.shows_on_reader_page
      and story.visibility = 'public'
      and not public.is_moderated_away('story_series', series.id)
      and public.rating_fits_band(story.rating, public.age_band_of(follows_series.user_id))
  )
  select followers.user_id from followers, story
  where followers.user_id <> story.user_id
    and (not story.class_only or exists (
      select 1 from public.space_members
      where space_members.space_id = story.class_space_id
        and space_members.user_id = followers.user_id
        and space_members.status = 'active'));
$function$
;

/*
 * public_plan_characters: as in PREMIUM-2b, plus from_series (PREMIUM-2d).
 */
CREATE OR REPLACE FUNCTION public.public_plan_characters(target_story_id uuid, areas text[], as_preview boolean)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select coalesce(jsonb_agg(public.public_character_json(characters, 'characters' = any (areas), as_preview)
      -- PREMIUM-2d: readers see "From the series" on a series character.
      || jsonb_build_object('from_series', characters.series_id is not null)
      order by lower(characters.name), characters.created_at), '[]'::jsonb)
  from public.book_characters(target_story_id) as characters
  where areas && array['characters', 'relationship_map', 'family_tree']
    and public.plan_item_shows(characters.id, characters.is_private, characters.show_from_chapter_id, as_preview);
$function$
;

/*
 * public_plan_bible: as in PREMIUM-2b, plus from_series on each entry (PREMIUM-2d).
 */
CREATE OR REPLACE FUNCTION public.public_plan_bible(target_story_id uuid, areas text[], as_preview boolean)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select coalesce(jsonb_agg(section_json order by section_position), '[]'::jsonb) from (
    select sections.position as section_position,
      jsonb_build_object('id', sections.id, 'preset', sections.preset, 'name', sections.name,
        'entries', jsonb_agg(jsonb_build_object('id', entries.id, 'title', entries.title,
            'tags', to_jsonb(entries.tags), 'body', entries.body,
            -- PREMIUM-2d: readers see "From the series" on a series entry.
            'from_series', entries.series_id is not null,
            'show_from', public.plan_guard_json(entries.show_from_chapter_id, as_preview))
          order by lower(entries.title), entries.created_at)) as section_json
    from public.book_bible_sections(target_story_id) as sections
    join public.book_bible_entries(target_story_id) as entries on entries.section_id = sections.id
    where 'bible' = any (areas)
      and public.plan_item_shows(sections.id, sections.is_private, null, as_preview)
      and public.plan_item_shows(entries.id, entries.is_private, entries.show_from_chapter_id, as_preview)
    -- A section from the book's view has no key, so every column it shows is grouped on.
    group by sections.id, sections.position, sections.preset, sections.name) as shown_sections;
$function$
;

/*
 * public_plan_json: as in story 6.16, plus the book's series (PREMIUM-2d).
 */
CREATE OR REPLACE FUNCTION public.public_plan_json(target_story_id uuid, as_preview boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  areas text[];
  shown public.stories;
begin
  -- Step 1: the areas the writer made public, in the settings' order.
  select array(select area from unnest(public.plan_area_names()) as area
               where area = any (story_plans.public_areas))
    into areas
  from public.story_plans where story_plans.story_id = target_story_id;
  areas := coalesce(areas, '{}');
  -- Step 2: the story as this caller may see it (a title or cover staff hid is replaced).
  select (public.story_as_shown(stories)).* into shown
  from public.stories where stories.id = target_story_id;
  if shown.id is null then
    return null;
  end if;
  -- Step 3: the story's band, then each area's items that show.
  return jsonb_build_object(
    'story', jsonb_build_object(
      'id', shown.id, 'slug', shown.slug, 'title', shown.title,
      'cover', jsonb_build_object('kind', shown.cover_kind, 'design', shown.cover_design,
        'background', shown.cover_background, 'accent', shown.cover_accent,
        -- CALM-4: how the cover is drawn and the title's font.
        'style', shown.cover_style, 'title_font', shown.cover_title_font),
      -- The pen name, else the username; never the user ID (rule 15).
      'writer_name', (select public.story_writer_name(shown.id, profiles.handle, profiles.pen_name)
                      from public.profiles where profiles.id = shown.user_id),
      -- Story 6.16: the byline links to the writer's profile; a classic's real author has none.
      'writer_handle', (select profiles.handle from public.profiles
                        where profiles.id = shown.user_id and shown.classic_author_id is null)),
    -- PREMIUM-2d: the series the book is in, for "From the series · <name>", when readers may
    -- see the series.
    'series', public.reader_series_of(shown.id),
    'areas', to_jsonb(areas),
    'characters', public.public_plan_characters(shown.id, areas, as_preview),
    'fields', public.public_plan_fields(shown.id, areas, as_preview),
    'relationships', public.public_plan_relationships(shown.id, areas, as_preview),
    'sections', public.public_plan_bible(shown.id, areas, as_preview),
    'events', public.public_plan_events(shown.id, areas, as_preview),
    'chapters', coalesce((
      select jsonb_agg(jsonb_build_object('code', chapters.code, 'title', chapters.published_title)
        order by chapters.position)
      from public.chapters
      where chapters.story_id = shown.id and public.chapter_is_readable(chapters.id)), '[]'::jsonb));
end;
$function$
;

/*
 * public_series: as in PREMIUM-2a, plus firstChapterCode and inEveryBook (PREMIUM-2d).
 */
CREATE OR REPLACE FUNCTION public.public_series(series_slug text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
      -- PREMIUM-2d: the first chapter a reader may open, for Start reading and Read again.
      'firstChapterCode', (select chapters.code from public.chapters
                           where chapters.story_id = numbered.id and public.chapter_is_readable(chapters.id)
                             and chapters.translation_of_chapter_id is null
                           order by chapters.position limit 1),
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
    'isMine', target.user_id = (select auth.uid()),
    -- PREMIUM-2d: Follow the series, and "In every book".
    'inEveryBook', public.series_shared_characters(target.id));
end;
$function$
;

/*
 * data_export_tables: as before, plus follows_series (PREMIUM-2d).
 */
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
    ('story_series_item_uses', true, null),
    ('story_tags', true, null),
    ('teacher_checks', true, null),
    ('topic_follows', true, null),
    ('username_approvals', false, 'a moderator''s note that a name was refused by mistake; the name itself is in the profile'),
    ('waitlist_entries', true, null),
    ('writer_spotlights', true, null),
    ('writing_days', true, null),
    ('writer_ranks', false, 'worked out from the person''s published chapters, which are in the export; the rank itself shows on the profile');
$function$
;

/*
 * account_deletion_rules: as before, plus follows_series (PREMIUM-2d).
 */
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
    ('follows_series', 'delete', 1, null),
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
    ('story_series_item_uses', 'delete', 1, null),
    ('story_tags', 'own_step', 0, 'deleted with their story, unless the story is kept for a case'),
    ('teacher_checks', 'delete', 1, null),
    ('topic_follows', 'delete', 1, null),
    ('username_approvals', 'delete', 1, null),
    ('waitlist_entries', 'delete', 1, null),
    ('writer_ranks', 'delete', 1, null),
    ('writer_spotlights', 'delete', 1, null),
    ('writing_days', 'delete', 1, null);
$function$
;

