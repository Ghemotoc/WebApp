/*
 * Migration: a writer shares a chapter with up to five people before it is published (story
 * S1-E3-24; Robert, 28 Dec 2026, 07:44 UTC: "Yes, build it now"; the rules are from Vera, PRIVACY,
 * and Nora, SAFETY, 28 Dec 2026).
 *
 * What it adds:
 * 1. The switch `first_readers`, off.
 * 2. first_reader_copies (the fixed copy readers get), first_readers (who may read, one row for each
 *    time a person is added) and first_reader_answers (the answers, one row for each question).
 * 3. The rules: who may read now, what may be shared, what may still be reported.
 * 4. The writer's functions: first_readers_page(), first_reader_person(), share_with_first_readers(),
 *    add_first_reader(), remove_first_reader(), stop_first_readers(), first_reader_answers_received().
 * 5. The reader's functions: first_reader_item(), answer_first_reader_request(), leave_first_readers(),
 *    send_first_reader_answers(); and delete_first_reader_answer() for both.
 * 6. What ends a share by itself: publishing, deleting, a block.
 * The next migration adds reports, notifications, the data copy and the nightly clean-up.
 *
 * Three words: a copy is "live" until it ends; a row is "asked" until the reader presses Read, then
 * "agreed"; a row is "closed" when these two people may no longer share, whatever the reason.
 *
 * No book table changes: the new tables hold the chapter's and story's IDs without a foreign key, because
 * adding one locks those tables, and every answer starts from the live chapter.
 *
 * Flow: the publish window -> share_with_first_readers() -> a notification -> first_reader_item() ->
 * send_first_reader_answers() -> a notification -> first_reader_answers_received().
 * Tested in: supabase/tests/database/715-first-readers.test.sql.
 */

/* ---------- 1. The switch ---------- */

insert into public.feature_flags (key, is_enabled, is_public, description) values
  ('first_readers', false, true,
   'While on, a writer can share a chapter with up to five people before it is published (S1-E3-24). Turn it on only after keep_reported_text, once the Privacy notice has its lines and Vera and Nora have said yes.')
on conflict (key) do nothing;

/* ---------- 2. The tables ---------- */

create table public.first_reader_copies (
  id uuid primary key default gen_random_uuid(),
  -- The writer.
  user_id uuid not null references public.profiles (id),
  -- The story and the chapter. No foreign key on purpose (see the header).
  story_id uuid not null,
  chapter_id uuid not null,
  story_title text not null,
  chapter_title text not null default '',
  -- Which chapter it was: position, kind and kind_number (first_reader_chapter_place()).
  chapter_place jsonb not null,
  language_code text not null,
  -- The text without pictures, videos and link addresses (first_reader_text()).
  body text not null,
  pictures_left_out boolean not null default false,
  layout text not null,
  poem_alignment text not null,
  show_line_numbers boolean not null,
  rating public.story_rating not null,
  questions text[] not null,
  -- When the writer stopped, shared a new version, published or deleted the chapter; empty while live.
  ended_at timestamptz,
  -- When the clean-up emptied a copy that staff hid: the row stays, so the chapter can't be shared again.
  text_removed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint first_reader_copies_three_questions check (cardinality(questions) = 3)
);
comment on table public.first_reader_copies is
  'kind: user_content; reportable: shared_draft
The fixed copy of an unpublished chapter that first readers get, with its three questions (S1-E3-24). Deleted 14 days after it ends, unless a report holds it.';
-- One live copy a chapter.
create unique index first_reader_copies_one_live on public.first_reader_copies (chapter_id) where ended_at is null;
create index first_reader_copies_chapter on public.first_reader_copies (chapter_id, created_at desc);
create index first_reader_copies_writer on public.first_reader_copies (user_id);
create trigger first_reader_copies_set_updated_at
  before update on public.first_reader_copies
  for each row execute function public.set_updated_at();
create trigger first_reader_copies_refuse_user_id_change
  before update on public.first_reader_copies
  for each row execute function public.refuse_user_id_change('user_id');

create table public.first_readers (
  id uuid primary key default gen_random_uuid(),
  -- The writer who added the person.
  user_id uuid not null references public.profiles (id),
  reader_user_id uuid not null references public.profiles (id),
  story_id uuid not null,
  chapter_id uuid not null,
  -- The one "Read". Only the report check needs it, and the writer never hears of it (Vera).
  agreed_at timestamptz,
  -- "No thanks". The writer isn't told, and can't add this person to this chapter again.
  declined_at timestamptz,
  -- The reader left, one blocked the other, a setting changed or something was reported: one state for
  -- all of them, so nobody learns which (Nora).
  closed_at timestamptz,
  -- The writer removed the person, or the share ended.
  removed_at timestamptz,
  answered_at timestamptz,
  -- The copy the last answers belong to: answers are sent once for each copy.
  answered_copy_id uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint first_readers_two_people check (user_id <> reader_user_id)
);
comment on table public.first_readers is
  'kind: user_action
Who may read a shared chapter, one row for each time a person is added (S1-E3-24). Deleted 30 days after the share ends.';
create unique index first_readers_once_a_chapter on public.first_readers (chapter_id, reader_user_id)
  where removed_at is null and closed_at is null;
create index first_readers_chapter on public.first_readers (chapter_id);
create index first_readers_writer on public.first_readers (user_id, created_at desc);
create index first_readers_reader on public.first_readers (reader_user_id);
create trigger first_readers_set_updated_at
  before update on public.first_readers
  for each row execute function public.set_updated_at();

create table public.first_reader_answers (
  id uuid primary key default gen_random_uuid(),
  -- The reader who wrote the answer.
  user_id uuid not null references public.profiles (id),
  writer_user_id uuid not null references public.profiles (id),
  story_id uuid not null,
  chapter_id uuid not null,
  story_title text not null,
  chapter_place jsonb not null,
  -- The copy and the row it was sent for; both may be cleaned up before the answer.
  copy_id uuid not null,
  first_reader_id uuid not null,
  -- The answers sent together share this ID.
  sent_id uuid not null,
  question_number integer not null,
  question text not null,
  body text not null,
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint first_reader_answers_once unique (sent_id, question_number),
  constraint first_reader_answers_question_number check (question_number between 1 and 3),
  constraint first_reader_answers_length check (char_length(body) between 1 and 1000)
);
comment on table public.first_reader_answers is
  'kind: user_content; reportable: first_reader_answer
The answers of first readers, one row for each answered question, read only by the writer and the reader (S1-E3-24). Kept until either deletes it or the chapter or an account goes, plus 14 days.';
create index first_reader_answers_reader on public.first_reader_answers (user_id);
create index first_reader_answers_writer on public.first_reader_answers (writer_user_id);
create index first_reader_answers_chapter on public.first_reader_answers (chapter_id);
create index first_reader_answers_row on public.first_reader_answers (first_reader_id);
create trigger first_reader_answers_set_updated_at
  before update on public.first_reader_answers
  for each row execute function public.set_updated_at();
create trigger first_reader_answers_refuse_user_id_change
  before update on public.first_reader_answers
  for each row execute function public.refuse_user_id_change('user_id');

-- Nobody reads the three tables directly. The writer's row would show a "No thanks", and an ended copy
-- may be read by nobody, so every look goes through a function that leaves those out.
alter table public.first_reader_copies enable row level security;
grant select on public.first_reader_copies to authenticated;
create policy first_reader_copies_no_client on public.first_reader_copies for select to authenticated using (false);
comment on policy first_reader_copies_no_client on public.first_reader_copies is
  'Allows nobody: every look goes through a function that checks who may read now (S1-E3-24).';
alter table public.first_readers enable row level security;
grant select on public.first_readers to authenticated;
create policy first_readers_no_client on public.first_readers for select to authenticated using (false);
comment on policy first_readers_no_client on public.first_readers is
  'Allows nobody: the writer must not see who pressed Read or No thanks (S1-E3-24; Vera, 28 Dec 2026).';
alter table public.first_reader_answers enable row level security;
grant select on public.first_reader_answers to authenticated;
create policy first_reader_answers_no_client on public.first_reader_answers for select to authenticated using (false);
comment on policy first_reader_answers_no_client on public.first_reader_answers is
  'Allows nobody: every look goes through a function that leaves out deleted answers (S1-E3-24).';

-- Which row or which answers a notification is about. A plain ID: the clean-up deletes both.
alter table public.notifications add column first_reader_item_id uuid;
comment on column public.notifications.first_reader_item_id is
  'The first_readers row an invitation is about, or the sent_id of the answers that arrived (S1-E3-24).';

/* ---------- 3. The rules ---------- */

/** How long an ended copy or a deleted answer can still be reported (Nora and Vera, 28 Dec 2026). */
create or replace function public.first_reader_report_time()
returns interval language sql immutable set search_path = '' as $$ select interval '14 days' $$;
comment on function public.first_reader_report_time() is
  'Internal: 14 days, the time an ended copy or a deleted answer can still be reported (S1-E3-24).';
revoke all on function public.first_reader_report_time() from public, anon, authenticated;

/**
 * A chapter's text as first readers get it.
 * Input: the draft's text.
 * Returns: the text without pictures and videos, with links as plain words. Footnotes stay.
 * Why: this would else be a way to send a picture or an address to one person in private (Nora).
 * Where it fits: first_reader_draft() calls it.
 */
create or replace function public.first_reader_text(draft_body text)
returns text
language plpgsql
immutable
set search_path = ''
as $$
declare
  clean text := coalesce(draft_body, '');
begin
  -- Step 1: every picture and video card, with its description.
  clean := regexp_replace(clean, '!\[(?:[^]\\]|\\.)*\]\((?:[^()\\]|\\.|\([^()]*\))*\)', '', 'g');
  -- Step 2: "[words](address)" becomes its words; a footnote, "[note](footnote:)", stays.
  clean := regexp_replace(clean, '\[((?:[^]\\]|\\.)*)\]\((?!footnote:)(?:[^()\\]|\\.|\([^()]*\))*\)', '\1', 'g');
  -- Step 3: "[1]: address" would make a link elsewhere in the text, so its brackets become plain signs.
  clean := regexp_replace(clean, '(^|\n)( {0,3})\[((?:[^]\\]|\\.)+)\]:', '\1\2\\[\3\\]:', 'g');
  return btrim(clean, E' \n');
end;
$$;
comment on function public.first_reader_text(text) is
  'Internal: a draft''s text without pictures, videos and link addresses (S1-E3-24).';
revoke all on function public.first_reader_text(text) from public, anon, authenticated;

/**
 * Whether a person is old enough for a rating.
 * Inputs: the person and the rating. rating_allows() asks the same about the caller; this one works for
 *   someone else, so it reads the country of the account, not of the connection.
 * Where it fits: first_reader_access().
 */
create or replace function public.rating_allows_person(person_id uuid, wanted public.story_rating)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  band public.age_band := public.age_band_of(person_id);
  person public.profiles;
begin
  -- Step 1: the age group. Someone whose age isn't known gets only what is for everyone.
  if wanted = 'all_ages' then
    return true;
  end if;
  if band = 'unknown' or not public.rating_fits_band(wanted, band) then
    return false;
  end if;
  if wanted <> '18_plus' or public.is_feature_enabled('adults_only') then
    return true;
  end if;
  -- Step 2: Adult also needs a full date of birth, and the age check where the law asks for it
  -- (the same rules as rating_allows(); S1-E10-16).
  select * into person from public.profiles where profiles.id = person_id;
  if person.birth_date is null or person.age_check_result in ('13_or_over', 'failed') then
    return false;
  end if;
  return person.age_check_result = '18_or_over'
    or not coalesce(public.setting_value('age_check_countries'), '[]'::jsonb) ? upper(coalesce(person.country_code, ''));
end;
$$;
comment on function public.rating_allows_person(uuid, public.story_rating) is
  'Internal: whether this person is old enough for this rating (S1-E3-24); rating_allows() answers for the caller.';
revoke all on function public.rating_allows_person(uuid, public.story_rating) from public, anon, authenticated;

/**
 * What a copy of a chapter would hold today.
 * Input: the chapter.
 * Returns: one row: the texts, the layout and the rating (the higher of the story's and the chapter's own).
 * Where it fits: make_first_reader_copy() saves it; first_readers_page() compares it with the live copy.
 */
create or replace function public.first_reader_draft(target public.chapters)
returns table (story_title text, chapter_title text, language_code text, body text, pictures_left_out boolean,
  layout text, poem_alignment text, show_line_numbers boolean, rating public.story_rating)
language sql
stable
security definer
set search_path = ''
as $$
  select stories.title, target.draft_title, stories.language_code, public.first_reader_text(target.draft_body),
    target.draft_body ~ '\]\((picture|embed):', target.layout, target.poem_alignment, target.show_line_numbers,
    greatest(stories.rating, public.chapter_own_rating_shown(target))
  from public.stories where stories.id = target.story_id;
$$;
comment on function public.first_reader_draft(public.chapters) is
  'Internal: what a first reader copy of this chapter would hold today (S1-E3-24).';
revoke all on function public.first_reader_draft(public.chapters) from public, anon, authenticated;

/**
 * Why a chapter can't be shared now.
 * Returns: null when it can, else 'published', 'layout' (a recipe or how-to guide keeps its ingredients
 *   and steps outside the text, so a copy would be incomplete), 'hidden' (staff hid the story, the
 *   chapter or an earlier copy), 'rating' (above the writer's own age) or 'empty'.
 * Where it fits: first_readers_page() shows it; first_reader_chapter() refuses with it.
 */
create or replace function public.first_reader_share_problem(target public.chapters)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  draft record;
begin
  if target.status = 'published' then
    return 'published';
  end if;
  if target.layout in ('recipe', 'how_to') then
    return 'layout';
  end if;
  if public.is_moderated_away('story', target.story_id) or public.is_moderated_away('chapter', target.id)
     or exists (select 1 from public.first_reader_copies as copies
                where copies.chapter_id = target.id and public.is_moderated_away('shared_draft', copies.id)) then
    return 'hidden';
  end if;
  select * into draft from public.first_reader_draft(target);
  if not public.writer_may_give_rating(target.user_id, draft.rating) then
    return 'rating';
  end if;
  return case when draft.body = '' then 'empty' end;
end;
$$;
comment on function public.first_reader_share_problem(public.chapters) is
  'Internal: why this chapter can''t be shared with first readers now, or null (S1-E3-24).';
revoke all on function public.first_reader_share_problem(public.chapters) from public, anon, authenticated;

/**
 * Whether a writer and a reader may no longer share.
 * The rules for messages decide: ages, blocks and settings, also for classmates and teachers. While the
 * writer's own account is paused the answer is "not known", so nothing closes because of it.
 */
create or replace function public.first_readers_are_apart(writer_id uuid, reader_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.account_state(writer_id) = 'active' and not public.can_message(writer_id, reader_id);
$$;
comment on function public.first_readers_are_apart(uuid, uuid) is
  'Internal: true when the message rules no longer let this writer reach this reader (S1-E3-24).';
revoke all on function public.first_readers_are_apart(uuid, uuid) from public, anon, authenticated;

/**
 * Closes the rows of people who may no longer share.
 * Inputs: one chapter, or nothing for every chapter (the nightly job).
 * Returns: how many rows it closed. A "No thanks" is closed too, so the writer reads the same words.
 * Where it fits: first_readers_page(), first_reader_item() and purge_first_readers().
 */
create or replace function public.close_parted_first_readers(only_chapter_id uuid default null)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  closed_count integer;
begin
  update public.first_readers set closed_at = now()
  where first_readers.closed_at is null and first_readers.removed_at is null
    and (only_chapter_id is null or first_readers.chapter_id = only_chapter_id)
    and public.first_readers_are_apart(first_readers.user_id, first_readers.reader_user_id);
  get diagnostics closed_count = row_count;
  return closed_count;
end;
$$;
comment on function public.close_parted_first_readers(uuid) is
  'Internal: closes the rows of writers and readers who may no longer share (S1-E3-24).';
revoke all on function public.close_parted_first_readers(uuid) from public, anon, authenticated;

/**
 * Whether a reader may open the shared chapter at this moment.
 * Input: their row.
 * Returns: 'ok'; 'closed' when it is over for these two people; 'waiting' when it is shut for now (an
 *   account isn't active, the rating went up, staff hid something, the share ended or the switch is off).
 *   A raised rating never closes the row, because the writer could guess the reader's age from it.
 * Where it fits: asked at "Read", at every opening and when answers are sent.
 */
create or replace function public.first_reader_access(target public.first_readers)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  copy public.first_reader_copies;
  chapter public.chapters;
  story public.stories;
begin
  -- Step 1: over for these two people.
  if target.closed_at is not null or target.removed_at is not null or target.declined_at is not null
     or public.first_readers_are_apart(target.user_id, target.reader_user_id) then
    return 'closed';
  end if;
  -- Step 2: both accounts are active and the switch is on.
  if not public.is_feature_enabled('first_readers')
     or public.account_state(target.user_id) <> 'active'
     or public.account_state(target.reader_user_id) <> 'active' then
    return 'waiting';
  end if;
  -- Step 3: a live copy of a chapter that is still a draft.
  select * into copy from public.first_reader_copies as copies
  where copies.chapter_id = target.chapter_id and copies.ended_at is null;
  select * into chapter from public.chapters
  where chapters.id = target.chapter_id and chapters.deleted_at is null and chapters.status <> 'published';
  select * into story from public.stories where stories.id = target.story_id and stories.deleted_at is null;
  if copy.id is null or chapter.id is null or story.id is null then
    return 'waiting';
  end if;
  -- Step 4: nothing of it is hidden by staff.
  if public.is_moderated_away('shared_draft', copy.id) or public.is_moderated_away('chapter', chapter.id)
     or public.is_moderated_away('story', story.id) or public.is_moderated_away('profile', target.user_id) then
    return 'waiting';
  end if;
  -- Step 5: the highest rating of the copy, the story and the chapter fits the reader's age now.
  if not public.rating_allows_person(target.reader_user_id,
      greatest(copy.rating, story.rating, public.chapter_own_rating_shown(chapter))) then
    return 'waiting';
  end if;
  return 'ok';
end;
$$;
comment on function public.first_reader_access(public.first_readers) is
  'Internal: ok, waiting or closed: whether this first reader may open the chapter now (S1-E3-24).';
revoke all on function public.first_reader_access(public.first_readers) from public, anon, authenticated;

/**
 * Whether a reader may report a copy.
 * Someone who pressed Read, while they had it and for 14 days after, and someone who is asked now and could
 * press Read: the request shows the story's title, so they needn't open the chapter to report it (Nora). For
 * anyone else, also when the rating shuts it, the copy doesn't exist.
 */
create or replace function public.first_reader_may_report_copy(reader_id uuid, copy public.first_reader_copies)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select copy.text_removed_at is null and (exists (
    select 1 from public.first_readers as readers
    -- When this copy ended for this person; empty while it goes on.
    cross join lateral (select least(copy.ended_at, readers.removed_at, readers.closed_at) as ended_at) as here
    where readers.chapter_id = copy.chapter_id and readers.reader_user_id = reader_id
      and readers.agreed_at <= coalesce(here.ended_at, 'infinity')
      and copy.created_at <= coalesce(here.ended_at, 'infinity')
      and coalesce(here.ended_at, 'infinity') > now() - public.first_reader_report_time())
    -- Asked, not answered yet: the copy they would open.
    or (copy.ended_at is null and exists (
      select 1 from public.first_readers as readers
      where readers.chapter_id = copy.chapter_id and readers.reader_user_id = reader_id
        and readers.agreed_at is null and public.first_reader_access(readers) = 'ok')));
$$;
comment on function public.first_reader_may_report_copy(uuid, public.first_reader_copies) is
  'Internal: whether this person is asked to read this copy, or had it in the last 14 days (S1-E3-24).';
revoke all on function public.first_reader_may_report_copy(uuid, public.first_reader_copies) from public, anon, authenticated;

/**
 * When an answer disappeared.
 * Returns: the first of: deleted by either person, the chapter or story deleted, an account closed.
 *   'infinity' while it can be read. A chapter that is brought back brings its answers back.
 */
create or replace function public.first_reader_answer_gone_at(answer public.first_reader_answers)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select least(answer.deleted_at,
    -- A chapter that is deleted for good has no row any more.
    coalesce((select least(chapters.deleted_at, stories.deleted_at, 'infinity')
              from public.chapters join public.stories on stories.id = chapters.story_id
              where chapters.id = answer.chapter_id), '-infinity'),
    (select min(profiles.deleted_at) from public.profiles
     where profiles.id in (answer.user_id, answer.writer_user_id)));
$$;
comment on function public.first_reader_answer_gone_at(public.first_reader_answers) is
  'Internal: when this answer disappeared; infinity while it can be read (S1-E3-24).';
revoke all on function public.first_reader_answer_gone_at(public.first_reader_answers) from public, anon, authenticated;

/**
 * What the two people see of an answer.
 * Returns: 'shown'; 'removed' (by staff); 'deleted' (the writer can still report it); 'gone' after 14 days.
 */
create or replace function public.first_reader_answer_state(answer public.first_reader_answers)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when public.is_moderated_away('first_reader_answer', answer.id) then 'removed'
    when answer_end.gone_at > now() then 'shown'
    when answer_end.gone_at > now() - public.first_reader_report_time() then 'deleted'
    else 'gone' end
  from (select public.first_reader_answer_gone_at(answer) as gone_at) as answer_end;
$$;
comment on function public.first_reader_answer_state(public.first_reader_answers) is
  'Internal: shown, removed, deleted or gone (S1-E3-24).';
revoke all on function public.first_reader_answer_state(public.first_reader_answers) from public, anon, authenticated;

/* ---------- 4. The writer ---------- */

/**
 * The person behind a typed username, when this writer may share this chapter with them.
 * Inputs: the chapter and the username. The caller is the writer.
 * Returns: the profile, or null. One answer for "no such person", "not allowed", "account not active",
 *   "said No thanks" and "left", so it never tells which (Vera and Nora).
 * The rating isn't asked here: a writer could compare two drafts and learn an age group (Nora and Vera,
 *   28 Dec 2026). first_reader_access() asks it each time the chapter would open.
 * Where it fits: first_reader_person(), the suggestions and add_first_reader_rows().
 */
create or replace function public.first_reader_candidate(target_chapter_id uuid, wanted_handle text)
returns public.profiles
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  writer_id uuid := (select auth.uid());
  person public.profiles;
begin
  select * into person from public.messaging_partner(wanted_handle);
  if person.id is null
     or public.account_state(person.id) <> 'active'
     or not public.can_message(writer_id, person.id)
     or exists (select 1 from public.first_readers as readers
                where readers.chapter_id = target_chapter_id and readers.reader_user_id = person.id
                  and (readers.declined_at is not null or readers.closed_at is not null)) then
    return null;
  end if;
  return person;
end;
$$;
comment on function public.first_reader_candidate(uuid, text) is
  'Internal: the person a writer may add as a first reader, or null without a reason (S1-E3-24).';
revoke all on function public.first_reader_candidate(uuid, text) from public, anon, authenticated;

/**
 * The writer's own draft, ready to share.
 * Input: the chapter's code.
 * Returns: the chapter, locked, so two devices can't share it at the same time.
 * Errors: insufficient_privilege when signed out; check_violation with the hint 'first_readers:off',
 *   ':not_active' (a staff account too), ':not_found' or a reason of first_reader_share_problem().
 * Where it fits: the first step of share_with_first_readers() and add_first_reader().
 */
create or replace function public.first_reader_chapter(chapter_code text)
returns public.chapters
language plpgsql
security definer
set search_path = ''
as $$
declare
  chapter public.chapters;
  problem text;
begin
  if (select auth.uid()) is null then
    raise exception 'Log in to share a chapter.' using errcode = 'insufficient_privilege';
  end if;
  if not public.is_feature_enabled('first_readers') then
    raise exception 'First readers are switched off.' using errcode = 'check_violation', hint = 'first_readers:off';
  end if;
  if not public.is_active_member() then
    raise exception 'This account can''t share now.' using errcode = 'check_violation', hint = 'first_readers:not_active';
  end if;
  select chapters.* into chapter from public.chapters
  join public.stories on stories.id = chapters.story_id
  where chapters.code = chapter_code and chapters.user_id = (select auth.uid())
    and chapters.deleted_at is null and stories.deleted_at is null
  for update of chapters;
  if chapter.id is null then
    raise exception 'There is no such chapter.' using errcode = 'check_violation', hint = 'first_readers:not_found';
  end if;
  problem := public.first_reader_share_problem(chapter);
  if problem is not null then
    raise exception 'This chapter can''t be shared now.' using errcode = 'check_violation', hint = 'first_readers:' || problem;
  end if;
  return chapter;
end;
$$;
comment on function public.first_reader_chapter(text) is
  'Internal: the caller''s own draft, locked and ready to share, or an error with its reason (S1-E3-24).';
revoke all on function public.first_reader_chapter(text) from public, anon, authenticated;

/**
 * Checks one question or answer: plain text, the old Romanian letters put right.
 * Inputs: the text, its longest length and whether line breaks stay (answers) or not (questions).
 * Returns: the clean text, '' when nothing is written.
 * Errors: check_violation with the hint 'first_readers:too_long' or ':html'.
 */
create or replace function public.clean_first_reader_words(words text, longest integer, keeps_lines boolean)
returns text
language plpgsql
immutable
set search_path = ''
as $$
declare
  clean text := replace(public.normalise_romanian_letters(words), E'\r', '');
begin
  clean := case when keeps_lines then regexp_replace(clean, '\n{3,}', E'\n\n', 'g')
    else regexp_replace(clean, '\s+', ' ', 'g') end;
  clean := btrim(clean, E' \n\t');
  if char_length(clean) > longest then
    raise exception 'At most % characters.', longest using errcode = 'check_violation', hint = 'first_readers:too_long';
  end if;
  if public.has_html_tag(clean) then
    raise exception 'HTML tags are not allowed.' using errcode = 'check_violation', hint = 'first_readers:html';
  end if;
  return clean;
end;
$$;
comment on function public.clean_first_reader_words(text, integer, boolean) is
  'Internal: checks one question or answer of first readers (S1-E3-24).';
revoke all on function public.clean_first_reader_words(text, integer, boolean) from public, anon, authenticated;

/**
 * Tells a reader about a chapter that waits for them. One notification a row: a new version replaces the
 * older one. It names the writer and the story only, and no email is sent.
 */
create or replace function public.notify_first_reader(target public.first_readers)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.notifications
  where notifications.user_id = target.reader_user_id and notifications.kind = 'first_reader_invited'
    and notifications.first_reader_item_id = target.id;
  perform public.notify(target.reader_user_id, 'first_reader_invited', target.user_id,
    jsonb_build_object('story_id', target.story_id, 'first_reader_item_id', target.id));
end;
$$;
comment on function public.notify_first_reader(public.first_readers) is
  'Internal: the notification that a chapter waits for this first reader (S1-E3-24).';
revoke all on function public.notify_first_reader(public.first_readers) from public, anon, authenticated;

/**
 * Adds people to a shared chapter.
 * Inputs: the chapter, whose copy is saved already, and the usernames; people who are listed already are
 *   passed over.
 * Rules: at most 5 people at a time and 20 new ones a day for a writer (Nora). Someone who follows the
 *   writer has agreed already, as with messages; anyone else is asked first (Vera).
 * Someone who is too young for the rating is added like anybody else, and the writer isn't told. For them
 *   nothing appears: the chapter stays shut, the notification hidden and agreed_at empty, so they can't
 *   report a copy they never had (Nora, 28 Dec 2026).
 * Errors: check_violation with the hint 'first_readers:cannot_add:<username>', ':full' or ':daily'.
 */
create or replace function public.add_first_reader_rows(chapter public.chapters, handles text[])
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  writer_id uuid := chapter.user_id;
  handle text;
  person public.profiles;
  added public.first_readers;
begin
  -- Two shares at the same moment wait for each other, so the daily limit holds.
  perform pg_advisory_xact_lock(hashtextextended('first_readers:' || writer_id, 0));
  foreach handle in array coalesce(handles, '{}') loop
    -- Step 1: someone who is listed already stays as they are.
    continue when exists (
      select 1 from public.first_readers as readers join public.profile_for_handle(handle) as listed on listed.id = readers.reader_user_id
      where readers.chapter_id = chapter.id and readers.removed_at is null and readers.closed_at is null);
    -- Step 2: the check when a person is added.
    person := public.first_reader_candidate(chapter.id, handle);
    if person.id is null then
      raise exception 'This person can''t be added.' using errcode = 'check_violation',
        hint = 'first_readers:cannot_add:' || btrim(handle, ' @');
    end if;
    -- Step 3: the two limits.
    if (select count(*) from public.first_readers as readers where readers.chapter_id = chapter.id
          and readers.removed_at is null and readers.closed_at is null) >= 5 then
      raise exception 'At most 5 people at a time.' using errcode = 'check_violation', hint = 'first_readers:full';
    end if;
    if (select count(*) from public.first_readers as readers where readers.user_id = writer_id
          and readers.created_at > now() - interval '24 hours') >= 20 then
      raise exception 'At most 20 new people a day.' using errcode = 'program_limit_exceeded', hint = 'first_readers:daily';
    end if;
    -- Step 4: the row and its notification.
    insert into public.first_readers (user_id, reader_user_id, story_id, chapter_id)
    values (writer_id, person.id, chapter.story_id, chapter.id) returning * into added;
    -- A follower has agreed already, unless the chapter is shut for them.
    if public.first_reader_access(added) = 'ok' and exists (
        select 1 from public.follows_users
        where follows_users.user_id = person.id and follows_users.followed_user_id = writer_id) then
      update public.first_readers set agreed_at = now() where first_readers.id = added.id;
    end if;
    perform public.notify_first_reader(added);
  end loop;
end;
$$;
comment on function public.add_first_reader_rows(public.chapters, text[]) is
  'Internal: adds first readers to a chapter, with the check and the limits (S1-E3-24).';
revoke all on function public.add_first_reader_rows(public.chapters, text[]) from public, anon, authenticated;

/**
 * Which chapter a draft is, with the number its writer sees in the editor.
 * Why not chapter_kind_place_json(): that one counts published and scheduled chapters, because it is
 * for readers of the story, so the first draft of a new story would be "chapter 0".
 * Inputs: the chapter (for a translation, the original's place counts).
 * Returns: position, kind, and kind_number among chapters, drafts included (null for a prologue and
 *   the other named kinds).
 */
create or replace function public.first_reader_chapter_place(chapter public.chapters)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('position', originals.position, 'kind', originals.kind,
    'kind_number', case when originals.kind = 'chapter' then
      (select count(*) from public.chapters as earlier
       where earlier.story_id = originals.story_id and earlier.deleted_at is null
         and earlier.kind = 'chapter' and earlier.position <= originals.position) end)
  from public.chapters as originals
  where originals.id = coalesce(chapter.translation_of_chapter_id, chapter.id);
$$;
comment on function public.first_reader_chapter_place(public.chapters) is
  'Internal: a draft chapter''s kind and number as its writer sees them (S1-E3-24).';
revoke all on function public.first_reader_chapter_place(public.chapters) from public, anon, authenticated;

/**
 * Saves the fixed copy that readers get from now on, in place of the one before.
 * Inputs: the chapter and three clean questions.
 * Returns: the new copy.
 */
create or replace function public.make_first_reader_copy(chapter public.chapters, questions text[])
returns public.first_reader_copies
language plpgsql
security definer
set search_path = ''
as $$
declare
  saved public.first_reader_copies;
begin
  update public.first_reader_copies as copies set ended_at = now()
  where copies.chapter_id = chapter.id and copies.ended_at is null;
  insert into public.first_reader_copies (user_id, story_id, chapter_id, story_title, chapter_title, chapter_place,
    language_code, body, pictures_left_out, layout, poem_alignment, show_line_numbers, rating, questions)
  select chapter.user_id, chapter.story_id, chapter.id, draft.story_title, draft.chapter_title,
    public.first_reader_chapter_place(chapter),
    draft.language_code, draft.body, draft.pictures_left_out, draft.layout, draft.poem_alignment,
    draft.show_line_numbers, draft.rating, questions
  from public.first_reader_draft(chapter) as draft
  returning * into saved;
  return saved;
end;
$$;
comment on function public.make_first_reader_copy(public.chapters, text[]) is
  'Internal: ends the live copy of a chapter and saves a new one (S1-E3-24).';
revoke all on function public.make_first_reader_copy(public.chapters, text[]) from public, anon, authenticated;

/**
 * The people a chapter is shared with, as the writer sees them.
 * Returns: a JSON list, oldest first: id, handle, display_name, follows, is_reading, shared_at, answered_at
 *   and answers_id. Never whether someone pressed Read or No thanks, or opened the chapter.
 */
create or replace function public.first_reader_people(target_chapter_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', readers.id,
      'handle', people.handle,
      'display_name', public.display_name(people.handle, people.pen_name),
      'follows', exists (select 1 from public.follows_users where follows_users.user_id = readers.reader_user_id
                           and follows_users.followed_user_id = readers.user_id),
      'is_reading', readers.closed_at is null,
      'shared_at', readers.created_at,
      'answered_at', readers.answered_at,
      'answers_id', (select answers.sent_id from public.first_reader_answers as answers
                     where answers.first_reader_id = readers.id and public.first_reader_answer_state(answers) in ('shown', 'deleted')
                     order by answers.created_at desc limit 1))
    order by readers.created_at, people.handle), '[]')
  from public.first_readers as readers
  join public.profiles as people on people.id = readers.reader_user_id
  where readers.chapter_id = target_chapter_id and readers.removed_at is null
    -- A closed account is gone from the list, as everywhere.
    and people.deleted_at is null;
$$;
comment on function public.first_reader_people(uuid) is
  'Internal: the people a chapter is shared with, as its writer sees them (S1-E3-24).';
revoke all on function public.first_reader_people(uuid) from public, anon, authenticated;

/**
 * People this writer may add: those who follow them or whom they follow, only the ones the check allows,
 * so the list never shows who has blocked them or changed a setting (Nora).
 * Returns: a JSON list of handle, display_name and follows, at most 20.
 */
create or replace function public.first_reader_suggestions(target public.chapters)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with known as (
    -- Followers first: they need no request. At most 60 people are looked at.
    select people.handle, bool_or(links.follows) as follows
    from (select follows_users.user_id as person_id, true as follows from public.follows_users
          where follows_users.followed_user_id = target.user_id
          union all
          select follows_users.followed_user_id, false from public.follows_users
          where follows_users.user_id = target.user_id) as links
    join public.profiles as people on people.id = links.person_id
    where people.handle is not null and not exists (
      select 1 from public.first_readers as readers
      where readers.chapter_id = target.id and readers.reader_user_id = people.id
        and readers.removed_at is null and readers.closed_at is null)
    group by people.handle order by bool_or(links.follows) desc, people.handle limit 60
  )
  select coalesce(jsonb_agg(jsonb_build_object('handle', found.handle, 'display_name', found.display_name,
      'follows', found.follows) order by found.follows desc, lower(found.display_name), found.handle), '[]')
  from (select allowed.handle, public.display_name(allowed.handle, allowed.pen_name) as display_name, known.follows
        from known cross join lateral public.first_reader_candidate(target.id, known.handle) as allowed
        where allowed.id is not null limit 20) as found;
$$;
comment on function public.first_reader_suggestions(public.chapters) is
  'Internal: people a writer may add as first readers (S1-E3-24).';
revoke all on function public.first_reader_suggestions(public.chapters) from public, anon, authenticated;

/**
 * Everything the writer's First readers page shows.
 * Input: the chapter's code.
 * Returns: null for a chapter that isn't the caller's or while the switch is off; else a JSON object with
 *   problem (why it can't be shared, or null), limit, chapter, shared_at, has_changed, questions, people
 *   and suggestions.
 * Where it fits: the First readers page (boards D21 and D21b).
 */
create or replace function public.first_readers_page(chapter_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  chapter public.chapters;
  copy public.first_reader_copies;
  draft record;
  problem text;
begin
  -- Step 1: the caller's own chapter.
  select chapters.* into chapter from public.chapters join public.stories on stories.id = chapters.story_id
  where chapters.code = chapter_code and chapters.user_id = (select auth.uid())
    and chapters.deleted_at is null and stories.deleted_at is null;
  if chapter.id is null or not public.is_feature_enabled('first_readers') then
    return null;
  end if;
  -- Step 2: rows of people who may no longer share are closed first.
  perform public.close_parted_first_readers(chapter.id);
  select * into copy from public.first_reader_copies as copies where copies.chapter_id = chapter.id and copies.ended_at is null;
  select * into draft from public.first_reader_draft(chapter);
  problem := case when public.is_active_member() then public.first_reader_share_problem(chapter) else 'not_active' end;
  -- Step 3: the page.
  return jsonb_build_object(
    'problem', problem,
    'limit', 5,
    -- The rating that readers would get, so the writer can confirm it before sharing (Nora).
    'rating', draft.rating,
    'chapter', jsonb_build_object('code', chapter.code, 'title', chapter.draft_title)
      || public.first_reader_chapter_place(chapter),
    'story', (select jsonb_build_object('slug', stories.slug, 'title', stories.title) from public.stories
              where stories.id = chapter.story_id),
    'shared_at', copy.created_at,
    'has_changed', copy.id is not null
      and (copy.body, copy.chapter_title, copy.story_title, copy.rating, copy.layout, copy.poem_alignment)
        is distinct from (draft.body, draft.chapter_title, draft.story_title, draft.rating, draft.layout, draft.poem_alignment),
    'questions', to_jsonb(copy.questions),
    'people', public.first_reader_people(chapter.id),
    'suggestions', case when problem is null then public.first_reader_suggestions(chapter) else '[]'::jsonb end);
end;
$$;
comment on function public.first_readers_page(text) is
  'The writer''s First readers page for one of their own chapters (S1-E3-24).';
revoke all on function public.first_readers_page(text) from public, anon;
grant execute on function public.first_readers_page(text) to authenticated;

/**
 * Looks up a typed username before the chapter is shared.
 * Inputs: the chapter's code and the username.
 * Returns: a JSON object with handle, display_name and follows, or null when this person can't be added,
 *   without a reason.
 */
create or replace function public.first_reader_person(chapter_code text, wanted_handle text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  chapter public.chapters := public.first_reader_chapter(chapter_code);
  person public.profiles;
begin
  person := public.first_reader_candidate(chapter.id, wanted_handle);
  if person.id is null then
    return null;
  end if;
  return jsonb_build_object('handle', person.handle, 'display_name', public.display_name(person.handle, person.pen_name),
    'follows', exists (select 1 from public.follows_users where follows_users.user_id = person.id
                         and follows_users.followed_user_id = chapter.user_id));
end;
$$;
comment on function public.first_reader_person(text, text) is
  'Whether the caller may add this person as a first reader of their chapter; null without a reason (S1-E3-24).';
revoke all on function public.first_reader_person(text, text) from public, anon;
grant execute on function public.first_reader_person(text, text) to authenticated;

/**
 * Shares a chapter, or shares its new version.
 * Inputs: the chapter's code, the usernames to add (none is fine for a new version) and three questions.
 * Returns: the page as first_readers_page() gives it.
 * Errors: those of first_reader_chapter() and add_first_reader_rows(); 'first_readers:question' when a
 *   question is empty and ':nobody' when nobody would read.
 * Where it fits: "Share chapter 4 with 3 people" and "Share the new version".
 */
create or replace function public.share_with_first_readers(chapter_code text, people text[], questions text[])
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  chapter public.chapters := public.first_reader_chapter(chapter_code);
  clean_questions text[];
  copy public.first_reader_copies;
  reader public.first_readers;
begin
  -- Step 1: three questions of at most 200 characters.
  select array_agg(public.clean_first_reader_words(asked.words, 200, false) order by asked.position) into clean_questions
  from unnest(questions) with ordinality as asked (words, position);
  if coalesce(cardinality(clean_questions), 0) <> 3 or '' = any (clean_questions) then
    raise exception 'Write three questions.' using errcode = 'check_violation', hint = 'first_readers:question';
  end if;
  -- Step 2: the people who read already hear of the new version, once they have agreed.
  perform public.close_parted_first_readers(chapter.id);
  copy := public.make_first_reader_copy(chapter, clean_questions);
  for reader in select * from public.first_readers as readers
                where readers.chapter_id = chapter.id and readers.removed_at is null and readers.closed_at is null
                  and readers.agreed_at is not null loop
    perform public.notify_first_reader(reader);
  end loop;
  -- Step 3: the new people.
  perform public.add_first_reader_rows(chapter, people);
  if not exists (select 1 from public.first_readers as readers
                 where readers.chapter_id = chapter.id and readers.removed_at is null and readers.closed_at is null) then
    raise exception 'Add at least one person.' using errcode = 'check_violation', hint = 'first_readers:nobody';
  end if;
  return public.first_readers_page(chapter_code);
end;
$$;
comment on function public.share_with_first_readers(text, text[], text[]) is
  'Shares the caller''s draft chapter, or its new version, with first readers (S1-E3-24).';
revoke all on function public.share_with_first_readers(text, text[], text[]) from public, anon;
grant execute on function public.share_with_first_readers(text, text[], text[]) to authenticated;

/**
 * Adds one person to a chapter that is shared already. They get the copy the others have.
 * Errors: those of first_reader_chapter() and add_first_reader_rows(); 'first_readers:not_shared'.
 */
create or replace function public.add_first_reader(chapter_code text, wanted_handle text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  chapter public.chapters := public.first_reader_chapter(chapter_code);
  copy public.first_reader_copies;
begin
  select * into copy from public.first_reader_copies as copies where copies.chapter_id = chapter.id and copies.ended_at is null;
  if copy.id is null then
    raise exception 'Share the chapter first.' using errcode = 'check_violation', hint = 'first_readers:not_shared';
  end if;
  perform public.close_parted_first_readers(chapter.id);
  perform public.add_first_reader_rows(chapter, array[wanted_handle]);
  return public.first_readers_page(chapter_code);
end;
$$;
comment on function public.add_first_reader(text, text) is
  'Adds one person to a chapter the caller already shares (S1-E3-24).';
revoke all on function public.add_first_reader(text, text) from public, anon;
grant execute on function public.add_first_reader(text, text) to authenticated;

/**
 * Ends the share of a chapter: nobody can open the copy any more, the writer included. The chapter and
 * the answers stay.
 * Where it fits: stop_first_readers(), the last person removed, and the triggers of part 6.
 */
create or replace function public.end_first_reader_share(target_chapter_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.first_reader_copies as copies set ended_at = now()
  where copies.chapter_id = target_chapter_id and copies.ended_at is null;
  update public.first_readers as readers set removed_at = now()
  where readers.chapter_id = target_chapter_id and readers.removed_at is null;
end;
$$;
comment on function public.end_first_reader_share(uuid) is
  'Internal: ends the share of a chapter with first readers (S1-E3-24).';
revoke all on function public.end_first_reader_share(uuid) from public, anon, authenticated;

/** Stops sharing one of the caller's chapters. Returns the page, or null when it isn't theirs. */
create or replace function public.stop_first_readers(chapter_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Works for a paused account too: stopping is always possible.
  perform public.end_first_reader_share(chapters.id) from public.chapters
  where chapters.code = chapter_code and chapters.user_id = (select auth.uid());
  return public.first_readers_page(chapter_code);
end;
$$;
comment on function public.stop_first_readers(text) is
  'Stops sharing one of the caller''s own chapters with first readers (S1-E3-24).';
revoke all on function public.stop_first_readers(text) from public, anon;
grant execute on function public.stop_first_readers(text) to authenticated;

/**
 * Removes one person from the caller's chapter. The person isn't told; the chapter just closes.
 * Removing the last one ends the share. A row that isn't the caller's changes nothing.
 */
create or replace function public.remove_first_reader(reader_row_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  removed public.first_readers;
begin
  update public.first_readers as readers set removed_at = now()
  where readers.id = reader_row_id and readers.user_id = (select auth.uid()) and readers.removed_at is null
  returning * into removed;
  if removed.id is not null and not exists (
      select 1 from public.first_readers as readers
      where readers.chapter_id = removed.chapter_id and readers.removed_at is null and readers.closed_at is null) then
    perform public.end_first_reader_share(removed.chapter_id);
  end if;
end;
$$;
comment on function public.remove_first_reader(uuid) is
  'Removes a first reader from the caller''s own chapter (S1-E3-24).';
revoke all on function public.remove_first_reader(uuid) from public, anon;
grant execute on function public.remove_first_reader(uuid) to authenticated;

/**
 * The answers one reader sent together, for the writer.
 * Input: their shared ID, from the notification or the page.
 * Returns: null for anyone but the writer and once every answer is gone; else a JSON object with the
 *   reader, the story, the chapter, sent_at and answers (id, question_number, question, state, body only
 *   while it is shown, and reportable_until for a deleted one).
 */
create or replace function public.first_reader_answers_received(answers_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select case when count(*) > 0 then jsonb_build_object(
    'reader', (array_agg(jsonb_build_object('handle', people.handle,
                 'display_name', public.display_name(people.handle, people.pen_name))))[1],
    'story_title', min(answers.story_title),
    'chapter', (array_agg(answers.chapter_place))[1],
    -- The chapter's address, while it isn't deleted, for "Open chapter 4".
    'chapter_code', (select chapters.code from public.chapters
                     where chapters.id = (array_agg(answers.chapter_id))[1] and chapters.deleted_at is null),
    'story_slug', (select stories.slug from public.stories
                   where stories.id = (array_agg(answers.story_id))[1] and stories.deleted_at is null),
    'sent_at', min(answers.created_at),
    'answers', jsonb_agg(jsonb_build_object('id', answers.id, 'question_number', answers.question_number,
        'question', answers.question, 'state', now_is.state,
        'body', case when now_is.state = 'shown' then answers.body end,
        'reportable_until', case when now_is.state = 'deleted'
          then public.first_reader_answer_gone_at(answers) + public.first_reader_report_time() end)
      order by answers.question_number)) end
  from public.first_reader_answers as answers
  cross join lateral (select public.first_reader_answer_state(answers) as state) as now_is
  join public.profiles as people on people.id = answers.user_id
  where answers.sent_id = answers_id and answers.writer_user_id = (select auth.uid()) and now_is.state <> 'gone';
$$;
comment on function public.first_reader_answers_received(uuid) is
  'The answers one first reader sent to the caller, the chapter''s writer (S1-E3-24).';
revoke all on function public.first_reader_answers_received(uuid) from public, anon;
grant execute on function public.first_reader_answers_received(uuid) to authenticated;

/* ---------- 5. The reader ---------- */

/**
 * A shared chapter for its reader.
 * Input: their row's ID, from the notification.
 * Returns: null for anyone else; else a JSON object with state and:
 *   - 'asked': the writer, the story's title and the rating, nothing more about the chapter (Vera), and the
 *     copy's ID, so that they can report it without opening it (Nora);
 *   - 'open': also the copy with its text and questions, and the answers they sent for it;
 *   - 'closed': the answers they sent, the published chapter's address if there is one, and the copy's ID
 *     while they can still report it. Never why it closed.
 * It writes nothing about the visit. Nobody can tell that the chapter was opened.
 */
create or replace function public.first_reader_item(item_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  item public.first_readers;
  copy public.first_reader_copies;
  is_open boolean;
  answer jsonb;
begin
  -- Step 1: the caller's own row, and the check at this moment.
  select * into item from public.first_readers as readers
  where readers.id = item_id and readers.reader_user_id = (select auth.uid());
  if item.id is null or not public.is_feature_enabled('first_readers') then
    return null;
  end if;
  perform public.close_parted_first_readers(item.chapter_id);
  select * into copy from public.first_reader_copies as copies
  where copies.chapter_id = item.chapter_id and copies.ended_at is null;
  -- The second check reads the country of the connection too (rating_allows()).
  is_open := public.first_reader_access(item) = 'ok' and public.rating_allows(copy.rating);
  -- Step 2: before Read: who, which story and its rating.
  select jsonb_build_object('id', item.id,
      'state', case when not is_open then 'closed' when item.agreed_at is null then 'asked' else 'open' end,
      'writer', jsonb_build_object('handle', writers.handle, 'display_name', public.display_name(writers.handle, writers.pen_name)),
      'story_title', case when is_open or item.agreed_at is not null then (public.story_as_shown(stories)).title end,
      'rating', case when is_open then greatest(copy.rating, stories.rating) end)
    into answer
  from public.profiles as writers left join public.stories on stories.id = item.story_id
  where writers.id = item.user_id;
  if item.agreed_at is null then
    return answer || case when is_open then jsonb_build_object('report_copy_id', copy.id) else '{}' end;
  end if;
  -- Step 3: after Read: the copy while it is open, and one's own answers.
  return answer || jsonb_build_object(
    'copy', case when is_open then public.first_reader_copy_json(copy) end,
    'has_answered', coalesce(item.answered_copy_id = copy.id, false),
    'answers', public.first_reader_own_answers(item.id),
    'published', case when not is_open then public.first_reader_published_chapter(item.chapter_id) end,
    'report_copy_id', (select copies.id from public.first_reader_copies as copies
                       where copies.chapter_id = item.chapter_id
                         and public.first_reader_may_report_copy(item.reader_user_id, copies)
                       order by copies.created_at desc, copies.ended_at desc nulls first limit 1));
end;
$$;
comment on function public.first_reader_item(uuid) is
  'A chapter shared with the caller before it is published: the request, the text or that it is closed (S1-E3-24).';
revoke all on function public.first_reader_item(uuid) from public, anon;
grant execute on function public.first_reader_item(uuid) to authenticated;

/** The copy as the reader's page gets it. Never who else reads it, or how many (Vera). */
create or replace function public.first_reader_copy_json(copy public.first_reader_copies)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('id', copy.id, 'title', copy.chapter_title, 'chapter', copy.chapter_place,
    'language_code', copy.language_code, 'body', copy.body, 'word_count', public.count_words(copy.body),
    'pictures_left_out', copy.pictures_left_out, 'layout', copy.layout, 'poem_alignment', copy.poem_alignment,
    'show_line_numbers', copy.show_line_numbers, 'questions', to_jsonb(copy.questions), 'shared_at', copy.created_at);
$$;
comment on function public.first_reader_copy_json(public.first_reader_copies) is
  'Internal: a shared copy as its reader gets it (S1-E3-24).';
revoke all on function public.first_reader_copy_json(public.first_reader_copies) from public, anon, authenticated;

/** The answers a reader sent for one row, newest first, without deleted ones. */
create or replace function public.first_reader_own_answers(reader_row_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', answers.id, 'question_number', answers.question_number,
      'question', answers.question, 'body', answers.body, 'sent_at', answers.created_at)
    order by answers.created_at desc, answers.question_number), '[]')
  from public.first_reader_answers as answers
  where answers.first_reader_id = reader_row_id and public.first_reader_answer_state(answers) = 'shown';
$$;
comment on function public.first_reader_own_answers(uuid) is
  'Internal: the answers a first reader sent and can still read (S1-E3-24).';
revoke all on function public.first_reader_own_answers(uuid) from public, anon, authenticated;

/** Where the chapter is once it is published and the caller may read it: story_slug and chapter_code, or null. */
create or replace function public.first_reader_published_chapter(target_chapter_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('story_slug', stories.slug, 'chapter_code', chapters.code)
  from public.chapters join public.stories on stories.id = chapters.story_id
  where chapters.id = target_chapter_id and chapters.status = 'published'
    and exists (select 1 from public.readable_chapter(stories.slug, chapters.code));
$$;
comment on function public.first_reader_published_chapter(uuid) is
  'Internal: the address of a chapter that was shared before and is published now (S1-E3-24).';
revoke all on function public.first_reader_published_chapter(uuid) from public, anon, authenticated;

/**
 * Answers the question "Read a chapter before it is published?".
 * Inputs: the row's ID and true for Read, false for No thanks.
 * Returns: the item as first_reader_item() gives it. The writer isn't told of either.
 */
create or replace function public.answer_first_reader_request(item_id uuid, should_read boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  item public.first_readers;
begin
  select * into item from public.first_readers as readers
  where readers.id = item_id and readers.reader_user_id = (select auth.uid())
    and readers.agreed_at is null and readers.declined_at is null
  for update;
  if item.id is not null and not should_read then
    -- "No thanks" always works, also when the share has closed.
    update public.first_readers set declined_at = now() where first_readers.id = item.id;
  elsif item.id is not null and public.first_reader_access(item) = 'ok' then
    update public.first_readers set agreed_at = now() where first_readers.id = item.id;
  end if;
  return public.first_reader_item(item_id);
end;
$$;
comment on function public.answer_first_reader_request(uuid, boolean) is
  'Read or No thanks: the caller''s answer to a chapter shared with them (S1-E3-24).';
revoke all on function public.answer_first_reader_request(uuid, boolean) from public, anon;
grant execute on function public.answer_first_reader_request(uuid, boolean) to authenticated;

/** "Stop reading": the reader leaves with one press, at any time. The answers they sent stay. */
create or replace function public.leave_first_readers(item_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.first_readers set closed_at = now()
  where first_readers.id = item_id and first_readers.reader_user_id = (select auth.uid()) and first_readers.closed_at is null;
$$;
comment on function public.leave_first_readers(uuid) is
  'The caller stops reading a chapter shared with them (S1-E3-24).';
revoke all on function public.leave_first_readers(uuid) from public, anon;
grant execute on function public.leave_first_readers(uuid) to authenticated;

/**
 * Sends a reader's answers to the writer, once for each copy.
 * Inputs: the row's ID, the copy they read and three texts; an empty one is left out.
 * Returns: the item as first_reader_item() gives it.
 * Rules: the same check as opening the chapter, and may_keep_writing() in the other direction, because an
 *   answer is a text from the reader to the writer (Vera). Someone who was reading while the writer shared
 *   a new version may still answer the copy they read.
 * Errors: check_violation with the hint 'first_readers:closed', ':answered', ':empty', ':too_long' or ':html'.
 */
create or replace function public.send_first_reader_answers(item_id uuid, read_copy_id uuid, answers text[])
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  item public.first_readers;
  copy public.first_reader_copies;
  sending_id uuid := gen_random_uuid();
begin
  -- Step 1: the check at this moment.
  select * into item from public.first_readers as readers
  where readers.id = item_id and readers.reader_user_id = (select auth.uid()) for update;
  select * into copy from public.first_reader_copies as copies
  where copies.id = read_copy_id and copies.chapter_id = item.chapter_id;
  if item.agreed_at is null or public.first_reader_access(item) <> 'ok'
     or copy.id is null or not public.rating_allows(copy.rating)
     or not public.first_reader_may_report_copy(item.reader_user_id, copy)
     or not public.may_keep_writing(item.reader_user_id, item.user_id) then
    raise exception 'This chapter is closed.' using errcode = 'check_violation', hint = 'first_readers:closed';
  end if;
  -- Step 2: once for each copy, also when the answers were deleted.
  if item.answered_copy_id = copy.id or exists (
      select 1 from public.first_reader_answers as sent where sent.copy_id = copy.id and sent.user_id = item.reader_user_id) then
    raise exception 'These answers are sent already.' using errcode = 'check_violation', hint = 'first_readers:answered';
  end if;
  -- Step 3: a row for each written answer, at most 1,000 characters.
  insert into public.first_reader_answers (user_id, writer_user_id, story_id, chapter_id, story_title, chapter_place,
    copy_id, first_reader_id, sent_id, question_number, question, body)
  select item.reader_user_id, item.user_id, copy.story_id, copy.chapter_id, copy.story_title, copy.chapter_place,
    copy.id, item.id, sending_id, written.position, copy.questions[written.position], written.words
  from (select given.position, public.clean_first_reader_words(given.words, 1000, true) as words
        from unnest(answers[1:3]) with ordinality as given (words, position)) as written
  where written.words <> '';
  if not found then
    raise exception 'Write at least one answer.' using errcode = 'check_violation', hint = 'first_readers:empty';
  end if;
  update public.first_readers set answered_at = now(), answered_copy_id = copy.id where first_readers.id = item.id;
  -- Step 4: the writer hears of it, without the words.
  perform public.notify(item.user_id, 'first_reader_answered', item.reader_user_id,
    jsonb_build_object('story_id', item.story_id, 'first_reader_item_id', sending_id));
  return public.first_reader_item(item_id);
end;
$$;
comment on function public.send_first_reader_answers(uuid, uuid, text[]) is
  'Sends the caller''s answers to the writer of a chapter shared with them, once for each copy (S1-E3-24).';
revoke all on function public.send_first_reader_answers(uuid, uuid, text[]) from public, anon;
grant execute on function public.send_first_reader_answers(uuid, uuid, text[]) to authenticated;

/**
 * Deletes one answer, by its reader or by the writer it was sent to. It disappears for both at once, and
 * the writer can report it for 14 more days (Nora).
 */
create or replace function public.delete_first_reader_answer(answer_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.first_reader_answers as answers set deleted_at = now()
  where answers.id = answer_id and answers.deleted_at is null
    and (select auth.uid()) in (answers.user_id, answers.writer_user_id);
$$;
comment on function public.delete_first_reader_answer(uuid) is
  'Deletes an answer the caller sent or received as part of first readers (S1-E3-24).';
revoke all on function public.delete_first_reader_answer(uuid) from public, anon;
grant execute on function public.delete_first_reader_answer(uuid) to authenticated;

/* ---------- 6. What ends a share by itself ---------- */

/** Publishing or deleting a chapter ends its share (trigger on chapters). */
create or replace function public.chapter_ends_first_reader_share()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.end_first_reader_share(new.id);
  return null;
end;
$$;
comment on function public.chapter_ends_first_reader_share() is
  'Trigger: a published or deleted chapter is no longer shared with first readers (S1-E3-24).';
revoke all on function public.chapter_ends_first_reader_share() from public, anon, authenticated;
create trigger chapters_end_first_reader_share
  after update of status, deleted_at on public.chapters
  for each row
  when ((new.status = 'published' and old.status is distinct from new.status)
        or (new.deleted_at is not null and old.deleted_at is null))
  execute function public.chapter_ends_first_reader_share();

/** Deleting a story ends the shares of its chapters (trigger on stories). */
create or replace function public.story_ends_first_reader_shares()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.end_first_reader_share(copies.chapter_id) from public.first_reader_copies as copies
  where copies.user_id = new.user_id and copies.story_id = new.id and copies.ended_at is null;
  return null;
end;
$$;
comment on function public.story_ends_first_reader_shares() is
  'Trigger: the chapters of a deleted story are no longer shared with first readers (S1-E3-24).';
revoke all on function public.story_ends_first_reader_shares() from public, anon, authenticated;
create trigger stories_end_first_reader_shares
  after update of deleted_at on public.stories
  for each row when (new.deleted_at is not null and old.deleted_at is null)
  execute function public.story_ends_first_reader_shares();

/** A block closes every share between the two people at once, in both directions (trigger on blocks). */
create or replace function public.block_closes_first_readers()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.first_readers as readers set closed_at = now()
  where readers.closed_at is null and readers.removed_at is null
    and ((readers.user_id = new.user_id and readers.reader_user_id = new.blocked_user_id)
         or (readers.user_id = new.blocked_user_id and readers.reader_user_id = new.user_id));
  return null;
end;
$$;
comment on function public.block_closes_first_readers() is
  'Trigger: a block closes the shared chapters between two people (S1-E3-24).';
revoke all on function public.block_closes_first_readers() from public, anon, authenticated;
create trigger blocks_close_first_readers
  after insert on public.blocks
  for each row execute function public.block_closes_first_readers();
