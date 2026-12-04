-- s1_e11_52_featured_note: a short staff note on a Featured pick, shown under the story.
--
-- Story: S1-E11-52, Featured note (STAFF-7; staff redesign approved by Robert, 27 Nov 2026).
--   Staff may add a note of up to 140 characters, in English and in Romanian, to a story in
--   Featured this week ("A quiet ghost story for long evenings."). Discover's Featured band shows
--   it under the story in the reader's language; with no note in that language, nothing shows.
--   The note is staff's own words, never the writer's: it is labelled as ours on the page, and the
--   writer's text is never changed (CLAUDE.md rule 18, "Staff never edit a writer's words").
-- What it changes:
--   - featured_picks.note_en and note_ro: the note in each language, null when there is none.
--   - admin_set_featured_picks(): takes the notes with the list (story ID → {en, ro}); a story
--     saved again keeps the note sent with it. The audit row holds the notes before and after.
--   - admin_featured_notes(): the current picks' notes, for the staff Featured page.
--   - featured_stories_now(): each card carries featured_note {en, ro}.
-- Who calls it: src/features/staff/api/featured.ts (saveFeaturedPicks, fetchFeaturedNotes) and
--   src/features/discovery/api/featured.ts (fetchFeaturedStories).
-- No personal data: staff's words about a public story.

/* ---------- The columns ---------- */

alter table public.featured_picks
  add column note_en text,
  add column note_ro text,
  -- 140 characters at most, and never an empty string: no note is null (S1-E11-52).
  add constraint featured_picks_note_en_length check (
    note_en is null or char_length(note_en) between 1 and 140),
  add constraint featured_picks_note_ro_length check (
    note_ro is null or char_length(note_ro) between 1 and 140);

comment on column public.featured_picks.note_en is
  'Staff''s note under the story on Discover, in English; null for none (S1-E11-52).';
comment on column public.featured_picks.note_ro is
  'Staff''s note under the story on Discover, in Romanian; null for none (S1-E11-52).';

/**
 * featured_note_text: one language's note as it is stored.
 *
 * Inputs: the notes object sent with the list, the story ID and the language ("en" or "ro").
 * Returns: the trimmed note, or null when it is missing or blank.
 * Errors: none here; the column's check refuses a note over 140 characters.
 * Where it fits: admin_set_featured_picks(), for each pick.
 */
create function public.featured_note_text(notes jsonb, story_id uuid, language_code text)
returns text
language sql
immutable
set search_path = ''
as $$
  select nullif(btrim(coalesce(notes -> story_id::text ->> language_code, '')), '');
$$;

/**
 * featured_notes_now: the current picks' notes, with no access check of its own.
 *
 * Inputs: none. Returns: {"<story id>": {"en": … or null, "ro": … or null}} for every current pick.
 * Errors: none.
 * Where it fits: inside admin_set_featured_picks() (the audit row) and admin_featured_notes(),
 *   which check the caller first. Not callable by anon or authenticated.
 */
create function public.featured_notes_now()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_object_agg(featured_picks.story_id::text,
    jsonb_build_object('en', featured_picks.note_en, 'ro', featured_picks.note_ro)), '{}'::jsonb)
  from public.featured_picks where featured_picks.removed_at is null;
$$;

revoke all on function public.featured_notes_now() from public, anon, authenticated;

/* ---------- Saving the list with its notes ---------- */

drop function public.admin_set_featured_picks(uuid[], text);

/**
 * admin_set_featured_picks: replaces Featured this week with these stories, in this order, each
 * with its note (S1-E5-10; notes S1-E11-52).
 *
 * Inputs: the story IDs in order, the reason, and the notes as {"<story id>": {"en": "…",
 *   "ro": "…"}} (left out or empty: no notes).
 * Returns: nothing.
 * Errors: insufficient_privilege for anyone but admins and the owner in a staff session;
 *   check_violation for no reason, too many stories, a story twice, a story that can't be
 *   featured, or a note over 140 characters.
 * Where it fits: Stories › Featured's Save. The audit row holds both lists (story_ids, as before)
 *   and their notes.
 */
create function public.admin_set_featured_picks(
  story_ids uuid[],
  reason text,
  notes jsonb default '{}'::jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  picks uuid[] := coalesce(story_ids, '{}');
  given_notes jsonb := coalesce(notes, '{}'::jsonb);
  before_list uuid[];
  before_notes jsonb;
  refused text;
  pick_position integer;
begin
  -- Step 1: admins and the owner only, in a staff session, with a reason.
  if not public.staff_may('featured', 'act') then
    raise exception 'Only admins can change Featured this week.' using errcode = 'insufficient_privilege';
  end if;
  if reason is null or btrim(reason) = '' then
    raise exception 'Say why you are changing Featured this week.' using errcode = 'check_violation';
  end if;
  -- Step 2: the list's shape: not too long, no story twice.
  if cardinality(picks) > (public.setting_value('featured_max'))::text::integer then
    raise exception 'Featured this week holds at most % stories.',
      (public.setting_value('featured_max'))::text using errcode = 'check_violation';
  end if;
  if cardinality(picks) <> (select count(distinct pick) from unnest(picks) as pick) then
    raise exception 'A story is in the list twice.' using errcode = 'check_violation';
  end if;
  -- Step 3: every story must be one we may put on show (Robert, 6 Nov 2026: 16 or over).
  select public.featured_ineligible_reason(pick) into refused
  from unnest(picks) as pick
  where public.featured_ineligible_reason(pick) is not null
  limit 1;
  if refused is not null then
    raise exception 'A story in the list can''t be featured: %.', refused using errcode = 'check_violation';
  end if;
  -- Step 4: take the old list out (kept as a record) and put the new one in, in order, each with
  -- its note in both languages.
  select coalesce(array_agg(featured_picks.story_id order by featured_picks.position), '{}')
  into before_list
  from public.featured_picks where featured_picks.removed_at is null;
  before_notes := public.featured_notes_now();
  update public.featured_picks set removed_at = now(), updated_at = now() where removed_at is null;
  for pick_position in 1 .. cardinality(picks) loop
    insert into public.featured_picks (story_id, position, user_id, note_en, note_ro)
    values (picks[pick_position], pick_position, (select auth.uid()),
      public.featured_note_text(given_notes, picks[pick_position], 'en'),
      public.featured_note_text(given_notes, picks[pick_position], 'ro'));
  end loop;
  -- Step 5: the audit row with both lists and their notes, in the same transaction.
  perform public.log_staff_action('featured.picks_set', 'featured_picks', null, null, reason,
    jsonb_build_object('story_ids', to_jsonb(before_list), 'notes', before_notes),
    jsonb_build_object('story_ids', to_jsonb(picks), 'notes', public.featured_notes_now()));
  -- Step 6: tell each newly picked writer (not the classics account), once per story.
  insert into public.notifications (user_id, kind, actor_user_ids, actor_count, story_id, is_required)
  select stories.user_id, 'story_featured', '{}'::uuid[], 0, stories.id, false
  from public.stories
  where stories.id = any (picks)
    and not (stories.id = any (before_list))
    and not public.is_classics_account(stories.user_id);
end;
$$;

comment on function public.admin_set_featured_picks(uuid[], text, jsonb) is
  'Admins and the owner: replace Featured this week with its notes, logged with before and after; new writers are told (S1-E5-10, S1-E11-52).';

revoke all on function public.admin_set_featured_picks(uuid[], text, jsonb) from public, anon;
grant execute on function public.admin_set_featured_picks(uuid[], text, jsonb) to authenticated;

/* ---------- Reading the notes back ---------- */

/**
 * admin_featured_notes: the current picks' notes, for the staff Featured page.
 *
 * Inputs: none. Returns: {"<story id>": {"en": "…" or null, "ro": "…" or null}} for every
 *   current pick.
 * Errors: insufficient_privilege for anyone who can't see the Featured area.
 * Where it fits: useFeaturedPicks, beside admin_featured_candidates().
 */
create function public.admin_featured_notes()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Step 1: staff who can see Featured, in a staff session.
  if not public.staff_may('featured', 'view') then
    raise exception 'Only staff with Featured can read its notes.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: one entry per current pick.
  return public.featured_notes_now();
end;
$$;

revoke all on function public.admin_featured_notes() from public, anon;
grant execute on function public.admin_featured_notes() to authenticated;

/* ---------- The band on Discover ---------- */

/**
 * featured_stories_now: the Featured this week cards this reader may see, in staff's order, each
 * with staff's note in both languages (S1-E5-10; note S1-E11-52).
 *
 * Inputs: none; the caller (or a visitor). Returns: a JSON array of story cards, each with
 *   featured_note {en, ro}. Errors: none.
 * Where it fits: useFeaturedStories on Discover; the band picks the reader's language.
 */
create or replace function public.featured_stories_now()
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
  )
  select coalesce(jsonb_agg(
      public.story_card_json(stories.id)
        || jsonb_build_object('featured_note',
          jsonb_build_object('en', featured_picks.note_en, 'ro', featured_picks.note_ro))
      order by featured_picks.position), '[]'::jsonb)
  from public.featured_picks
  join public.stories on stories.id = featured_picks.story_id
  where featured_picks.removed_at is null
    -- The story is still open to everyone and nothing has taken it off show.
    and public.featured_ineligible_reason(stories.id) is null
    -- CLAUDE.md rule 18: never above the reader's rating; rule 6: never across a block.
    and public.rating_allows(stories.rating)
    and not exists (select 1 from blocked where blocked.person_id = stories.user_id)
    -- COUNTRY-1: never a story hidden in the reader's country.
    and not public.story_hidden_here(stories.hidden_in_countries, stories.user_id);
$$;
