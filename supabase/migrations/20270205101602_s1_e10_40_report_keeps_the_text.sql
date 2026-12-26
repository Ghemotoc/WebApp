/**
 * s1_e10_40_report_keeps_the_text: a case keeps the text as it was when somebody reported it.
 *
 * Story: S1-E10-40 (epic S1-E10). A moderator could only see the text of today, so a person could
 * change a profile, a blurb or a chapter after a report and nobody saw what had been wrong.
 * Rules: Nora (SAFETY), Vera (PRIVACY) and Laura (LEGAL), 26 Dec 2026, in the story file.
 *
 * What happens now, while the switch keep_reported_text is on:
 *   1. a case that opens, in any way, keeps the words of its item (a trigger on cases);
 *   2. a report or a public notice that joins an open case keeps the words again when they changed
 *      (triggers on reports and public_notices, and report_item() for the same report sent twice);
 *   3. staff who may open the case read the kept words and the words of now (admin_case_kept_text());
 *      the evidence pack and the Translate button use the kept words too;
 *   4. the nightly job deletes the kept words on their own limits (purge_kept_case_texts()).
 * One thing works whatever the switch says: a new report after a decision opens a case, also within
 * a day (step 3 of report_item(); Nora). A double click on an open case still gives the same number.
 * The switch is off. It goes on when the new lines of the Privacy notice and the Terms are live in
 * every open language. Only cases and reports made after that moment keep a copy (Laura).
 *
 * What it changes: one new table, triggers on four tables, one setting, one switch, and new
 * versions of case_item_content(), report_item(), case_translation_parts(),
 * admin_build_evidence_pack(), run_retention_jobs() and data_export_held_tables(). No row changes.
 * Test: supabase/tests/database/703-report-keeps-the-text.test.sql.
 */

/* ---------- 1. The switch and the limit ---------- */

insert into public.feature_flags (key, is_enabled, is_public, description) values
  ('keep_reported_text', false, false,
   'While on, a case keeps the text as it was when it was reported (S1-E10-40). Turn it on only once the new lines of the Privacy notice and the Terms are live in every open language.')
on conflict (key) do nothing;

insert into public.settings (key, value, is_public, description) values
  ('kept_case_text_keep_months', '6'::jsonb, false,
   'Months the text kept with a case stays after the case closes, when staff took no action, when the decision was reversed or when an authority''s order removed it (S1-E10-40; the Privacy notice says 6). After any other decision it stays as long as its case.')
on conflict (key) do nothing;

/* ---------- 2. The table ---------- */

create table public.case_kept_texts (
  id uuid primary key default gen_random_uuid(),
  -- The person whose item it is, as on the case.
  user_id uuid not null references public.profiles (id) on delete cascade,
  -- The case's own delete takes the words along (delete_moderation_case()).
  case_id uuid not null references public.cases (id) on delete cascade,
  -- The report, notice or case that brought these words, as staff know it (R-000123). It is only a
  -- name: a case can also open without a report, for example after many downvotes.
  report_reference text not null,
  -- The words, as case_item_words() gives them.
  words jsonb not null,
  -- The same words are kept once for each case.
  words_hash text not null,
  -- The clock and not the start of the transaction, so two versions always have an order.
  kept_at timestamptz not null default clock_timestamp(),
  constraint case_kept_texts_words_are_a_list check (jsonb_typeof(words) = 'array' and jsonb_array_length(words) > 0),
  constraint case_kept_texts_once_for_each_case unique (case_id, words_hash)
);
comment on table public.case_kept_texts is
  'kind: staff
The words of a reported item as they were when it was reported or its case opened (S1-E10-40). There is no link to the item on purpose: the words must stay when the item is deleted. Never an email address, a date of birth or an IP address.';

create index case_kept_texts_user_id_idx on public.case_kept_texts (user_id);
create trigger case_kept_texts_refuse_user_id_change before update on public.case_kept_texts
  for each row execute function public.refuse_user_id_change();

alter table public.case_kept_texts enable row level security;
revoke all on public.case_kept_texts from public, anon, authenticated;
-- The policy below names authenticated, so the grant matches it (test 003); it lets no row through.
grant select on public.case_kept_texts to authenticated;
/**
 * case_kept_texts_no_client: nobody reads this table directly, safeguarding staff included. They read
 * it through admin_case_kept_text() and admin_build_evidence_pack(), which check at that moment who
 * may see the case: a case can become a safeguarding case after the words were kept (Nora).
 */
create policy case_kept_texts_no_client
  on public.case_kept_texts for select to authenticated using (false);
comment on policy case_kept_texts_no_client on public.case_kept_texts is
  'Allows nobody: every look goes through a function that checks who may see the case (S1-E10-40).';

/* ---------- 3. The words of an item ---------- */

/**
 * kept_word_line: one named text of an item.
 *
 * Inputs: what the text is (title, blurb, text) and its words.
 * Returns: {field, words}, or null when there are no words, so an empty field leaves no line.
 * Internal: case_item_words() and atlas_item_words().
 */
create function public.kept_word_line(field text, words text)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select case when btrim(coalesce(words, '')) <> '' then jsonb_build_object('field', field, 'words', words) end;
$$;
comment on function public.kept_word_line(text, text) is
  'Internal: one named text of a reported item, or null when it is empty (S1-E10-40).';
revoke all on function public.kept_word_line(text, text) from public, anon, authenticated;

/**
 * atlas_item_words: the words of a Story Atlas item, as readers see them.
 *
 * Input: the ID of a character, a relationship, a world section, a world entry or an event.
 * Returns: lines from kept_word_line(). A character's sheet has only the parts the writer shows.
 * Internal: case_item_words().
 */
create function public.atlas_item_words(target_item_id uuid)
returns jsonb[]
language sql
stable
security definer
set search_path = ''
as $$
  select array[public.kept_word_line('title', item.title)] || case item.item_kind
    when 'character' then (
      select array[public.kept_word_line('text', (
          -- The sheet's texts, then the writer's own fields, one under the other.
          select string_agg(sheet_text.words, E'\n' order by sheet_text.part, sheet_text.key)
          from (select 1 as part, texts.key, texts.value as words from jsonb_each_text(readers_view.sheet -> 'sheet') as texts
                union all
                select 2, texts.key, texts.value from jsonb_each_text(readers_view.sheet -> 'custom_values') as texts) as sheet_text)),
        public.kept_word_line('picture_description', readers_view.sheet ->> 'picture_alt')]
      from (select public.public_character_json(characters, true, true) as sheet
            from public.story_characters as characters where characters.id = target_item_id) as readers_view)
    when 'relationship' then (
      select array[public.kept_word_line('relationship', links.kind),
        public.kept_word_line('text', concat_ws(E'\n', nullif(links.custom_label, ''), nullif(links.reverse_label, '')))]
      from public.story_character_relationships as links where links.id = target_item_id)
    when 'entry' then (
      select array[public.kept_word_line('text', entries.body)]
      from public.story_bible_entries as entries where entries.id = target_item_id)
    when 'event' then (
      select array[public.kept_word_line('event_date', events.display_date), public.kept_word_line('text', events.description)]
      from public.story_events as events where events.id = target_item_id)
    else '{}'::jsonb[] end
  from public.plan_item_row(target_item_id) as item;
$$;
comment on function public.atlas_item_words(uuid) is
  'Internal: the words of a reported Story Atlas item, as readers see them (S1-E10-40).';
revoke all on function public.atlas_item_words(uuid) from public, anon, authenticated;

/**
 * case_item_words: the words of an item that can be reported, and nothing else.
 *
 * Inputs: the kind and the ID. Returns: a list of {field, words}, in the order a page shows them; a
 * private message also says who wrote it, when, and which one was reported. An empty list when the
 * item is gone. Raises: nothing.
 * How it differs from case_item_content() (the evidence pack): only words, so that a date, points or a
 * flag that changes by itself never looks like a change of the text; a chapter as readers see it,
 * never the draft; a story without its chapters (the Privacy notice says so); a forum post without its
 * earlier versions and a picture only as its address, never a copy (Vera and Nora, 26 Dec 2026).
 * A new reportable_type needs its branch here: test 703 fails without it.
 * Internal: keep_case_text(), admin_case_kept_text() and admin_build_evidence_pack().
 */
create function public.case_item_words(item_type public.reportable_type, item_id uuid)
returns jsonb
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
  end, null)), '[]'::jsonb);
$$;
comment on function public.case_item_words(public.reportable_type, uuid) is
  'Internal: the words of a reported item as readers see them, and nothing else; an empty list when it is gone (S1-E10-40).';
revoke all on function public.case_item_words(public.reportable_type, uuid) from public, anon, authenticated;

/**
 * case_words_hash: a short fingerprint of an item's words, to see whether they changed.
 *
 * Input: a list from case_item_words(). Returns: the fingerprint of the words alone. In a private chat
 * only the reported message counts: a username, or an older message that left, is no change of it.
 * Internal: keep_case_text() and admin_case_kept_text().
 */
create function public.case_words_hash(item_words jsonb)
returns text
language sql
immutable
set search_path = ''
as $$
  select md5(coalesce(jsonb_agg(jsonb_build_array(line.value -> 'field', line.value -> 'words') order by line.ordinality), '[]'::jsonb)::text)
  from jsonb_array_elements(item_words) with ordinality as line
  where (line.value ->> 'is_reported')::boolean is distinct from false;
$$;
comment on function public.case_words_hash(jsonb) is
  'Internal: the fingerprint of an item''s words, without dates, usernames or the messages around it (S1-E10-40).';
revoke all on function public.case_words_hash(jsonb) from public, anon, authenticated;

/**
 * case_item_is_deleted: whether the item of a case is gone, for "Deleted after the report".
 *
 * Inputs: the kind and the ID. Returns: true when the row is gone or marked as deleted, when a
 * chapter's story is deleted, and when a picture's file is no longer there. Raises: nothing.
 * Internal: admin_case_kept_text() and admin_build_evidence_pack().
 */
create function public.case_item_is_deleted(item_type public.reportable_type, item_id uuid)
returns boolean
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
  end;
$$;
comment on function public.case_item_is_deleted(public.reportable_type, uuid) is
  'Internal: whether the item of a case is deleted or its picture''s file is gone (S1-E10-40).';
revoke all on function public.case_item_is_deleted(public.reportable_type, uuid) from public, anon, authenticated;

/* ---------- 4. Keeping the words ---------- */

/**
 * keep_case_text: keeps the words of a case's item as they are now.
 *
 * Inputs: the case, and the reference of the report, notice or case that brings them. Returns nothing.
 * Does nothing while the switch is off, once the case is decided, when the item has no words, and when
 * this case holds the same words already.
 * Never raises: a copy that fails must not stop a report (Nora). The log then gets the error's code,
 * never the words, and the case page says that no copy was kept.
 * Called by: the three triggers below, and report_item() for a report sent twice.
 */
create function public.keep_case_text(target_case_id uuid, source_reference text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.cases;
  words_now jsonb;
begin
  -- Step 1: only while the switch is on. This is inside no safety net on purpose: it can't fail.
  if not public.is_feature_enabled('keep_reported_text') then
    return;
  end if;
  begin
    -- Step 2: an open case, and what its item says now.
    select * into target from public.cases where cases.id = target_case_id and cases.status = 'open';
    if target.id is null then
      return;
    end if;
    words_now := public.case_item_words(target.item_type, target.item_id);
    if jsonb_array_length(words_now) = 0 then
      return;
    end if;
    -- Step 3: the words, unless this case has the same ones.
    insert into public.case_kept_texts (user_id, case_id, report_reference, words, words_hash)
    values (target.user_id, target.id, source_reference, words_now, public.case_words_hash(words_now))
    on conflict (case_id, words_hash) do nothing;
  exception when others then
    raise warning 'The text of a case could not be kept (%).', sqlstate;
  end;
end;
$$;
comment on function public.keep_case_text(uuid, text) is
  'Internal: keeps the words of an open case''s item as they are now, once for the same words; never stops a report (S1-E10-40).';
revoke all on function public.keep_case_text(uuid, text) from public, anon, authenticated;

/**
 * cases_keep_text: a case opened, by a report, a notice, an order, downvotes, a picture check or a
 * possible returning user: its item's words are kept. One place for every way a case can open (Nora).
 */
create function public.cases_keep_text()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.keep_case_text(new.id, new.reference);
  return null;
end;
$$;
comment on function public.cases_keep_text() is 'Trigger: a new case keeps the words of its item (S1-E10-40).';
revoke all on function public.cases_keep_text() from public, anon, authenticated;
create trigger cases_keep_text after insert on public.cases
  for each row execute function public.cases_keep_text();

/**
 * joined_case_keep_text: a report or a public notice joined a case: the words are kept again when they
 * changed since. For the report that opened the case the words are the same, so nothing is added.
 */
create function public.joined_case_keep_text()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.keep_case_text(new.case_id, new.reference);
  return null;
end;
$$;
comment on function public.joined_case_keep_text() is
  'Trigger: a report or notice that joins a case keeps the words of its item, when they changed (S1-E10-40).';
revoke all on function public.joined_case_keep_text() from public, anon, authenticated;
create trigger reports_keep_text after update of case_id on public.reports
  for each row when (new.case_id is not null and new.case_id is distinct from old.case_id)
  execute function public.joined_case_keep_text();
create trigger public_notices_keep_text after update of case_id on public.public_notices
  for each row when (new.case_id is not null and new.case_id is distinct from old.case_id)
  execute function public.joined_case_keep_text();

-- As before, but in step 3 the same report gives the old number only while its case is open, and the
-- words of a report that is sent twice are kept (Nora).
create or replace function public.report_item(item_type public.reportable_type, item_reference text, reason public.report_reason, details text default null, copy_details jsonb default null)
returns table(report_reference text, received_at timestamp with time zone)
language plpgsql security definer
set search_path to ''
as $$
declare
  reporter_id uuid := (select auth.uid());
  pause public.sanctions;
  item record;
  existing public.reports;
  new_report public.reports;
  hourly_limit integer := coalesce(public.setting_value('report_hourly_limit'), '20')::text::integer;
  sent_in_hour integer;
  oldest_in_hour timestamptz;
  -- The source fields count only for a copied-work report.
  copy jsonb := case when reason = 'copied_published_work' then coalesce(copy_details, '{}'::jsonb) else '{}'::jsonb end;
begin
  -- Step 1: signed in, whatever the account's state.
  if reporter_id is null then
    raise exception 'Log in to report something.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 1a: staff report and act only on the staff site; on the main site they read
  -- (Robert, 1 Dec 2026; S1-E2-07c).
  if public.is_staff_account(reporter_id) then
    raise exception 'Staff accounts act on the staff site, not here.'
      using errcode = 'insufficient_privilege', hint = 'staff_account';
  end if;
  -- Step 1b: a paused reporter waits (S1-E10-06, Q83), except where someone may be in danger: those
  -- four reasons always get through (S1-E10-20; DSA arts 16 and 18). The hourly limit still counts.
  pause := public.active_sanction(reporter_id, 'reporting_pause');
  if pause.id is not null
     and reason not in ('child_sexual_content', 'threat_to_minor', 'self_harm', 'terrorism') then
    raise exception 'Your reporting is paused until %.', pause.ends_at using errcode = 'object_not_in_prerequisite_state';
  end if;
  -- Step 2: the item, and whose it is; never one's own.
  select * into item from public.reportable_item_owner(item_type, item_reference);
  if item.owner_user_id = reporter_id then
    raise exception 'You can''t report your own %.', item_type using errcode = 'check_violation';
  end if;
  -- Step 3: the same report twice within a day gives the same reference. Another reason or new words
  -- are new information, so they are saved and reach the case (S1-E10-20).
  select * into existing from public.reports
    where reports.user_id = reporter_id and reports.item_type = report_item.item_type
      and reports.item_id = item.item_id and reports.created_at > now() - interval '24 hours'
      and reports.reason = report_item.reason
      and coalesce(reports.details, '') = coalesce(btrim(report_item.details), '')
      and coalesce(reports.copy_source_title, '') = coalesce(btrim(copy ->> 'sourceTitle'), '')
      and coalesce(reports.copy_source_author, '') = coalesce(btrim(copy ->> 'sourceAuthor'), '')
      and coalesce(reports.copy_source_reference, '') = coalesce(btrim(copy ->> 'sourceReference'), '')
      and coalesce(reports.copy_source_passage, '') = coalesce(btrim(copy ->> 'sourcePassage'), '')
      and coalesce(reports.reported_passage, '') = coalesce(btrim(copy ->> 'reportedPassage'), '')
      -- Only while its case is open. After the decision the text may have become worse, so the report
      -- counts as new and staff look again (Nora, SAFETY, 26 Dec 2026; S1-E10-40).
      and exists (select 1 from public.cases where cases.id = reports.case_id and cases.status = 'open')
    order by reports.created_at desc limit 1;
  if existing.id is not null then
    -- The text may have changed since the first report: the new words are kept too (S1-E10-40).
    perform public.keep_case_text(existing.case_id, existing.reference);
    return query select existing.reference, existing.created_at;
    return;
  end if;
  -- Step 4: the hourly limit, with how long to wait (S1-E10-12).
  select count(*)::integer, min(reports.created_at) into sent_in_hour, oldest_in_hour
  from public.reports
  where reports.user_id = reporter_id and reports.created_at > now() - interval '1 hour';
  if sent_in_hour >= hourly_limit then
    raise exception 'Too many reports in an hour. Wait % minutes.', public.wait_minutes_until_free(oldest_in_hour)
      using errcode = 'program_limit_exceeded', hint = 'wait_minutes:' || public.wait_minutes_until_free(oldest_in_hour);
  end if;
  -- Step 5: the row, with the reporter's age group, a reference and the source (S1-E10-08).
  insert into public.reports (user_id, item_type, item_id, reported_user_id, reason, details,
                              reporter_age_band, reference, copy_source_title, copy_source_author,
                              copy_source_reference, copy_source_passage, reported_passage)
  values (reporter_id, item_type, item.item_id, item.owner_user_id, reason, nullif(btrim(details), ''),
          public.age_band(), 'R-' || lpad(nextval('public.report_reference_seq')::text, 6, '0'),
          nullif(btrim(copy ->> 'sourceTitle'), ''), nullif(btrim(copy ->> 'sourceAuthor'), ''),
          nullif(btrim(copy ->> 'sourceReference'), ''), nullif(btrim(copy ->> 'sourcePassage'), ''),
          nullif(btrim(copy ->> 'reportedPassage'), ''))
  returning * into new_report;
  -- Step 6: the case: opened, or joined when the item already has one (S1-E10-03a).
  update public.reports set case_id = public.attach_report_to_case(new_report)
    where reports.id = new_report.id;
  return query select new_report.reference, new_report.created_at;
end;
$$;

/* ---------- 5. Reading the words ---------- */

/**
 * kept_case_texts_json: every kept version of a case's text, oldest first.
 *
 * Input: the case's ID. Returns: a list of {id, kept_at, reference, words}. Raises: nothing.
 * Internal: it checks nothing. admin_case_kept_text() and admin_build_evidence_pack() check first.
 */
create function public.kept_case_texts_json(target_case_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', kept.id, 'kept_at', kept.kept_at,
      'reference', kept.report_reference, 'words', kept.words) order by kept.kept_at, kept.id), '[]'::jsonb)
  from public.case_kept_texts as kept where kept.case_id = target_case_id;
$$;
comment on function public.kept_case_texts_json(uuid) is
  'Internal: the kept versions of a case''s text, oldest first, without any check of who asks (S1-E10-40).';
revoke all on function public.kept_case_texts_json(uuid) from public, anon, authenticated;

/**
 * admin_case_kept_text: the text of a case as it was reported, and as it is now.
 *
 * Input: the case's ID. Returns: {kept: [...], now: {words}, has_changed, is_deleted}; null while the
 * switch is off and nothing was kept, so the case page then stays as it was. "has_changed" means that
 * the words of now differ from the first kept ones, or that they changed between two reports.
 * Raises: insufficient_privilege for anyone who may not see the case at this moment, so a case moved to
 * safeguarding closes its kept text to moderators without that permission.
 * Reading a private message is a sensitive read and is logged first (S1-E9-02), without its words.
 * Called by: the case page (part 2 of this story).
 */
create function public.admin_case_kept_text(target_case_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.cases;
  kept_versions jsonb;
  words_now jsonb;
begin
  -- Step 1: staff who may see this case now.
  select * into target from public.cases where cases.id = target_case_id;
  if target.id is null or not public.may_see_case(target.is_safeguarding) then
    raise exception 'You can''t see this case.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: nothing to show while the switch is off, unless words were kept while it was on.
  kept_versions := public.kept_case_texts_json(target.id);
  if kept_versions = '[]'::jsonb and not public.is_feature_enabled('keep_reported_text') then
    return null;
  end if;
  -- Step 3: a private message is a sensitive read, logged before anything is returned.
  if target.item_type = 'message' then
    perform public.log_staff_action('sensitive_read.case_message', 'messages', target.item_id::text, target.user_id);
  end if;
  -- Step 4: the kept words and the words of now.
  words_now := public.case_item_words(target.item_type, target.item_id);
  return jsonb_build_object(
    'kept', kept_versions,
    'now', words_now,
    'has_changed', jsonb_array_length(kept_versions) > 0 and (jsonb_array_length(kept_versions) > 1
      or not exists (select 1 from public.case_kept_texts as kept
                     where kept.case_id = target.id and kept.words_hash = public.case_words_hash(words_now))),
    'is_deleted', public.case_item_is_deleted(target.item_type, target.item_id));
end;
$$;
comment on function public.admin_case_kept_text(uuid) is
  'Staff who may see the case: its item''s words as they were reported and as they are now (S1-E10-40).';
revoke all on function public.admin_case_kept_text(uuid) from public, anon;
grant execute on function public.admin_case_kept_text(uuid) to authenticated;

-- The same function as before, with a branch for story_series.
create or replace function public.case_item_content(target public.cases)
returns jsonb
language sql stable security definer
set search_path to ''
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
  end;
$$;

-- The same function as before; the item now has its kept texts and the text of now, each with its date.
create or replace function public.admin_build_evidence_pack(target_case_id uuid, reason_given text)
returns jsonb
language plpgsql security definer
set search_path to ''
as $$
declare
  target public.cases;
  owner public.profiles;
begin
  -- Step 1: the safeguarding permission, a case the caller may see, a reason.
  select * into target from public.cases where id = target_case_id;
  if target.id is null or not public.may_see_case(target.is_safeguarding) or not public.staff_may('safeguarding', 'act') then
    raise exception 'Only safeguarding staff can build an evidence pack.' using errcode = 'insufficient_privilege';
  end if;
  if btrim(coalesce(reason_given, '')) = '' then
    raise exception 'Write why the pack is needed.' using errcode = 'check_violation';
  end if;
  select * into owner from public.profiles where profiles.id = target.user_id;
  -- Step 2: the sensitive read is logged before anything is returned.
  perform public.log_staff_action('safeguarding.evidence_pack_built', 'cases', target.id::text, target.user_id,
    btrim(reason_given), null, jsonb_build_object('built_at', now()));
  -- Step 3: the pack.
  return jsonb_build_object(
    'built_at', now(),
    'built_by', (select profiles.handle from public.profiles where profiles.id = (select auth.uid())),
    'case', jsonb_build_object('reference', target.reference, 'source', target.source, 'tier', target.tier,
      'top_reason', target.top_reason, 'received_at', target.received_at, 'deadline_at', target.deadline_at,
      'status', target.status, 'decision', target.decision, 'decided_at', target.decided_at),
    'item', jsonb_build_object('type', target.item_type, 'id', target.item_id,
      'summary', public.reportable_item_summary(target.item_type, target.item_id),
      'content', public.case_item_content(target),
      -- The text as it was when it was reported, each version with its date, and the text of now (S1-E10-40).
      'kept_texts', public.kept_case_texts_json(target.id),
      'text_now', jsonb_build_object('read_at', now(), 'is_deleted', public.case_item_is_deleted(target.item_type, target.item_id),
        'words', public.case_item_words(target.item_type, target.item_id)),
      'moderated_state', public.moderated_state_of(target.item_type, target.item_id)),
    'account', jsonb_build_object('user_id', owner.id, 'handle', owner.handle, 'pen_name', owner.pen_name,
      'email', (select users.email from auth.users where users.id = owner.id),
      'country_code', owner.country_code, 'joined_at', owner.created_at,
      'age_band', public.age_band_from_birth(owner.birth_year, owner.birth_month, owner.age_check_result, current_date)),
    'reports', coalesce((select jsonb_agg(jsonb_build_object('reference', reports.reference, 'reason', reports.reason,
        'details', reports.details, 'reporter_handle', reporter.handle, 'reporter_age_band', reports.reporter_age_band,
        'created_at', reports.created_at) order by reports.created_at)
      from public.reports join public.profiles as reporter on reporter.id = reports.user_id
      where reports.case_id = target.id), '[]'::jsonb),
    'notices', coalesce((select jsonb_agg(jsonb_build_object('reference', public_notices.reference,
        'kind', public_notices.kind, 'reason', public_notices.reason, 'explanation', public_notices.explanation,
        'received_at', public_notices.received_at) order by public_notices.received_at)
      from public.public_notices where public_notices.case_id = target.id), '[]'::jsonb),
    'decisions', coalesce((select jsonb_agg(jsonb_build_object('action', case_actions.action, 'note', case_actions.note,
        'created_at', case_actions.created_at) order by case_actions.created_at)
      from public.case_actions where case_actions.case_id = target.id), '[]'::jsonb));
end;
$$;

/* ---------- 6. The Translate button reads the reported text first ---------- */

/**
 * case_kept_parts: the kept words of a case for the Translate button.
 *
 * Input: the case. Returns: one row for each text, as case_item_parts() gives them, for the three newest
 * kept versions, oldest first. Names of people, links and file addresses stay out (GDPR art. 5(1)(c)), and
 * of a private chat only the reported message and the five before it. Raises: nothing.
 * Internal: case_translation_parts(). Whether a case may be translated at all is may_translate_case():
 * a case about a child's safety never is.
 */
create function public.case_kept_parts(target public.cases)
returns table (place integer, part jsonb)
language sql
stable
security definer
set search_path = ''
as $$
  with versions as (
    select newest.words, row_number() over (order by newest.kept_at, newest.id)::integer as version
    from (select kept.id, kept.words, kept.kept_at from public.case_kept_texts as kept
          where kept.case_id = target.id order by kept.kept_at desc, kept.id desc limit 3) as newest
  ),
  lines as (
    select versions.version, line.value as item, line.ordinality::integer as line_number,
      jsonb_array_length(versions.words) as line_count
    from versions cross join jsonb_array_elements(versions.words) with ordinality as line
  ),
  -- The passage a reader selected when reporting copied work.
  passage as (
    select reports.reported_passage as words from public.reports
    where reports.case_id = target.id and reports.reported_passage is not null
    order by reports.created_at limit 1
  )
  select lines.version * 100 + lines.line_number,
    public.case_translation_part(
      case when lines.item ->> 'field' in ('title', 'name') then 'title'
           when lines.item ->> 'field' = 'message' then 'message' else 'text' end,
      public.text_around_passage(lines.item ->> 'words', (select passage.words from passage)),
      coalesce((lines.item ->> 'is_reported')::boolean, true),
      case when lines.item ->> 'field' = 'message' then 2000 else 4000 end)
  from lines
  where lines.item ->> 'field' not in ('handle', 'pen_name', 'website_url', 'author_name', 'link', 'file_address',
      'rating', 'relationship')
    and (lines.item ->> 'field' <> 'message' or lines.line_number > lines.line_count - 6);
$$;
comment on function public.case_kept_parts(public.cases) is
  'Internal: the kept words of a case for the Translate button, without names or addresses (S1-E10-40).';
revoke all on function public.case_kept_parts(public.cases) from public, anon, authenticated;

/**
 * case_translation_parts: the texts of a case a moderator may have translated (S1-E18-04).
 *
 * As before, with the reported text first (S1-E10-40; Nora). The text of now follows only when it
 * differs, marked as not the reported one; without a kept text it is the text of now alone.
 */
create or replace function public.case_translation_parts(target public.cases)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with kept as (
    select count(*) > 0 as is_there,
      coalesce(bool_or(texts.words_hash = public.case_words_hash(public.case_item_words(target.item_type, target.item_id))), false)
        as is_still_so
    from public.case_kept_texts as texts where texts.case_id = target.id
  )
  select coalesce(jsonb_agg(parts.part order by parts.place, parts.written_at), '[]'::jsonb)
  from (
    select kept_part.place, null::timestamptz as written_at, kept_part.part from public.case_kept_parts(target) as kept_part
    union all
    select 1000 + item.place, null::timestamptz,
      case when kept.is_there then item.part || '{"is_reported": false}'::jsonb else item.part end
    from public.case_item_parts(target) as item cross join kept
    where not kept.is_there or (not kept.is_still_so and target.item_type <> 'message')
    union all
    -- The newest five notes of reporters, never who wrote them.
    (select 2000, reports.created_at, public.case_translation_part('report', reports.details, false, 1000)
     from public.reports where reports.case_id = target.id and reports.details is not null
     order by reports.created_at desc limit 5)
    union all
    select 3000, appeals.created_at, public.case_translation_part('appeal', appeals.explanation, false, 4000)
    from public.appeals
    join public.statements_of_reasons as statements on statements.id = appeals.statement_id
    left join public.sanctions on sanctions.id = statements.sanction_id
    where appeals.status = 'open' and target.id in (statements.case_id, sanctions.case_id)
  ) as parts
  where parts.part is not null;
$$;

/* ---------- 7. How long the words stay ---------- */

/**
 * purge_kept_case_texts: deletes kept words that reached their own limit.
 *
 * The limits (Vera and Laura, 26 Dec 2026; docs/retention.md):
 *   - staff took no action: 6 months after the case closed (GDPR art. 5(1)(e): the text of a person who
 *     did nothing wrong must not stay for years because somebody reported it);
 *   - an appeal reversed the decision: the same, because then no action stands;
 *   - an authority's order removed it: 6 months (Regulation (EU) 2021/784 art. 6);
 *   - any other decision: as long as the case. The case's own delete takes the words along.
 * It waits while an appeal is open, while an authority asked to preserve the case (preserve_until) and
 * while the case has evidence about a sexual image of a child: those words go with that evidence.
 * Returns: how many it deleted. Raises: nothing. Called by: run_retention_jobs(), each night.
 */
create function public.purge_kept_case_texts()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  deleted_count integer;
begin
  delete from public.case_kept_texts
  using public.cases
  where cases.id = case_kept_texts.case_id
    and cases.status = 'decided'
    and cases.decided_at + make_interval(months => public.keep_setting('kept_case_text_keep_months', 6)) <= now()
    and (cases.decision = 'no_action' or cases.source = 'authority_order' or public.case_was_overturned(cases.id))
    and coalesce(cases.preserve_until, now()) <= now()
    and not exists (select 1 from public.appeals
                    join public.statements_of_reasons as statements on statements.id = appeals.statement_id
                    where statements.case_id = cases.id and appeals.status = 'open')
    and not exists (select 1 from public.abuse_image_evidence as evidence where evidence.case_id = cases.id);
  get diagnostics deleted_count = row_count;
  return deleted_count;
end;
$$;
comment on function public.purge_kept_case_texts() is
  'Nightly job: deletes the text kept with a case 6 months after it closed without an action that stands, or after an order (S1-E10-40).';
revoke all on function public.purge_kept_case_texts() from public, anon, authenticated;

/**
 * evidence_takes_kept_text: evidence about a sexual image of a child was deleted, because its time ended
 * or because staff reversed the decision: the kept words of that case go at once (Vera).
 */
create function public.evidence_takes_kept_text()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.case_kept_texts where case_kept_texts.case_id = old.case_id;
  return null;
end;
$$;
comment on function public.evidence_takes_kept_text() is
  'Trigger: the kept words of a case go with its evidence about a sexual image of a child (S1-E10-40).';
revoke all on function public.evidence_takes_kept_text() from public, anon, authenticated;
create trigger abuse_image_evidence_takes_kept_text after delete on public.abuse_image_evidence
  for each row execute function public.evidence_takes_kept_text();

-- The same job as before, with the kept texts after the cases.
create or replace function public.run_retention_jobs()
returns integer
language plpgsql security definer
set search_path to ''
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
    'purge_old_staff_recent_records']
  loop
    execute format('select public.%I()', job_name) into removed_count;
    perform public.record_retention_run(job_name, removed_count);
    total_removed := total_removed + removed_count;
  end loop;
  return total_removed;
end;
$$;

/* ---------- 8. What Download my data says about it ---------- */

-- The same list as before, with case_kept_texts.
create or replace function public.data_export_held_tables()
returns table(table_name text, is_included boolean, why_left_out text)
language sql immutable
set search_path to ''
as $$
  values
    ('abuse_image_evidence', false, 'evidence kept for the police about a suspected child abuse image; handing it out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('abuse_image_addresses', false, 'the sign-up and session addresses kept for the police with the evidence above, for 12 months; handing them out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('abuse_image_notices', false, 'a notice that waits until the police report about a suspected child abuse image is logged; naming it before then could harm an investigation (GDPR art. 23; lawyer to check), and once it leaves the person has it as a statement of reasons, which is included'),
    ('abuse_image_reversals', false, 'staff''s own words about a reversed decision on a suspected child abuse image; they can name another person or the police (GDPR art. 15(4) and 23; lawyer to check), and the person reads the outcome in the answer they get'),
    ('account_staff_notes', false, 'staff notes can name other people (a reporter, a linked account) or a safeguarding concern, so they are not in the automatic file; when the person asks for their data, staff copy the notes in by hand after taking out other people''s details (GDPR art. 15(4) and art. 23; lawyer to check)'),
    ('audit_log', false, 'the record of what staff did; the changes it records about the person are in the groups below'),
    ('banned_account_copy_links', false, 'when the link to this copy left, was opened and whether staff checked it first; telling the person about the check could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('brand_assets', false, 'user_id is the staff member who chose a logo, not data about their account'),
    ('case_account_links', false, 'a moderator''s note that two accounts may be one person, kept to spot banned accounts coming back; telling the person would defeat it (GDPR art. 23; lawyer to check)'),
    ('case_actions', false, 'user_id is the staff member who decided; the decisions reach the person as statements of reasons, which are included'),
    ('case_kept_texts', false, 'the text of something reported, as it was then: it can show an open case or another person''s words; when the person asks for their data, staff add the person''s own words by hand, unless that would harm an investigation (GDPR art. 15(4) and 23; S1-E10-40)'),
    ('cases', false, 'open moderation cases; decisions reach the person as statements of reasons, which are included, and an open case may be held back while it is looked into (GDPR art. 23; lawyer to check)'),
    ('compliance_log_entries', false, 'user_id is the staff member who logged an authority order, not data about their account'),
    ('copied_work_notes', true, null),
    ('data_requests', true, null),
    ('featured_picks', false, 'user_id is the staff member who picked a story for Featured this week, not data about their account; the writer is told by a notification, which is in their export'),
    ('guide_reviews', false, 'user_id is the staff member who asked for a guide''s review, not data about their account; the guide itself is staff-written site copy'),
    ('interface_text_overrides', false, 'user_id is the admin who edited interface text, not data about their account'),
    ('list_page_backgrounds', false, 'user_id is the admin who chose a genre or tag page background, not data about their account'),
    ('list_page_lines', false, 'user_id is the admin who wrote the line under a genre or tag page''s title, not data about their account'),
    ('moderated_items', true, null),
    ('on_call_rota', true, null),
    ('page_search_overrides', false, 'user_id is the admin who wrote a page''s search title and description, not data about their account'),
    ('profile_staff_changes', false, 'each change staff made to the member''s details reaches them as a notification naming the detail and quoting the reason, which is in their export; the record itself also holds the staff member''s user ID and the old value, which the audit log keeps too'),
    ('prompt_picks', false, 'user_id is the staff member who chose a story for Prompt picks, not data about their account; the pick itself shows on the Writers'' hub, and the writer''s story is in their own export'),
    ('removed_passages', false, 'the exact words staff removed, which may be someone else''s personal data removed to protect them; the removal itself is in story_revisions'),
    ('safeguarding_referrals', false, 'referrals to the police or a prosecutor; handing them out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('sanctions', true, null),
    ('sign_up_ips', true, null),
    ('staff_custom_role_areas', false, 'user_id is the admin who set an area in a custom role, not data about their account'),
    ('staff_custom_role_holders', true, null),
    ('staff_custom_roles', false, 'user_id is the admin who made the custom role; the roles someone holds are in staff_custom_role_holders'),
    ('staff_interns', true, null),
    ('staff_permissions', true, null),
    ('staff_preferences', false, 'a staff member''s own side menu pins and the kind and ID of the last records they opened: working data of the job, never another person''s details, forgotten after 30 days (S1-E11-42); staff copy it in by hand if the person asks'),
    ('staff_roles', true, null),
    ('story_restrictions', true, null),
    ('story_revisions', true, null),
    ('writer_follow_picks', false, 'user_id is the admin who put a writer in To follow this week, not data about their account; the writer''s place in the list is shown publicly on the Read page');
$$;
