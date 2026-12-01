/*
 * C04: a tagline and a website on the profile (board C04-Profile, user story 3.4; a parked
 * follow-up of the design books bundle, Robert: "all of them").
 *
 * What it adds:
 * - profiles.headline: one line under the name ("Mystery stories set in real places in
 *   Romania"), plain text, at most 80 characters, no line breaks; empty by default.
 * - profiles.website_url: one web address, http or https only, at most 200 characters, with no
 *   user name or password part; null by default. The profile shows its host ("inkwolf.ro") as a
 *   link with rel="nofollow ugc noopener" (CLAUDE.md rule 8).
 * - set_my_headline_and_website(): the only way a member changes either (the account gate
 *   applies, as for the bio).
 * - get_writer_profile() sends both, only when the profile is open to the reader (S1-E13-01),
 *   like the bio.
 * - case_item_content() shows both to moderators on a reported profile (rule 6).
 * - erase_closed_account() clears both, like the bio (S1-E13-03; docs/retention.md).
 * Who calls it: the Settings "Headline and bio" section and the profile page.
 */

/*
 * is_profile_website: whether a web address may go on a profile.
 * Input: the address as it would be stored. Returns true for http:// or https:// followed by a
 * host name with a dot (letters, digits, hyphens), an optional port and an optional path, and
 * nothing else: no spaces, no "user@" part (it can make a link look like another site's), no
 * javascript: or data: address. Used by the table's check and by set_my_headline_and_website().
 */
create or replace function public.is_profile_website(address text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select address ~* '^https?://[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)*\.[a-z]{2,}(:[0-9]{1,5})?([/?#][^\s@]*)?$';
$$;

comment on function public.is_profile_website(text) is
  'Whether a web address may go on a profile: http or https, a real host, no spaces or user part (C04).';

revoke execute on function public.is_profile_website(text) from public, anon;
grant execute on function public.is_profile_website(text) to authenticated;

-- Step 1: the two columns, with the rules the table itself keeps.
alter table public.profiles
  add column headline text not null default '',
  add column website_url text;

alter table public.profiles
  add constraint profiles_headline_length check (char_length(headline) <= 80),
  add constraint profiles_headline_one_line check (headline !~ '[\r\n]'),
  add constraint profiles_website_url_shape check (
    website_url is null
    or (char_length(website_url) <= 200 and public.is_profile_website(website_url)));

comment on column public.profiles.headline is
  'One line under the name on the profile, plain text, at most 80 characters; public like the bio (C04).';
comment on column public.profiles.website_url is
  'The person''s own website, http or https, at most 200 characters; public like the bio (C04).';

/*
 * set_my_headline_and_website: saves the signed-in person's tagline and website together.
 * Inputs: new_headline (trimmed, ş/ţ fixed; empty clears it) and new_website (trimmed; an
 * address typed without http gets https:// in front; empty clears it).
 * Returns: {"headline": …, "website_url": …} as saved.
 * Errors: insufficient_privilege for an account that may not write (the account gate,
 * architecture 1.7.8); check_violation with a plain message for a tagline over 80 characters
 * and for an address that isn't a web address.
 * Where it fits: Settings › Headline and bio → this → profiles → get_writer_profile().
 */
create or replace function public.set_my_headline_and_website(new_headline text, new_website text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- A tagline is one line: line breaks become spaces before the rest of the rules.
  cleaned_headline text := btrim(regexp_replace(
    public.normalise_romanian_letters(coalesce(new_headline, '')), '\s+', ' ', 'g'));
  cleaned_website text := nullif(btrim(coalesce(new_website, '')), '');
begin
  -- Step 1: only an account that may write (architecture 1.7.8).
  if not public.is_active_member() then
    raise exception 'Your account can''t change its profile right now.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: the tagline's length, said plainly (the table's check would say the same).
  if char_length(cleaned_headline) > 80 then
    raise exception 'A headline is at most 80 characters.' using errcode = 'check_violation';
  end if;
  -- Step 3: "inkwolf.ro" means https://inkwolf.ro; then the address must be a web address.
  if cleaned_website is not null and cleaned_website !~* '^[a-z][a-z0-9+.-]*:' then
    cleaned_website := 'https://' || cleaned_website;
  end if;
  if cleaned_website is not null
     and (char_length(cleaned_website) > 200 or not public.is_profile_website(cleaned_website)) then
    raise exception 'That isn''t a web address we can link to.' using errcode = 'check_violation';
  end if;
  -- Step 4: save both.
  update public.profiles
  set headline = cleaned_headline, website_url = cleaned_website
  where profiles.id = (select auth.uid());
  return jsonb_build_object('headline', cleaned_headline, 'website_url', cleaned_website);
end;
$$;

comment on function public.set_my_headline_and_website(text, text) is
  'Saves the signed-in person''s tagline (at most 80 characters) and website (C04).';

revoke execute on function public.set_my_headline_and_website(text, text) from public, anon;
grant execute on function public.set_my_headline_and_website(text, text) to authenticated;

/*
 * get_writer_profile: as in WAITLIST-1, plus the tagline and the website, sent only when the
 * profile is open to the reader (S1-E13-01), like the bio.
 */
create or replace function public.get_writer_profile(wanted_handle text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  writer public.profiles;
  is_me boolean;
  i_blocked boolean;
  is_open boolean;
  story_cards jsonb;
begin
  -- Step 1: the live profile behind the username.
  select * into writer from public.profile_for_handle(wanted_handle);
  if not found then
    return null;
  end if;
  is_me := caller_id is not null and caller_id = writer.id;
  -- Step 2: hidden or removed by a moderator: gone for everyone but its owner.
  if not is_me and public.is_moderated_away('profile', writer.id) then
    return null;
  end if;
  -- Step 3: this person blocks the caller: as if there were no such profile.
  if exists (select 1 from public.blocks where blocks.user_id = writer.id and blocks.blocked_user_id = caller_id) then
    return null;
  end if;
  -- Step 4: the caller blocks this person: the header only, so they can unblock.
  i_blocked := exists (select 1 from public.blocks where blocks.user_id = caller_id and blocks.blocked_user_id = writer.id);
  story_cards := case when i_blocked then '[]'::jsonb else public.profile_story_cards(writer.id, is_me) end;
  -- Step 5: the owner's privacy choice (S1-E13-01).
  is_open := public.profile_is_open_to(writer, caller_id);
  -- Step 6: the answer, from the public columns only; can_message never says why (S1-E9-03).
  return jsonb_build_object(
    'handle', writer.handle,
    'display_name', public.display_name(writer.handle, writer.pen_name),
    'pen_name', nullif(btrim(coalesce(writer.pen_name, '')), ''),
    'bio', case when is_open then writer.bio else '' end,
    'headline', case when is_open then writer.headline else '' end,
    'website_url', case when is_open then writer.website_url end,
    'joined_at', case when is_open then writer.created_at end,
    'is_limited', not is_open,
    'is_me', is_me,
    'i_blocked', i_blocked,
    'is_teacher', writer.teacher_badge_since is not null,
    'is_founding_member', writer.founding_member_since is not null,
    'can_message', case when caller_id is null or is_me then null
                        else public.can_message(caller_id, writer.id) end,
    'library_open', not i_blocked and public.library_is_open_to(writer, caller_id),
    'library_audience', case when is_me then writer.library_visible_to end,
    'counts', jsonb_build_object(
      'stories', jsonb_array_length(story_cards),
      'chapters', (select coalesce(sum((story ->> 'chapter_count')::integer), 0) from jsonb_array_elements(story_cards) as story),
      'reads', (select coalesce(sum(chapter_reads.total), 0)
        from public.chapter_reads
        join public.chapters on chapters.id = chapter_reads.chapter_id
        where chapters.story_id in (select (story ->> 'id')::uuid from jsonb_array_elements(story_cards) as story)
          and public.chapter_is_readable(chapters.id))),
    'stories', story_cards
  );
end;
$$;

/* case_item_content: as in CLASS-POINTS part 2, plus a reported profile's tagline and website (C04). */
create or replace function public.case_item_content(target public.cases)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $$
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
  end;
$$;

/* erase_closed_account: as in QA-7, and the tagline and website go with the bio (C04). */
create or replace function public.erase_closed_account(target_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Step 1: the profile: deleted, with its personal details gone.
  update public.profiles
  set deleted_at = coalesce(profiles.deleted_at, now()), birth_year = null, birth_month = null,
      age_checked_at = null, age_check_method = null, pen_name = null, pen_name_changed_at = null,
      bio = '', headline = '', website_url = null, birthday_month = null, region_code = null, country_code = null,
      shows_online_status = false, last_active_at = null, marketing_email_opt_in = false,
      teacher_badge_since = null, messages_from = null, profile_visible_to = null
  where profiles.id = target_user_id;
  -- Step 2: the login: no email, no password, no passkeys, no way back in.
  delete from auth.refresh_tokens where refresh_tokens.user_id = target_user_id::text;
  delete from auth.sessions where sessions.user_id = target_user_id;
  delete from auth.identities where identities.user_id = target_user_id;
  delete from auth.webauthn_credentials where webauthn_credentials.user_id = target_user_id;
  update auth.users
  set email = target_user_id::text || '@deleted.invalid', encrypted_password = '',
      raw_user_meta_data = '{}'::jsonb, phone = null, banned_until = now() + interval '100 years'
  where users.id = target_user_id;
end;
$$;
