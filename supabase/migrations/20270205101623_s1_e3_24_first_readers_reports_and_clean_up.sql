/*
 * Migration: first readers in reports, the Inbox, the data copy and the clean-up (story S1-E3-24;
 * the rules are from Vera, PRIVACY, and Nora, SAFETY, 28 Dec 2026).
 *
 * What it adds:
 * 1. Two branches, shared_draft and first_reader_answer, in every function that knows the reportable
 *    kinds. A report closes the chapter between those two people; a copy that staff hide ends the share.
 * 2. The two notifications. They hold no chapter, no question and no answer, and no email is sent.
 * 3. An account that closes: its shares end the same day, and its rows go with the account.
 * 4. The data copy: each person gets their own part and never the other's.
 * 5. purge_first_readers(), a step of the nightly job (docs/retention.md).
 *
 * The long functions below are the ones from the schema with the lines marked S1-E3-24 added; nothing
 * else in them changed.
 * Tested in: supabase/tests/database/715-first-readers.test.sql and 716-first-readers-safety.test.sql.
 */

/* ---------- 1. Reports ---------- */

/**
 * How many people a copy was shared with. A number only: staff never see who they are (Nora, SAFETY).
 * Who calls it: shared_draft_content() and admin_case_shared_draft().
 */
create or replace function public.shared_draft_people_count(copy public.first_reader_copies)
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select count(*) from public.first_readers as readers
  where readers.chapter_id = copy.chapter_id
    and readers.created_at <= coalesce(copy.ended_at, 'infinity')
    and coalesce(readers.removed_at, 'infinity') >= copy.created_at;
$$;
comment on function public.shared_draft_people_count(public.first_reader_copies) is
  'Internal: how many people a first reader copy was shared with (S1-E3-24).';
revoke all on function public.shared_draft_people_count(public.first_reader_copies) from public, anon, authenticated;

create or replace function public.reportable_item_owner(item_type public.reportable_type, item_reference text) returns table(item_id uuid, owner_user_id uuid)
language plpgsql
stable
security definer
set search_path = ''
as $$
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
    -- S1-E3-24: a shared draft only for a reader who is asked now or pressed Read, while they have it and
    -- for 14 days after; for anyone else it doesn't exist.
    when 'shared_draft' then
      return query
        select copies.id, copies.user_id from public.first_reader_copies as copies
        where is_row_id and copies.id = item_reference::uuid
          and public.first_reader_may_report_copy((select auth.uid()), copies);
    -- S1-E3-24: an answer only for the writer it was sent to, for 14 days after it was deleted too.
    when 'first_reader_answer' then
      return query
        select answers.id, answers.user_id from public.first_reader_answers as answers
        where is_row_id and answers.id = item_reference::uuid
          and answers.writer_user_id = (select auth.uid())
          and public.first_reader_answer_state(answers) in ('shown', 'deleted');
  end case;
  if not found then
    raise exception 'There is no such % to report.', item_type using errcode = 'check_violation';
  end if;
end;
$$;

create or replace function public.reportable_item_summary(item_type public.reportable_type, item_id uuid) returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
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
    -- S1-E3-24: a draft that readers got before it was published, and an answer to one of its questions.
    -- The person who reported reads this line too (my_reports()). So it never holds how many people have
    -- the chapter, which readers don't know, or a word of an answer that its reader may have deleted
    -- (Vera, PRIVACY, 28 Dec 2026). Staff read both on the case page.
    when 'shared_draft' then
      select format('Shared draft: chapter %s of %s',
          coalesce(copies.chapter_place ->> 'kind_number', copies.chapter_place ->> 'kind'), copies.story_title)
        into summary from public.first_reader_copies as copies where copies.id = item_id;
    when 'first_reader_answer' then
      select format('Answer about chapter %s of %s',
          coalesce(answers.chapter_place ->> 'kind_number', answers.chapter_place ->> 'kind'), answers.story_title)
        into summary from public.first_reader_answers as answers where answers.id = item_id;
  end case;
  return coalesce(summary, '(gone)');
end;
$$;

/**
 * What staff see of a reported copy.
 * Returns: the story, the chapter's place, the text, the three questions, the rating, when it was shared
 *   and with how many people. Never who they are: only the reporter is named, by the report (Nora).
 * Where it fits: case_item_content().
 */
create or replace function public.shared_draft_content(copy_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('title', copies.chapter_title, 'story', copies.story_title,
    'chapter_position', (copies.chapter_place ->> 'position')::integer, 'text', copies.body,
    'questions', to_jsonb(copies.questions), 'rating', copies.rating, 'shared_at', copies.created_at,
    'ended_at', copies.ended_at,
    'people_count', public.shared_draft_people_count(copies))
  from public.first_reader_copies as copies where copies.id = copy_id;
$$;
comment on function public.shared_draft_content(uuid) is
  'Internal: a reported first reader copy as staff see it (S1-E3-24).';
revoke all on function public.shared_draft_content(uuid) from public, anon, authenticated;

/**
 * The facts of a reported copy that its text doesn't say: the rating, the day it was shared and how many
 * people have it (a number, never who they are; Nora, SAFETY).
 * Who calls it: the staff case page, for a shared_draft case. Same check as admin_case_embed().
 * Returns: the facts, or null when the case is about something else or the copy is deleted.
 * Raises: insufficient_privilege when the caller may not see the case.
 */
create or replace function public.admin_case_shared_draft(target_case_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  target public.cases;
begin
  select * into target from public.cases where id = target_case_id;
  if target.id is null or not public.staff_may('moderation', 'view') or not public.may_see_case(target.is_safeguarding) then
    raise exception 'You can''t see this case.' using errcode = 'insufficient_privilege';
  end if;
  if target.item_type <> 'shared_draft' then
    return null;
  end if;
  return (select jsonb_build_object('rating', copies.rating, 'shared_at', copies.created_at,
      'people_count', public.shared_draft_people_count(copies))
    from public.first_reader_copies as copies where copies.id = target.item_id);
end;
$$;
comment on function public.admin_case_shared_draft(uuid) is
  'Rating, day and number of people of a reported first reader copy, for the staff case page (S1-E3-24).';
revoke all on function public.admin_case_shared_draft(uuid) from public, anon;
grant execute on function public.admin_case_shared_draft(uuid) to authenticated;

/**
 * What staff see of a reported answer: the question, the answer, which chapter, and this reader's other
 * answers to the same copy as context. Not the chapter itself (Nora).
 */
create or replace function public.first_reader_answer_content(answer_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('question', reported.question, 'text', reported.body, 'story', reported.story_title,
    'chapter_position', (reported.chapter_place ->> 'position')::integer, 'created_at', reported.created_at,
    'other_answers', (select coalesce(jsonb_agg(jsonb_build_object('question', others.question, 'text', others.body)
        order by others.question_number), '[]')
      from public.first_reader_answers as others
      where others.sent_id = reported.sent_id and others.id <> reported.id))
  from public.first_reader_answers as reported where reported.id = answer_id;
$$;
comment on function public.first_reader_answer_content(uuid) is
  'Internal: a reported answer of a first reader as staff see it (S1-E3-24).';
revoke all on function public.first_reader_answer_content(uuid) from public, anon, authenticated;

create or replace function public.case_item_content(target public.cases) returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select case target.item_type
    when 'story' then (select jsonb_build_object('title', stories.title, 'blurb', stories.blurb,
        'created_at', stories.created_at) from public.stories where stories.id = target.item_id)
    when 'chapter' then (select jsonb_build_object('title', chapters.published_title, 'text', chapters.published_body,
        'first_published_at', chapters.first_published_at) from public.chapters where chapters.id = target.item_id)
    when 'comment' then (select jsonb_build_object('text', comments.body, 'created_at', comments.created_at)
        from public.comments where comments.id = target.item_id)
    when 'profile' then (select jsonb_build_object('handle', profiles.handle, 'pen_name', profiles.pen_name,
        'bio', profiles.bio, 'headline', profiles.headline, 'website_url', profiles.website_url)
        from public.profiles where profiles.id = target.item_id)
    when 'picture' then public.picture_item_content(target.item_id)
    when 'embed' then (select jsonb_build_object('service', chapter_embeds.service,
        'source_url', chapter_embeds.source_url, 'title', chapter_embeds.title,
        'author_name', chapter_embeds.author_name, 'added_at', chapter_embeds.created_at)
        from public.chapter_embeds where chapter_embeds.id = target.item_id)
    when 'atlas_item' then public.plan_item_content(target.item_id)
    -- The reported message's words, plus it and up to 20 before it as context (S1-E9-02).
    when 'message' then (select jsonb_build_object('text', messages.body, 'sent_at', messages.created_at,
        'context', public.message_with_context(messages.id))
        from public.messages where messages.id = target.item_id)
    -- A thread's title with its first post; a post's words, when it was written and edited, and
    -- its earlier versions (S1-E8-02 criterion 4).
    when 'forum_thread' then (select jsonb_build_object('title', forum_threads.title,
        'started_at', forum_threads.created_at,
        'text', (select first_post.body from public.forum_posts as first_post
                 where first_post.thread_id = forum_threads.id and first_post.post_number = 1))
        from public.forum_threads where forum_threads.id = target.item_id)
    when 'forum_post' then (select jsonb_build_object('text', forum_posts.body, 'number', forum_posts.post_number,
        'posted_at', forum_posts.created_at, 'edited_at', forum_posts.edited_at,
        'earlier_versions', (select coalesce(jsonb_agg(jsonb_build_object('text', revisions.body,
            'title', revisions.title, 'written_at', revisions.written_at) order by revisions.written_at), '[]'::jsonb)
          from public.forum_post_revisions as revisions where revisions.post_id = forum_posts.id))
        from public.forum_posts where forum_posts.id = target.item_id)
    -- A space's name, description and rules, as its page shows them (S1-E8-06).
    when 'space' then (select jsonb_build_object('name', spaces.name, 'description', spaces.description,
        'rules', spaces.rules, 'started_at', spaces.created_at)
        from public.spaces where spaces.id = target.item_id)
    -- A note with a request to join, with the space it was for (IDEA-20261102-9).
    when 'space_join_note' then (select jsonb_build_object('text', space_join_notes.note,
        'space', spaces.name, 'created_at', space_join_notes.created_at)
        from public.space_join_notes join public.spaces on spaces.id = space_join_notes.space_id
        where space_join_notes.id = target.item_id)
    -- A reading list's name, whether it is public and the titles in it (GAPS-6).
    when 'reading_list' then (select jsonb_build_object('name', reading_lists.name,
        'is_public', reading_lists.is_public, 'created_at', reading_lists.created_at,
        'stories', (select coalesce(jsonb_agg(stories.title order by entries.created_at), '[]'::jsonb)
          from public.reading_list_stories as entries
          join public.stories on stories.id = entries.story_id
          where entries.list_id = reading_lists.id))
        from public.reading_lists where reading_lists.id = target.item_id)
    -- A note with class points: its words, the points, the class and the chapter (S1-E8-13).
    when 'class_point_note' then (select jsonb_build_object('text', gifts.note, 'points', gifts.points,
        'class', spaces.name, 'story', stories.title, 'chapter_position', chapters.position,
        'created_at', gifts.created_at)
        from public.class_point_gifts as gifts
        join public.spaces on spaces.id = gifts.space_id
        join public.chapters on chapters.id = gifts.chapter_id
        join public.stories on stories.id = chapters.story_id
        where gifts.id = target.item_id)
    -- A teacher's private note to a pupil: its words, the points and the class (S1-E8-14).
    when 'class_teacher_note' then (select jsonb_build_object('text', marks.note, 'points', marks.points,
        'class', spaces.name, 'created_at', marks.created_at)
        from public.class_teacher_points as marks
        join public.spaces on spaces.id = marks.space_id
        where marks.id = target.item_id)
    -- A class competition: its name, dates, class and every criterion in full (S1-E8-15).
    when 'class_competition' then (select jsonb_build_object('name', competitions.name,
        'class', spaces.name, 'starts_on', competitions.starts_on, 'ends_on', competitions.ends_on,
        'criteria', public.class_competition_criteria_json(competitions.id),
        'created_at', competitions.created_at)
        from public.class_competitions as competitions
        join public.spaces on spaces.id = competitions.space_id
        where competitions.id = target.item_id)
    -- A series: its name (S1-E10-40; until now a reported series gave an empty evidence pack).
    when 'story_series' then (select jsonb_build_object('name', series.name, 'created_at', series.created_at)
        from public.story_series as series where series.id = target.item_id)
    -- S1-E3-24.
    when 'shared_draft' then public.shared_draft_content(target.item_id)
    when 'first_reader_answer' then public.first_reader_answer_content(target.item_id)
  end;
$$;

create or replace function public.case_item_words(item_type public.reportable_type, item_id uuid) returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(to_jsonb(array_remove(case item_type
    when 'profile' then (
      select array[public.kept_word_line('handle', profiles.handle), public.kept_word_line('pen_name', profiles.pen_name),
        public.kept_word_line('headline', profiles.headline), public.kept_word_line('bio', profiles.bio),
        public.kept_word_line('website_url', profiles.website_url), public.kept_word_line('signature', profiles.signature)]
      from public.profiles where profiles.id = case_item_words.item_id)
    when 'story' then (
      select array[public.kept_word_line('title', stories.title), public.kept_word_line('blurb', stories.blurb),
        public.kept_word_line('content_note', stories.content_note), public.kept_word_line('rating', stories.rating::text),
        public.kept_word_line('play_cast', (
          select string_agg(concat_ws(': ', role.value ->> 'name', nullif(role.value ->> 'note', '')), E'\n' order by role.ordinality)
          from jsonb_array_elements(stories.play_cast) with ordinality as role))]
      from public.stories where stories.id = case_item_words.item_id)
    when 'chapter' then (
      select array[public.kept_word_line('title', chapters.published_title), public.kept_word_line('text', chapters.published_body)]
      from public.chapters where chapters.id = case_item_words.item_id)
    when 'comment' then (
      select array[public.kept_word_line('text', comments.body)] from public.comments where comments.id = case_item_words.item_id)
    when 'message' then (
      -- The reported message and at most the 20 before it (S1-E9-02), oldest first.
      select array_agg(jsonb_build_object('field', 'message', 'words', message.value ->> 'text',
          'from_handle', message.value ->> 'from_handle', 'sent_at', message.value ->> 'sent_at',
          'is_reported', (message.value ->> 'is_reported')::boolean) order by message.ordinality)
      from jsonb_array_elements(public.message_with_context(case_item_words.item_id)) with ordinality as message)
    when 'forum_thread' then (
      select array[public.kept_word_line('title', threads.title), public.kept_word_line('text', (
          select first_post.body from public.forum_posts as first_post
          where first_post.thread_id = threads.id and first_post.post_number = 1))]
      from public.forum_threads as threads where threads.id = case_item_words.item_id)
    when 'forum_post' then (
      select array[public.kept_word_line('text', posts.body)] from public.forum_posts as posts where posts.id = case_item_words.item_id)
    when 'space' then (
      select array[public.kept_word_line('name', spaces.name), public.kept_word_line('description', spaces.description),
        public.kept_word_line('rules', spaces.rules), public.kept_word_line('welcome_note', spaces.welcome_note)]
      from public.spaces where spaces.id = case_item_words.item_id)
    when 'space_join_note' then (
      select array[public.kept_word_line('text', notes.note)]
      from public.space_join_notes as notes where notes.id = case_item_words.item_id)
    when 'class_point_note' then (
      select array[public.kept_word_line('text', gifts.note)]
      from public.class_point_gifts as gifts where gifts.id = case_item_words.item_id)
    when 'class_teacher_note' then (
      select array[public.kept_word_line('text', marks.note)]
      from public.class_teacher_points as marks where marks.id = case_item_words.item_id)
    when 'reading_list' then (
      select array[public.kept_word_line('name', lists.name), public.kept_word_line('stories', (
          select string_agg(stories.title, E'\n' order by entries.created_at, stories.id)
          from public.reading_list_stories as entries join public.stories on stories.id = entries.story_id
          where entries.list_id = lists.id))]
      from public.reading_lists as lists where lists.id = case_item_words.item_id)
    when 'class_competition' then (
      select array[public.kept_word_line('name', competitions.name), public.kept_word_line('criteria', (
          select string_agg(concat_ws(E'\n', criteria.label, nullif(criteria.description, ''),
              nullif(array_to_string(criteria.outcomes, E'\n'), '')), E'\n\n' order by criteria.position)
          from public.class_competition_criteria as criteria where criteria.competition_id = competitions.id))]
      from public.class_competitions as competitions where competitions.id = case_item_words.item_id)
    when 'story_series' then (
      select array[public.kept_word_line('name', series.name)]
      from public.story_series as series where series.id = case_item_words.item_id)
    when 'embed' then (
      select array[public.kept_word_line('title', embeds.title), public.kept_word_line('author_name', embeds.author_name),
        public.kept_word_line('link', embeds.source_url)]
      from public.chapter_embeds as embeds where embeds.id = case_item_words.item_id)
    when 'picture' then (
      -- The address only: never a second copy of a picture, its fingerprint or an IP address.
      select array[public.kept_word_line('file_address', pictures.bucket || '/' || pictures.path)]
      from public.picture_checks as pictures where pictures.id = case_item_words.item_id)
    when 'atlas_item' then public.atlas_item_words(case_item_words.item_id)
    -- S1-E3-24: the text the readers got with its questions, or the answer with its question.
    when 'shared_draft' then (
      select array[public.kept_word_line('title', copies.chapter_title), public.kept_word_line('text', copies.body),
        public.kept_word_line('questions', array_to_string(copies.questions, E'\n'))]
      from public.first_reader_copies as copies where copies.id = case_item_words.item_id)
    when 'first_reader_answer' then (
      -- The reader's other answers to the same copy are context (Nora, SAFETY, 28 Dec 2026).
      select array[public.kept_word_line('questions', answers.question), public.kept_word_line('text', answers.body),
        public.kept_word_line('other_answers', (
          select string_agg(others.question || E'\n' || others.body, E'\n\n' order by others.question_number)
          from public.first_reader_answers as others
          where others.sent_id = answers.sent_id and others.id <> answers.id))]
      from public.first_reader_answers as answers where answers.id = case_item_words.item_id)
  end, null)), '[]'::jsonb);
$$;

create or replace function public.case_item_is_deleted(item_type public.reportable_type, item_id uuid) returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select not case item_type
    when 'profile' then exists (select 1 from public.profiles where profiles.id = case_item_is_deleted.item_id and profiles.deleted_at is null)
    when 'story' then exists (select 1 from public.stories where stories.id = case_item_is_deleted.item_id and stories.deleted_at is null)
    when 'chapter' then exists (
      select 1 from public.chapters join public.stories on stories.id = chapters.story_id
      where chapters.id = case_item_is_deleted.item_id and chapters.deleted_at is null and stories.deleted_at is null)
    when 'comment' then exists (select 1 from public.comments where comments.id = case_item_is_deleted.item_id and comments.deleted_at is null)
    when 'message' then exists (select 1 from public.messages where messages.id = case_item_is_deleted.item_id and messages.deleted_at is null)
    when 'forum_thread' then exists (
      select 1 from public.forum_threads as threads where threads.id = case_item_is_deleted.item_id and threads.deleted_at is null)
    when 'forum_post' then exists (
      select 1 from public.forum_posts as posts where posts.id = case_item_is_deleted.item_id and posts.deleted_at is null)
    when 'space' then exists (select 1 from public.spaces where spaces.id = case_item_is_deleted.item_id and spaces.deleted_at is null)
    when 'space_join_note' then exists (
      select 1 from public.space_join_notes as notes where notes.id = case_item_is_deleted.item_id and notes.deleted_at is null)
    when 'reading_list' then exists (
      select 1 from public.reading_lists as lists where lists.id = case_item_is_deleted.item_id and lists.deleted_at is null)
    when 'class_point_note' then exists (
      select 1 from public.class_point_gifts as gifts where gifts.id = case_item_is_deleted.item_id and gifts.removed_at is null)
    when 'class_teacher_note' then exists (select 1 from public.class_teacher_points as marks where marks.id = case_item_is_deleted.item_id)
    when 'class_competition' then exists (
      select 1 from public.class_competitions as competitions where competitions.id = case_item_is_deleted.item_id)
    when 'story_series' then exists (select 1 from public.story_series as series where series.id = case_item_is_deleted.item_id)
    when 'embed' then exists (
      select 1 from public.chapter_embeds as embeds where embeds.id = case_item_is_deleted.item_id and embeds.deleted_at is null)
    when 'picture' then exists (
      select 1 from public.picture_checks as pictures
      join storage.objects on objects.bucket_id = pictures.bucket and objects.name = pictures.path
      where pictures.id = case_item_is_deleted.item_id and pictures.deleted_at is null)
    when 'atlas_item' then exists (select 1 from public.plan_item_row(case_item_is_deleted.item_id))
    -- S1-E3-24: a copy that is no longer shared, and an answer that either person deleted.
    when 'shared_draft' then exists (
      select 1 from public.first_reader_copies as copies where copies.id = case_item_is_deleted.item_id and copies.ended_at is null)
    when 'first_reader_answer' then exists (
      select 1 from public.first_reader_answers as answers
      where answers.id = case_item_is_deleted.item_id and public.first_reader_answer_gone_at(answers) = 'infinity')
  end;
$$;

create or replace function public.ban_reasons_json(statement_reference text) returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select public.statement_json(statements)
    || case when statements.item_type in ('message', 'space_join_note', 'class_point_note', 'class_teacher_note',
                                              -- Seen by a few people only (S1-E3-24).
                                              'shared_draft', 'first_reader_answer')
                 or (statements.ground_key in ('child_sexual_content', 'terrorism', 'authority_order')
                     and statements.item_type not in ('profile', 'story', 'chapter', 'picture'))
            then jsonb_build_object('item_summary', null,
              -- What the email may not name, it may not quote either (S1-E10-40).
              'kept_text_at', null, 'kept_text_words', null) else '{}'::jsonb end
  from public.statements_of_reasons as statements
  where statements.reference = statement_reference;
$$;

/** A report closes the chapter between the reporter and the reported person, and nobody else (Nora). */
create or replace function public.report_closes_first_reader()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  reported_chapter_id uuid;
begin
  if new.item_type = 'shared_draft' then
    select copies.chapter_id into reported_chapter_id from public.first_reader_copies as copies where copies.id = new.item_id;
  else
    select answers.chapter_id into reported_chapter_id from public.first_reader_answers as answers where answers.id = new.item_id;
  end if;
  update public.first_readers as readers set closed_at = now()
  where readers.chapter_id = reported_chapter_id and readers.closed_at is null and readers.removed_at is null
    and readers.reader_user_id in (new.user_id, new.reported_user_id);
  return null;
end;
$$;
comment on function public.report_closes_first_reader() is
  'Trigger: a report about a shared draft or an answer closes the chapter between those two people (S1-E3-24).';
revoke all on function public.report_closes_first_reader() from public, anon, authenticated;
create trigger reports_close_first_reader
  after insert on public.reports
  for each row when (new.item_type in ('shared_draft', 'first_reader_answer'))
  execute function public.report_closes_first_reader();

/** When staff hide or remove a copy, its chapter or its story, the share ends for everyone (Nora). */
create or replace function public.moderation_ends_first_reader_share()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.end_first_reader_share(copies.chapter_id) from public.first_reader_copies as copies
  where copies.user_id = new.user_id and copies.ended_at is null
    and new.item_id = case new.item_type when 'shared_draft' then copies.id when 'chapter' then copies.chapter_id
                        else copies.story_id end;
  return null;
end;
$$;
comment on function public.moderation_ends_first_reader_share() is
  'Trigger: what staff hide is no longer shared with first readers (S1-E3-24).';
revoke all on function public.moderation_ends_first_reader_share() from public, anon, authenticated;
create trigger moderated_items_end_first_reader_share
  after insert on public.moderated_items
  for each row when (new.item_type in ('shared_draft', 'chapter', 'story') and new.restored_at is null)
  execute function public.moderation_ends_first_reader_share();

/* ---------- 2. The two notifications ---------- */

/**
 * Whether one of the two notifications still has something behind it.
 * Returns: for the reader: while they are asked or may read, may still report the copy or have answers
 *   there; for the writer: while an answer is shown or can still be reported. Never after "No thanks".
 * Why a block doesn't hide it: the person must still be able to report for 14 days (Nora).
 * Where it fits: notification_is_shown().
 */
create or replace function public.first_reader_note_is_shown(target public.notifications)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  item public.first_readers;
begin
  if not public.is_feature_enabled('first_readers') then
    return false;
  end if;
  if target.kind = 'first_reader_answered' then
    return exists (select 1 from public.first_reader_answers as answers
                   where answers.sent_id = target.first_reader_item_id and answers.writer_user_id = target.user_id
                     and public.first_reader_answer_state(answers) in ('shown', 'deleted'));
  end if;
  select * into item from public.first_readers as readers
  where readers.id = target.first_reader_item_id and readers.reader_user_id = target.user_id;
  if item.id is null or item.declined_at is not null then
    return false;
  end if;
  if public.first_reader_access(item) = 'ok' then
    return true;
  end if;
  return item.agreed_at is not null and (
    exists (select 1 from public.first_reader_copies as copies
            where copies.chapter_id = item.chapter_id and public.first_reader_may_report_copy(item.reader_user_id, copies))
    or exists (select 1 from public.first_reader_answers as answers
               where answers.first_reader_id = item.id and public.first_reader_answer_state(answers) = 'shown'));
end;
$$;
comment on function public.first_reader_note_is_shown(public.notifications) is
  'Internal: whether a notification about first readers is still shown (S1-E3-24).';
revoke all on function public.first_reader_note_is_shown(public.notifications) from public, anon, authenticated;

/**
 * What the Inbox needs beside the names and the story: the ID for the page behind it, whether the reader
 * still has to answer, and for the writer which chapter it was.
 */
create or replace function public.first_reader_note_json(target public.notifications)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('id', target.first_reader_item_id,
    'is_asked', exists (select 1 from public.first_readers as readers
                        where readers.id = target.first_reader_item_id and readers.agreed_at is null),
    'chapter', (select answers.chapter_place from public.first_reader_answers as answers
                where target.kind = 'first_reader_answered' and answers.sent_id = target.first_reader_item_id
                limit 1))
  where target.kind in ('first_reader_invited', 'first_reader_answered');
$$;
comment on function public.first_reader_note_json(public.notifications) is
  'Internal: the part of a notification that belongs to first readers (S1-E3-24).';
revoke all on function public.first_reader_note_json(public.notifications) from public, anon, authenticated;

create or replace function public.notify(recipient_id uuid, notification_kind public.notification_kind, actor_id uuid, about jsonb, group_key text default null::text, group_window interval default null::interval) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  grouped public.notifications;
begin
  -- Step 1: never one's own action, never across a block.
  if recipient_id is null or recipient_id = actor_id then
    return;
  end if;
  if actor_id is not null and exists (
      select 1 from public.blocks
      where (blocks.user_id = recipient_id and blocks.blocked_user_id = actor_id)
         or (blocks.user_id = actor_id and blocks.blocked_user_id = recipient_id)) then
    return;
  end if;
  -- Step 2: a fresh grouped row takes the new person instead of a new row.
  if notify.group_key is not null then
    select * into grouped from public.notifications
    where notifications.user_id = recipient_id and notifications.group_key = notify.group_key
      and notifications.created_at > now() - group_window
    order by notifications.created_at desc limit 1
    for update;
    if grouped.id is not null then
      if actor_id = any (grouped.actor_user_ids) then
        return;
      end if;
      update public.notifications set
        actor_user_ids = (array[actor_id] || grouped.actor_user_ids)[1:50],
        actor_count = grouped.actor_count + 1,
        read_at = null,
        updated_at = now()
      where notifications.id = grouped.id;
      return;
    end if;
  end if;
  -- Step 3: a new row; a decision, an appeal's outcome or a staff change can't be switched off
  -- (DSA art. 17, 20; S1-E11-08), nor can a data request's notice (GDPR art. 12; S1-E11-09) or
  -- the alert that staff opened an uploaded picture (ADMIN-2e2a).
  insert into public.notifications (user_id, kind, actor_user_ids, actor_count, story_id, chapter_id,
    comment_id, case_id, decision, statement_id, appeal_id, mail_thread_id, space_id, change_request_id,
    story_revision_id, data_request_id, landing_page_id, live_session_id, forum_thread_id, first_reader_item_id, group_key, is_required)
  values (recipient_id, notification_kind,
    case when actor_id is null then '{}'::uuid[] else array[actor_id] end,
    case when actor_id is null then 0 else 1 end,
    (about ->> 'story_id')::uuid, (about ->> 'chapter_id')::uuid, (about ->> 'comment_id')::uuid,
    (about ->> 'case_id')::uuid, (about ->> 'decision')::public.moderation_action,
    (about ->> 'statement_id')::uuid, (about ->> 'appeal_id')::uuid, (about ->> 'mail_thread_id')::uuid,
    (about ->> 'space_id')::uuid, (about ->> 'change_request_id')::uuid,
    (about ->> 'story_revision_id')::uuid, (about ->> 'data_request_id')::uuid,
    (about ->> 'landing_page_id')::uuid, (about ->> 'live_session_id')::uuid,
    (about ->> 'forum_thread_id')::uuid, (about ->> 'first_reader_item_id')::uuid, notify.group_key,
    notification_kind in ('moderation_decision', 'appeal_decided', 'customisation_change_requested',
                          'story_changed_by_staff', 'data_request_confirm',
                          'data_request_extended', 'data_request_copy_ready', 'picture_opened_by_staff'));
end;
$$;

create or replace function public.notification_category(kind public.notification_kind) returns text
language sql
immutable
set search_path = ''
as $$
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
    when 'first_reader_invited' then 'stories'
    when 'first_reader_answered' then 'replies'
    else 'replies'
  end;
$$;

create or replace function public.notification_is_shown(target public.notifications) returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  address record;
  comment public.comments;
  thread public.forum_threads;
begin
  -- Step 1: only the owner, and a moderation decision always reaches them (DSA art. 17).
  if target.user_id is distinct from (select auth.uid()) then
    return false;
  end if;
  if target.kind = 'moderation_decision' then
    return true;
  end if;
  -- Step 1b: a shared chapter and its answers have rules of their own (S1-E3-24).
  if target.kind in ('first_reader_invited', 'first_reader_answered') then
    return public.first_reader_note_is_shown(target);
  end if;
  -- Step 2: a row is left out only when everyone in it is now blocked either way; in a grouped row
  -- the others stay, and notification_json() leaves the blocked person out.
  if cardinality(target.actor_user_ids) > 0 and not exists (
      select 1 from unnest(target.actor_user_ids) as actor(id) where not public.is_blocked_with(actor.id)) then
    return false;
  end if;
  -- Step 3: the story's rating, read again now (the writer may have raised it since). A person's
  -- own story always shows: a 16-year-old may write a story rated above their own age band.
  if target.story_id is not null and not exists (
      select 1 from public.stories
      where stories.id = target.story_id
        and (stories.user_id = (select auth.uid()) or public.rating_allows(stories.rating))) then
    return false;
  end if;
  -- Step 4: the chapter must still be readable.
  if target.chapter_id is not null then
    select stories.slug, chapters.code into address
    from public.chapters join public.stories on stories.id = chapters.story_id
    where chapters.id = target.chapter_id;
    if not exists (select 1 from public.readable_chapter(address.slug, address.code)) then
      return false;
    end if;
  end if;
  -- Step 5 (GAPS-16a): a followed thread must still be one the reader may open: not deleted,
  -- not moderated away, not in a space they have left, not started by someone they block.
  if target.forum_thread_id is not null then
    select * into thread from public.forum_threads where forum_threads.id = target.forum_thread_id;
    if thread.id is null or not public.forum_thread_is_shown(thread) then
      return false;
    end if;
  end if;
  -- Step 6: the comment must still be live, or hidden only from others.
  if target.comment_id is not null then
    select * into comment from public.comments where comments.id = target.comment_id;
    return public.comment_state_for_caller(comment) in ('live', 'hidden');
  end if;
  return true;
end;
$$;

create or replace function public.notification_json(target public.notifications) returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', target.id,
    'kind', target.kind,
    'category', public.notification_category(target.kind),
    'actors', coalesce((
      select jsonb_agg(jsonb_build_object('handle', profiles.handle,
          'display_name', public.display_name(profiles.handle, profiles.pen_name)) order by actor.position)
      from (select listed.id, listed.position
            from unnest(target.actor_user_ids) with ordinality as listed(id, position)
            -- S1-E3-24: a closed share names the other person whatever the reason, so nobody learns of a block.
            where target.first_reader_item_id is not null or not public.is_blocked_with(listed.id)
            order by listed.position limit 2) as actor
      join public.profiles on profiles.id = actor.id), '[]'::jsonb),
    'actor_count', target.actor_count - (select count(*)::integer from unnest(target.actor_user_ids) as listed(id)
      where target.first_reader_item_id is null and public.is_blocked_with(listed.id)),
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
                    'action', statements_of_reasons.action,
                    'is_automatic', statements_of_reasons.automated_decision)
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
    -- S1-E3-24: a chapter shared before it is published, or the answers to it.
    'first_reader', public.first_reader_note_json(target),
    'is_required', target.is_required,
    'is_read', target.read_at is not null,
    'at', target.updated_at);
$$;

/* ---------- 3. An account that closes ---------- */

/**
 * Ends everything a closing account shares or reads: the same day, as the Privacy notice says.
 * Where it fits: hide_closing_account().
 */
create or replace function public.close_account_first_readers(target_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.end_first_reader_share(copies.chapter_id) from public.first_reader_copies as copies
  where copies.user_id = target_user_id and copies.ended_at is null;
  update public.first_readers as readers set closed_at = now()
  where readers.reader_user_id = target_user_id and readers.closed_at is null and readers.removed_at is null;
end;
$$;
comment on function public.close_account_first_readers(uuid) is
  'Internal: ends the shares of a closing account and the ones it reads (S1-E3-24).';
revoke all on function public.close_account_first_readers(uuid) from public, anon, authenticated;

/** Whether a report holds one of the answers that were sent together; then all of them stay, as its context. */
create or replace function public.first_reader_answers_are_held(answers_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.first_reader_answers as answers
                 where answers.sent_id = answers_id
                   and public.content_is_held_for_moderation('first_reader_answer', answers.id));
$$;
comment on function public.first_reader_answers_are_held(uuid) is
  'Internal: whether a report holds these answers (S1-E3-24).';
revoke all on function public.first_reader_answers_are_held(uuid) from public, anon, authenticated;

/**
 * Deletes everything of first readers that belongs to a deleted account: the copies it shared, the
 * answers it sent and received, and its place in every list. Only what a report holds stays, and
 * purge_first_readers() deletes that later.
 * Where it fits: delete_account_rows().
 */
create or replace function public.delete_account_first_readers(target_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.close_account_first_readers(target_user_id);
  delete from public.first_reader_answers as answers
  where target_user_id in (answers.user_id, answers.writer_user_id)
    and not public.first_reader_answers_are_held(answers.sent_id);
  delete from public.first_reader_copies as copies
  where copies.user_id = target_user_id and not public.content_is_held_for_moderation('shared_draft', copies.id);
  delete from public.first_readers as readers where target_user_id in (readers.user_id, readers.reader_user_id);
end;
$$;
comment on function public.delete_account_first_readers(uuid) is
  'Internal: deletes the first reader rows of a deleted account, except what a report holds (S1-E3-24).';
revoke all on function public.delete_account_first_readers(uuid) from public, anon, authenticated;

create or replace function public.hide_closing_account(target_user_id uuid) returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Step 1: the account closes: hidden everywhere, and online status forgotten.
  update public.profiles set deleted_at = now(), last_active_at = null where profiles.id = target_user_id;
  -- Step 2: the live stories and comments (chapters follow their story).
  update public.stories set deleted_at = now()
  where stories.user_id = target_user_id and stories.deleted_at is null;
  update public.comments set deleted_at = now(), deleted_by = 'author'
  where comments.user_id = target_user_id and comments.deleted_at is null;
  -- Step 3: chapters shared before they are published, both ways (S1-E3-24).
  perform public.close_account_first_readers(target_user_id);
end;
$$;

create or replace function public.delete_account_rows(target_user_id uuid) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  rule record;
begin
  -- Step 1: the content, keeping only what a case holds.
  perform public.delete_account_first_readers(target_user_id);
  perform public.delete_account_stories(target_user_id);
  perform public.delete_account_conversation(target_user_id);
  perform public.delete_account_forum_posts(target_user_id);
  -- Step 2: follows and blocks, both ways.
  delete from public.follows_users
  where follows_users.user_id = target_user_id or follows_users.followed_user_id = target_user_id;
  delete from public.blocks
  where blocks.user_id = target_user_id or blocks.blocked_user_id = target_user_id;
  -- Step 3: every other row of the person's, children before parents.
  for rule in
    select rules.table_name from public.account_deletion_rules() as rules
    where rules.action = 'delete' order by rules.step, rules.table_name
  loop
    execute format('delete from public.%I where user_id = $1', rule.table_name) using target_user_id;
  end loop;
end;
$$;

create or replace function public.account_deletion_rules() returns table(table_name text, action text, step integer, why text)
language sql
immutable
set search_path = ''
as $$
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
    ('first_reader_answers', 'own_step', 0, 'deleted both ways, unless a report holds them (S1-E3-24)'),
    ('first_reader_copies', 'own_step', 0, 'deleted unless a report holds the copy (S1-E3-24)'),
    ('first_readers', 'own_step', 0, 'deleted both ways: whom the person shared with and who shared with them'),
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
    ('joined_tag_stories', 'own_step', 0, 'deleted with their story, unless the story is kept for a case'),
    ('story_tags', 'own_step', 0, 'deleted with their story, unless the story is kept for a case'),
    ('teacher_checks', 'delete', 1, null),
    ('topic_follows', 'delete', 1, null),
    ('username_approvals', 'delete', 1, null),
    ('waitlist_entries', 'delete', 1, null),
    ('writer_ranks', 'delete', 1, null),
    ('writer_spotlights', 'delete', 1, null),
    ('writing_days', 'delete', 1, null),
    ('writing_habits', 'delete', 1, null);
$$;

/* ---------- 4. The data copy ---------- */

/**
 * The lists of first readers in a person's data copy.
 * Returns: one row for each time they shared with someone or someone shared with them, with "role".
 *   A writer's rows name who was added, and never that someone pressed "No thanks" or left. A reader's
 *   rows name the writer and the story, and hold the reader's own Read or No thanks (Vera).
 */
create or replace function public.export_first_readers_of(owner_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(listed.entry order by listed.created_at), '[]')
  from (
    select readers.created_at, jsonb_build_object('role', 'writer', 'reader_handle', people.handle,
      'story_id', readers.story_id, 'chapter_id', readers.chapter_id, 'created_at', readers.created_at,
      'answered_at', readers.answered_at) as entry
    from public.first_readers as readers join public.profiles as people on people.id = readers.reader_user_id
    where readers.user_id = owner_id
    union all
    select readers.created_at, jsonb_build_object('role', 'reader', 'writer_handle', people.handle,
      -- The title only when they agreed or could: it never opened for someone too young for it.
      'story_title', case when readers.agreed_at is not null or public.first_reader_access(readers) = 'ok' then
        (select (public.story_as_shown(stories)).title from public.stories where stories.id = readers.story_id) end,
      'created_at', readers.created_at, 'agreed_at', readers.agreed_at, 'declined_at', readers.declined_at,
      'answered_at', readers.answered_at)
    from public.first_readers as readers join public.profiles as people on people.id = readers.user_id
    where readers.reader_user_id = owner_id) as listed;
$$;
comment on function public.export_first_readers_of(uuid) is
  'Internal: the first reader lists in a person''s data copy (S1-E3-24).';
revoke all on function public.export_first_readers_of(uuid) from public, anon, authenticated;

/**
 * The answers a person wrote as a first reader, with their question, for their data copy. Answers that
 * someone sent to them are that person's texts and stay out (Vera). Deleted ones are left out too.
 */
create or replace function public.export_first_reader_answers_of(owner_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', answers.id, 'story_title', answers.story_title,
      'question', answers.question, 'answer', answers.body, 'created_at', answers.created_at)
    order by answers.created_at, answers.question_number), '[]')
  from public.first_reader_answers as answers
  where answers.user_id = owner_id and public.first_reader_answer_state(answers) in ('shown', 'removed');
$$;
comment on function public.export_first_reader_answers_of(uuid) is
  'Internal: the answers a person wrote as a first reader, for their data copy (S1-E3-24).';
revoke all on function public.export_first_reader_answers_of(uuid) from public, anon, authenticated;

create or replace function public.data_export_tables() returns table(table_name text, is_included boolean, why_left_out text)
language sql
immutable
set search_path = ''
as $$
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
    ('first_reader_answers', true, null),
    ('first_reader_copies', true, null),
    ('first_readers', true, null),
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
    ('joined_tag_stories', false, 'which stories had a tag before it was joined into another one; the file lists the tags each story has now'),
    ('story_tags', true, null),
    ('teacher_checks', true, null),
    ('topic_follows', true, null),
    ('username_approvals', false, 'a moderator''s note that a name was refused by mistake; the name itself is in the profile'),
    ('waitlist_entries', true, null),
    ('writer_spotlights', true, null),
    ('writing_days', true, null),
    ('writing_habits', true, null),
    ('writer_ranks', false, 'worked out from the person''s published chapters, which are in the export; the rank itself shows on the profile');
$$;

create or replace function public.export_tables_of(owner_id uuid) returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  result jsonb := '{}'::jsonb;
  entry record;
  table_rows jsonb;
begin
  -- Step 1: every included table of data_export_tables(), the person's own rows.
  for entry in select listed.table_name from public.data_export_tables() as listed
               where listed.is_included
                 and listed.table_name not in ('picture_checks', 'first_readers', 'first_reader_answers')
               order by listed.table_name loop
    execute format(
      'select coalesce(jsonb_agg(public.export_row_for_owner(to_jsonb(owned)) order by owned.created_at), ''[]''::jsonb)
       from public.%I as owned where owned.user_id = $1', entry.table_name)
      into table_rows using owner_id;
    result := result || jsonb_build_object(entry.table_name, table_rows);
  end loop;
  -- Step 2: their pictures, with the fields listed in export_pictures_of() (S1-E10-31).
  result := result || jsonb_build_object('picture_checks', public.export_pictures_of(owner_id));
  -- Step 2b: first readers: each person gets their own part, never the other's (S1-E3-24).
  result := result || jsonb_build_object('first_readers', public.export_first_readers_of(owner_id),
    'first_reader_answers', public.export_first_reader_answers_of(owner_id));
  -- Step 3: the support tickets, then what staff tables hold about them (QA-7).
  result := result || jsonb_build_object('support_tickets', public.export_support_tickets_of(owner_id));
  return result || jsonb_build_object('held_about_you', public.export_held_about_of(owner_id));
end;
$$;

/* ---------- 5. The nightly clean-up ---------- */

/**
 * Deletes what first readers no longer need, unless a report holds it.
 * - Shares end for accounts that are closed or banned and for chapters that no longer exist.
 * - An ended copy goes after 14 days. One that staff hid loses its text and stays as an empty row, so
 *   the chapter can't be shared again until staff bring it back.
 * - A deleted answer goes after 14 days.
 * - A row of the list goes 30 days after the share ended or the person was removed. While the chapter is
 *   still shared, a "No thanks" or a closed row stays, so the person can't be added again.
 * Returns: how many rows it deleted.
 * Where it fits: run_retention_jobs() (docs/retention.md).
 */
create or replace function public.purge_first_readers()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  cutoff constant timestamptz := now() - public.first_reader_report_time();
  removed_now integer;
  removed_count integer := 0;
begin
  -- Step 1: end what is over but still marked as live.
  perform public.close_parted_first_readers();
  perform public.end_first_reader_share(copies.chapter_id) from public.first_reader_copies as copies
  where copies.ended_at is null and (public.account_state(copies.user_id) in ('deleted', 'banned')
    or not exists (select 1 from public.chapters where chapters.id = copies.chapter_id));
  -- Step 2: the copies.
  update public.first_reader_copies as copies
  set body = '', chapter_title = '', questions = array['', '', ''], text_removed_at = now()
  where copies.ended_at < cutoff and copies.text_removed_at is null
    and public.is_moderated_away('shared_draft', copies.id)
    and not public.content_is_held_for_moderation('shared_draft', copies.id);
  delete from public.first_reader_copies as copies
  where copies.ended_at < cutoff and not public.content_is_held_for_moderation('shared_draft', copies.id)
    and (not public.is_moderated_away('shared_draft', copies.id)
         or exists (select 1 from public.profiles where profiles.id = copies.user_id and profiles.deleted_at < cutoff)
         or not exists (select 1 from public.chapters where chapters.id = copies.chapter_id));
  get diagnostics removed_now = row_count;
  removed_count := removed_count + removed_now;
  -- Step 3: the answers.
  delete from public.first_reader_answers as answers
  where public.first_reader_answer_gone_at(answers) < cutoff and not public.first_reader_answers_are_held(answers.sent_id);
  get diagnostics removed_now = row_count;
  removed_count := removed_count + removed_now;
  -- Step 4: the lists.
  delete from public.first_readers as readers
  where readers.removed_at < now() - interval '30 days'
    and ((readers.declined_at is null and readers.closed_at is null)
         or not exists (select 1 from public.first_reader_copies as copies
                        where copies.chapter_id = readers.chapter_id and copies.ended_at is null));
  get diagnostics removed_now = row_count;
  removed_count := removed_count + removed_now;
  -- Step 5: notifications with nothing behind them.
  delete from public.notifications
  where notifications.first_reader_item_id is not null
    and not exists (select 1 from public.first_readers as readers where readers.id = notifications.first_reader_item_id)
    and not exists (select 1 from public.first_reader_answers as answers where answers.sent_id = notifications.first_reader_item_id);
  return removed_count;
end;
$$;
comment on function public.purge_first_readers() is
  'Nightly: deletes ended copies, deleted answers and old lists of first readers (S1-E3-24, docs/retention.md).';
revoke all on function public.purge_first_readers() from public, anon, authenticated;

create or replace function public.run_retention_jobs() returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  job_name text;
  removed_count integer;
  total_removed integer := 0;
begin
  -- Accounts first, so their exports and pictures are caught by the purges after them.
  foreach job_name in array array[
    'purge_unconfirmed_accounts', 'purge_expired_exports', 'purge_deleted_pictures',
    'purge_old_staff_records', 'purge_old_audit_log', 'fold_old_daily_totals',
    'purge_abuse_image_evidence', 'purge_old_moderation_records', 'purge_kept_case_texts',
    'purge_old_data_requests',
    'blank_old_scrambled_ips', 'purge_old_reading_minutes', 'purge_class_points',
    'purge_first_readers',
    'purge_old_staff_recent_records']
  loop
    execute format('select public.%I()', job_name) into removed_count;
    perform public.record_retention_run(job_name, removed_count);
    total_removed := total_removed + removed_count;
  end loop;
  return total_removed;
end;
$$;
