-- APPS-2f and APPS-3d: what the apps ask the database that the website asks in another way.
--
-- Three parts, each with its own notes below:
--   Part 1: who may use an app, and the reading languages (my_app_access, my_reading_languages);
--   Part 2: the safety contacts above a report's reasons (safety_contacts_for);
--   Part 3: a story's moods on its page (get_story_page).
-- One file because they ship in one pull request (972) and nothing of it was live before.

/* ---------- Part 1: app access and reading languages ---------- */

-- APPS-2f: who may use the apps, and the reading languages a member picked, each in one call.
--
-- Staff never reach an app (Robert, 1 Dec 2026; ADR 0017): an account on the staff domain signs in
-- on the website only. The apps ask my_app_access() right after signing in and again at launch, and
-- sign a website-only account out. This is a courtesy on top of the real protection: every admin_*
-- function already refuses a caller without a staff session, whatever the client.
--
-- What it adds:
-- 1. my_app_access(), which also says when a Google or Apple account hasn't joined yet, so an app
--    shows the join step instead of an empty Home.
-- 2. my_reading_languages(), the read half of set_my_reading_languages() (MARKETS-2c). The website
--    reads the profiles column itself; the apps call functions only.
-- Who calls them: apps/kotlin/shared/data (SessionRepository, ReadingLanguagesRepository).
-- Tests: supabase/tests/database/574-apps2f-app-access.test.sql.

/**
 * my_app_access: whether the caller may use the apps.
 *
 * Returns: 'website_only' for a staff account, 'not_joined' for an account with no profile yet
 *   (Google or Apple before the username and date of birth), else 'member'.
 * Raises: insufficient_privilege when nobody is signed in.
 * Where it fits: sign-in in an app -> this -> Home, the join step or signed out again.
 */
create or replace function public.my_app_access()
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
  my_email text;
begin
  -- Step 1: signed in.
  if me is null then
    raise exception 'Sign in first.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: staff, by the account or by the address. The address counts on its own, because a
  -- staff address that has never signed in on the website has no profile to say so.
  select users.email into my_email from auth.users where users.id = me;
  if public.is_staff_domain_account(me) or public.is_staff_email(my_email) then
    return 'website_only';
  end if;
  -- Step 3: a member has a profile; anyone else still has to join.
  if exists (select 1 from public.profiles where profiles.id = me) then
    return 'member';
  end if;
  return 'not_joined';
end;
$$;

comment on function public.my_app_access() is
  'Whether the caller may use the apps: member, not_joined or website_only (staff; APPS-2f).';
revoke all on function public.my_app_access() from public, anon;
grant execute on function public.my_app_access() to authenticated;

/**
 * my_reading_languages: the story languages the caller picked.
 *
 * Returns: the codes in the order ticked, or null when none were picked (the default applies).
 * Raises: insufficient_privilege when nobody is signed in.
 * Where it fits: the apps' Home and lists -> this -> browse_stories(language => ...).
 */
create or replace function public.my_reading_languages()
returns text[]
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
begin
  -- Step 1: signed in.
  if me is null then
    raise exception 'Sign in to read your languages.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: the caller's own pick, nobody else's.
  return (select profiles.reading_languages from public.profiles where profiles.id = me);
end;
$$;

comment on function public.my_reading_languages() is
  'The story languages the caller picked, or null for the default (APPS-2f; MARKETS-2c).';
revoke all on function public.my_reading_languages() from public, anon;
grant execute on function public.my_reading_languages() to authenticated;

/* ---------- Part 2: safety contacts ---------- */

-- APPS-3d: the safety contacts a reader sees above the reasons of a report, in one call.
--
-- The website reads the safety_contacts table and works out the country itself (S1-E10-13a). The
-- apps call functions only, so this one function gives them the same answer: the country's
-- emergency number, children's helpline, child abuse reporting line and youth crisis line, or the
-- two international directories when the country has none.
-- Who calls it: apps/kotlin/shared/data (SafetyContactRepository), for the Report sheet.
-- What it calls: safety_contacts (readable by everyone) and note_safety_contact_gap().
-- Tests: supabase/tests/database/586-apps3d-safety-contacts-for.test.sql.

/**
 * safety_contacts_for: the contacts to show, in the order the website shows them.
 *
 * Inputs: wanted_country, two letters: the country the reader picked, or the connection's for a
 *   signed-out reader; null means "the country of my account".
 * Returns: one row per contact. country_code is the country the contacts are for, or null when the
 *   rows are the international directories. A column with nothing in it is null.
 * Raises: check_violation when wanted_country isn't two letters.
 * Where it fits: Report sheet in an app -> this -> the contacts above the reasons.
 * It runs with the caller's own rights: the contacts are public and an account reads its own row.
 */
create or replace function public.safety_contacts_for(wanted_country text default null)
returns table (
  country_code text,
  kind public.safety_contact_kind,
  label text,
  phone_number text,
  link text,
  opening_hours text,
  opening_hours_ro text
)
language plpgsql
set search_path = ''
as $$
declare
  shown_country text := upper(btrim(wanted_country));
  -- The kinds a reader sees, in order (decided 23 Oct 2026, Q9a); the others are for staff.
  shown_kinds public.safety_contact_kind[] :=
    array['emergency', 'child_helpline', 'csam_hotline', 'crisis_youth']::public.safety_contact_kind[];
  is_covered boolean;
begin
  -- Step 1: the country asked for, else the account's own.
  if shown_country is null and (select auth.uid()) is not null then
    select upper(profiles.country_code) into shown_country
    from public.profiles where profiles.id = (select auth.uid());
  end if;
  if shown_country !~ '^[A-Z]{2}$' then
    raise exception 'A country code has two letters.' using errcode = 'check_violation';
  end if;
  -- Step 2: a country without contacts is counted for staff, never who asked. ZZ holds the
  -- international directories and is never a country.
  is_covered := shown_country is not null and shown_country <> 'ZZ' and exists (
    select 1 from public.safety_contacts
    where safety_contacts.country_code = shown_country and safety_contacts.kind = any (shown_kinds));
  if shown_country is not null and shown_country <> 'ZZ' and not is_covered then
    perform public.note_safety_contact_gap(shown_country);
  end if;
  -- Step 3: the country's contacts, or the directories (Q9c).
  return query
    select case when is_covered then shown_country end,
      contacts.kind, contacts.label, contacts.phone_number, contacts.link,
      contacts.opening_hours, contacts.opening_hours_ro
    from public.safety_contacts as contacts
    where contacts.country_code = case when is_covered then shown_country else 'ZZ' end
      and contacts.kind = any (shown_kinds)
    order by array_position(shown_kinds, contacts.kind), contacts.position;
end;
$$;

comment on function public.safety_contacts_for(text) is
  'The safety contacts of a country (or of the caller''s account), or the international directories (APPS-3d; S1-E10-13a).';
revoke all on function public.safety_contacts_for(text) from public;
-- Signed-out readers too: someone in danger never has to sign in to see a number.
grant execute on function public.safety_contacts_for(text) to anon, authenticated;

/* ---------- Part 3: moods on the story page ---------- */

-- APPS-3d: the story page's answer carries the story's moods (MOODS-1; Android boards B26 to B26d).
--
-- The website doesn't draw moods on the story page; the apps do. Their names come with the page,
-- so an app needs no second call. Everything else in the function is as it was (COUNTRY-3).
-- Who calls it: src/features/reading/api/storyPage.ts and the apps' StoryRepository.
-- What it calls: as before, plus public.moods.
-- Tests: supabase/tests/database/587-apps3d-story-page-moods.test.sql.

/**
 * get_story_page: the public story page as JSON, or null when this reader may not see the story.
 *
 * Inputs: story_slug, the story's address word. Returns: the page, with 'moods' (new here) as a
 *   list of slug, name_en and name_ro, empty when the writer chose none. Raises: nothing.
 * Where it fits: story page -> this -> the page, never with the writer's user ID (ADR 0004).
 */
CREATE OR REPLACE FUNCTION public.get_story_page(story_slug text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  story public.stories;
  caller_id uuid := (select auth.uid());
  is_owner boolean;
begin
  -- Step 1: the story, if it exists and isn't deleted.
  select * into story from public.stories where stories.slug = story_slug and stories.deleted_at is null;
  if not found then
    return null;
  end if;
  is_owner := caller_id is not null and caller_id = story.user_id;
  -- S1-E11-08: a hidden title or cover is masked for readers.
  story := public.story_as_shown(story);

  -- Step 2: readers see it only while a chapter is readable, if their age allows the rating
  -- (rule 18), no moderator hid it and neither side blocks the other (S1-E5-05).
  if not is_owner then
    if not public.story_has_readable_chapter(story.id) then
      return null;
    end if;
    -- CALM-9m: a visitor who isn't logged in also opens an 18+ story's page.
    if not public.visitor_may_open_rating(story.rating) then
      return null;
    end if;
    if public.is_moderated_away('story', story.id) then
      return null;
    end if;
    if public.is_blocked_with(story.user_id) then
      return null;
    end if;
    -- COUNTRY-3: a story hidden in the reader's country (COUNTRY-1) still answers here, so the
    -- book page opens and search engines read it; 'unavailable_here' below tells the page to
    -- refuse the chapters, which get_chapter() refuses anyway.
  end if;

  -- Step 3: the page, with the real author of a classic, else the writer's pen name or
  -- username, and never the user ID.
  return jsonb_build_object(
    'id', story.id,
    'slug', story.slug,
    'title', story.title,
    'blurb', story.blurb,
    'language_code', story.language_code,
    'category_slug', (select categories.slug from public.categories where categories.id = story.category_id),
    'tags', coalesce((
      select jsonb_agg(tags.name order by story_tags.created_at)
      from public.story_tags join public.tags on tags.id = story_tags.tag_id
      -- CMS-1e: readers see only approved tags; a waiting one shows only in the writer's settings.
      where story_tags.story_id = story.id and tags.status = 'approved'), '[]'::jsonb),
    -- APPS-3d: the story's moods (MOODS-1, at most two) with their names, in the list's order.
    'moods', coalesce((
      select jsonb_agg(jsonb_build_object('slug', moods.slug, 'name_en', moods.name_en,
        'name_ro', moods.name_ro) order by moods.position)
      from public.moods where moods.slug = any (story.mood_slugs)), '[]'::jsonb),
    'completion_status', story.completion_status,
    -- CALM-6: "of N" only while a last chapter is marked, and the next scheduled chapter.
    'last_chapter_number', public.story_last_chapter_number(story.id),
    'next_chapter', public.next_chapter_json(story.id),
    'comments_enabled', story.comments_enabled,
    -- CALM-8: the end of a running pause of new comments; null when none runs or it has passed.
    'comments_paused_until', public.running_comment_pause(story),
    'cover', jsonb_build_object('kind', story.cover_kind, 'design', story.cover_design,
      'background', story.cover_background, 'accent', story.cover_accent,
        -- CALM-4: how the cover is drawn and the title's font.
        'style', story.cover_style, 'title_font', story.cover_title_font),
    'labels', jsonb_build_object('rating', story.rating, 'is_fan_fiction', story.is_fan_fiction,
      'is_parody', story.is_parody, 'deals_with_abuse_or_coercion', story.deals_with_abuse_or_coercion,
      'content_note', story.content_note, 'ai_disclosure', story.ai_disclosure,
      'ai_undisclosed_labelled', story.ai_undisclosed_labelled_at is not null,
      -- MATURE-1: an Adult work staff flagged as mature content (boards B23, B23b).
      'mature_content', story.mature_content and story.rating = '18_plus'),
    -- MATURE-1: null, or what the frosted mature gate asks first: answer, age_check or log_in.
    -- Never for the owner; the chapters' text waits in get_chapter() as well.
    'mature_gate', public.mature_gate_for(story),
    -- HISTDOC-1 (board B25): null, or the historical document's year, per-work line and the
    -- acceptance text version, for the gate, the context note and the side note.
    'historical_document', public.historical_document_json(story),
    'writer', (select jsonb_build_object(
        'display_name', public.story_writer_name(story.id, profiles.handle, profiles.pen_name),
        'handle', profiles.handle, 'bio', public.bio_for_caller(profiles),
        'classic_author', public.story_classic_author(story.id))
      from public.profiles where profiles.id = story.user_id),
    'first_published_at', story.first_published_at,
    'last_chapter_published_at', story.last_chapter_published_at,
    'is_public', public.story_has_readable_chapter(story.id),
    -- TRANSLATE-1a: a reader of a later edition sees every chapter of the story, in order.
    'chapters', case when story.edition_of_story_id is not null and not is_owner
      then public.edition_page_chapters(story.id, story.edition_of_story_id)
      else public.story_page_chapters(story.id, is_owner) end,
    'editions', public.story_editions_json(story),
    'edition', public.story_edition_json(story),
    'is_owner', is_owner,
    -- COUNTRY-3: true when the story is hidden in the reader's country; never for the owner.
    'unavailable_here', not is_owner
      and public.story_hidden_here(story.hidden_in_countries, story.user_id),
    -- GAPS-15: the "In the app only" notice (S1-E3-08), only once the apps exist.
    'app_only', public.story_app_only_applies(story.is_app_only),
    'stats', jsonb_build_object(
      -- BOOKS-B2 (board B01, Robert's "As drawn on the canvas", 24 Nov 2026): the reads total is
      -- public, and the likes are the story's own Likes (story_likes), not its chapters'.
      'reads', public.story_read_total(story.id),
      'likes', public.story_like_total(story.id),
      'comments', public.story_comment_total(story.id))
  );
end;
$function$;
