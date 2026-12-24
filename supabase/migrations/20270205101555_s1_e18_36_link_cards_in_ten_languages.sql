-- The drawn link preview pictures in every language of the site (S1-E18-36; Robert, 24 Dec 2026, 22:19
-- UTC: "The link previews also need to be localised and translated").
--
-- A shared link shows a drawn picture with a few of the site's own words ("Start reading", "A help page").
-- Those pictures existed in Romanian and English only, so a link shared from the Swedish site had Swedish
-- words beside an English picture (the words follow the link since S1-E18-35). From here on:
-- - the home page's, joining pages', invitation's, private space's and class's pictures, and those of help
--   pages, guides and landing pages, exist in every language of the site (interface_language_codes());
--   a page that isn't translated, or whose picture isn't drawn yet, shows the English one;
-- - a story, chapter, writer, space or thread keeps ONE picture, in the language it has always followed: the
--   story's own, or the writer's or owner's. That language may now be any of the ten;
-- - get_link_preview() also gives the genre in every language, and space_search_head() the no-name picture in
--   every language, so the page can use the one its link asks for;
-- - the worker's claim passes over cards that have not changed, because the hourly job makes every website
--   card due and there are now about five times as many.
-- A member's own words (titles, names, blurbs) are never translated.
--
-- Romanian and English pictures keep their fingerprint, so none of them is drawn again, except those of
-- Romanian stories for adults, whose label was cut ("PENTRU CITITORI…") and is shorter now. The others are made
-- in groups of a hundred by a job that waits while books are loaded and removes itself at the end (part 7).
-- No table is added, so there is no new policy (CLAUDE.md rule 1). Tests: 697.


/* ---------- 1. A card's language ---------- */

/**
 * link_card_language: the language a card's own words are in, for a story's or a member's language.
 * Input: a language code or locale, such as "sv", "pt-BR" or "no"; may be null.
 * Returns: one of interface_language_codes(); English for a language the site doesn't have. Internal.
 */
create or replace function public.link_card_language(language_code text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when public.story_names_in_romanian(given.base) then 'ro'
    -- "Norwegian" and Nynorsk read the site's Norwegian, which is Bokmål.
    when given.base in ('no', 'nn') then 'nb'
    when given.base = any (public.interface_language_codes()) then given.base
    else 'en' end
  from (select split_part(lower(coalesce(language_code, '')), '-', 1) as base) as given;
$$;

/**
 * link_card_fixed_language: which language a card with one picture a language stands for (the site's, the
 * joining pages', the invitation's, a private space's and a class's).
 * Input: the made-up subject from link_card_fixed_subject(). Returns: the language, or null. Internal.
 */
create or replace function public.link_card_fixed_language(subject uuid)
returns text
language sql
immutable
set search_path = ''
as $$
  select codes.code from unnest(public.interface_language_codes()) as codes (code)
  where public.link_card_fixed_subject(codes.code) = subject
  limit 1;
$$;

/**
 * link_card_fixed_details: what a card that names nothing shows: only its kind and language.
 * Input: the kind and the made-up subject. Returns: the details, or null for an unknown subject. Internal.
 */
create or replace function public.link_card_fixed_details(kind text, subject uuid)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select jsonb_build_object('kind', kind, 'language', fixed.language)
  from (select public.link_card_fixed_language(subject) as language) as fixed
  where fixed.language is not null;
$$;


/* ---------- 2. Help pages, guides and landing pages ---------- */

/**
 * link_card_cms_version_counts: may a help page's or guide's version have a card? A published version for
 * every country, in a language of the site, live today or waiting for its date.
 * Input: the version. Returns: true or false. Internal.
 */
create or replace function public.link_card_cms_version_counts(version_row public.cms_versions)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select version_row.status = 'published' and version_row.market_code is null
    and not version_row.is_removal
    and version_row.language_code = any (public.interface_language_codes())
    and (version_row.show_from > public.romania_today()
         or exists (select 1 from public.cms_live_versions(version_row.content_kind) as live
                    where live.id = version_row.id));
$$;

/**
 * link_card_landing_languages: the languages a landing page's version has a card in: Romanian and English
 * always, as before, and every other language of the site its first hero has a title in.
 * Input: the version's content. Returns: the language codes. Internal.
 */
create function public.link_card_landing_languages(content jsonb)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select array_agg(codes.code order by codes.place)
  from unnest(public.interface_language_codes()) with ordinality as codes (code, place)
  left join lateral (
    -- The first hero block: the one the page's words come from (landingPageWords()).
    select blocks.block
    from jsonb_array_elements(case when jsonb_typeof(content -> 'blocks') = 'array'
                                   then content -> 'blocks' else '[]'::jsonb end)
      with ordinality as blocks (block, place)
    where blocks.block ->> 'kind' = 'hero'
    order by blocks.place limit 1
  ) as hero on true
  where codes.code in ('ro', 'en')
    or btrim(coalesce(hero.block #>> array[codes.code, 'title'], '')) <> '';
$$;
revoke execute on function public.link_card_landing_languages(jsonb) from public, anon, authenticated;
comment on function public.link_card_landing_languages(jsonb) is
  'Internal: the languages a landing page''s version has a link card in (S1-E18-36).';

/**
 * link_card_landing_details: what a landing page's card in one language may show.
 * Input: the made-up subject from link_card_landing_subject(). Returns: the details, or null when the page
 * isn't live with this version or isn't written in the language. Internal.
 */
create or replace function public.link_card_landing_details(subject uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  version_row public.landing_page_versions;
  found_version_id uuid;
  card_language text;
  page_type text;
  hero jsonb;
begin
  -- Step 1: which version and language the made-up ID stands for (published versions are few).
  -- PL/pgSQL takes a row variable only on its own in an INTO list, so the row is read after.
  select versions.id, wanted.language into found_version_id, card_language
  from public.landing_page_versions as versions
  cross join unnest(public.link_card_landing_languages(versions.content)) as wanted(language)
  where versions.status = 'published'
    and public.link_card_landing_subject(versions.id, wanted.language) = subject
  limit 1;
  if card_language is null then
    return null;
  end if;
  select * into version_row from public.landing_page_versions where id = found_version_id;
  -- Step 2: the page is live (or waiting) with this version, and not taken down.
  select pages.page_type into page_type from public.landing_pages as pages
  where pages.id = version_row.page_id and pages.archived_at is null;
  if page_type is null
     or (version_row.take_down_on is not null and version_row.take_down_on <= public.romania_today())
     or not (version_row.show_from > public.romania_today()
             or (public.landing_page_live_version(version_row.page_id)).id = version_row.id) then
    return null;
  end if;
  -- Step 3: the hero block, the one the page's words come from.
  select block into hero
  from jsonb_array_elements(case when jsonb_typeof(version_row.content -> 'blocks') = 'array'
                                 then version_row.content -> 'blocks' else '[]'::jsonb end) as block
  where block ->> 'kind' = 'hero'
  limit 1;
  -- Step 4: the card's words. Romanian and English cards keep the details they had, so none of
  -- them is drawn again; another language adds its own words to the hero.
  return jsonb_build_object(
    'kind', 'landing',
    'language', card_language,
    'page_type', page_type,
    'theme', version_row.content -> 'theme',
    'hero', jsonb_build_object(
      'ro', jsonb_build_object('title', hero #> '{ro,title}', 'intro', hero #> '{ro,intro}'),
      'en', jsonb_build_object('title', hero #> '{en,title}', 'intro', hero #> '{en,intro}'))
      || case when card_language in ('ro', 'en') then '{}'::jsonb
              else jsonb_build_object(card_language, jsonb_build_object(
                'title', hero #> array[card_language, 'title'], 'intro', hero #> array[card_language, 'intro']))
         end,
    'search', version_row.content -> 'search');
end;
$$;

revoke all on function public.link_card_landing_details(uuid) from public, anon, authenticated;

/**
 * link_card_details: as in parts 1 and 2, with the website's kinds.
 * Inputs: kind and subject, as in link_cards. Internal: the worker's claim and save.
 */
create or replace function public.link_card_details(kind text, subject uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select case kind
    when 'story' then public.link_card_story_details(subject)
    when 'writer' then public.link_card_writer_details(subject)
    when 'chapter' then public.link_card_chapter_details(subject)
    when 'space' then public.link_card_space_details(subject)
    when 'thread' then public.link_card_thread_details(subject)
    when 'private_space' then public.link_card_fixed_details(kind, subject)
    when 'class' then public.link_card_fixed_details(kind, subject)
    when 'site' then public.link_card_one_a_language_details(kind, subject)
    when 'join' then public.link_card_one_a_language_details(kind, subject)
    when 'invite' then public.link_card_one_a_language_details(kind, subject)
    when 'help' then public.link_card_help_details(subject)
    when 'guide' then public.link_card_guide_details(subject)
    when 'landing' then public.link_card_landing_details(subject)
  end;
$$;

/**
 * link_card_mark_landing_change: trigger function. A published landing page version gets a card in each of
 * its languages, and every card of a changed page is due again. Returns: null (an "after" trigger).
 */
create or replace function public.link_card_mark_landing_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  changed_page_id uuid;
begin
  -- Step 1: which page; a published version gets its cards.
  if tg_table_name = 'landing_page_versions' then
    changed_page_id := new.page_id;
    if new.status = 'published' then
      insert into public.link_cards (subject_kind, subject_id)
      select 'landing', public.link_card_landing_subject(new.id, wanted.language)
      from unnest(public.link_card_landing_languages(new.content)) as wanted (language)
      on conflict on constraint link_cards_one_per_subject do update set stale = true;
    end if;
  else
    changed_page_id := new.id;
  end if;
  -- Step 2: every card of the page is due again (archiving withdraws them).
  update public.link_cards set stale = true
  where link_cards.subject_kind = 'landing' and not link_cards.stale
    and link_cards.subject_id in (
      select public.link_card_landing_subject(versions.id, wanted.language)
      from public.landing_page_versions as versions
      cross join unnest(public.interface_language_codes()) as wanted (language)
      where versions.page_id = changed_page_id);
  return null;
end;
$$;


/* ---------- 3. The card a page asks for ---------- */

/**
 * landing_link_card: a landing page's drawn card, for its preview.
 * Input: the page's name and the language its address or link asks for.
 * Returns: { path, alt }, the English card when that language has none yet, or null. Anyone may call it.
 */
create or replace function public.landing_link_card(page_slug text, wanted_language text default 'ro')
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    public.link_card_of('landing',
      public.link_card_landing_subject(live.id, public.link_card_language(wanted_language))),
    public.link_card_of('landing', public.link_card_landing_subject(live.id, 'en')))
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug = lower(btrim(page_slug)) and pages.archived_at is null and live.id is not null
    and (live.take_down_on is null or live.take_down_on > public.romania_today());
$$;

/**
 * website_link_card: a website page's drawn card, for its preview.
 * Input: home_page, help_page, guide, join or invite; the page's key; the language wanted.
 * Returns: { path, alt }: the page's own card in that language, else in English, else the site's card in
 * that language, else in English; or null while none is drawn. Anyone may call it.
 */
create or replace function public.website_link_card(
  wanted_kind text, wanted_key text default null, wanted_language text default 'ro')
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  card_language text := public.link_card_language(wanted_language);
  fixed_kind text := case when wanted_kind in ('join', 'invite') then wanted_kind else 'site' end;
  card jsonb;
begin
  if wanted_kind in ('help_page', 'guide') then
    -- The version visitors read today whose picture is drawn, in the card's language or English.
    select drawn.card into card
    from public.cms_live_versions(wanted_kind) as live
    cross join lateral (select public.link_card_of(
      case wanted_kind when 'help_page' then 'help' else 'guide' end, live.id) as card) as drawn
    where live.entry_key = wanted_key and live.market_code is null
      and live.language_code in (card_language, 'en') and drawn.card is not null
    order by (live.language_code = card_language) desc
    limit 1;
  end if;
  -- P05: the site card is the home page's and every other page's fallback.
  return coalesce(card,
    public.link_card_of(fixed_kind, public.link_card_fixed_subject(card_language)),
    public.link_card_of(fixed_kind, public.link_card_fixed_subject('en')));
end;
$$;


/* ---------- 4. The genre in every language ---------- */

/**
 * genre_name_in: a genre's name in one language of the site.
 * Input: the genre and the language (any code; link_card_language() reads it).
 * Returns: the name, in English when the genre has none in that language. Internal.
 */
create function public.genre_name_in(genre public.genres, wanted_language text)
returns text
language sql
stable
set search_path = ''
as $$
  select case public.link_card_language(wanted_language)
    when 'ro' then genre.name_ro
    when 'en' then genre.name_en
    else coalesce(nullif(btrim(genre.names ->> public.link_card_language(wanted_language)), ''), genre.name_en)
  end;
$$;
revoke execute on function public.genre_name_in(public.genres, text) from public, anon, authenticated;
comment on function public.genre_name_in(public.genres, text) is
  'Internal: a genre''s name in one language of the site, else in English (S1-E18-36).';

/**
 * story_genre_name: the genre a story is shown with, in one language.
 * Input: the story and the language. Returns: the name, or null for a story with no genre and no
 * recommended tag. Internal (link cards and get_link_preview()).
 */
create or replace function public.story_genre_name(target_story_id uuid, story_language text)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    -- Step 1: the writer's first genre (S1-E3-01).
    (select public.genre_name_in(genres, story_language)
     from public.stories
     join public.genres on genres.slug = stories.genre_slugs[1]
     where stories.id = target_story_id),
    -- Step 2: the genre staff linked to one of its tags (TAGLINKS-1), first tag first.
    (select public.genre_name_in(genres, story_language)
     from public.story_tags
     join public.tags on tags.id = story_tags.tag_id
     join public.genres on genres.slug = tags.genre_slug
     where story_tags.story_id = target_story_id and tags.status = 'approved'
     order by story_tags.created_at, tags.name
     limit 1),
    -- Step 3: otherwise the first recommended tag, as before (CALM-9s).
    (select coalesce(
              (select tag_names.name from public.tag_names
               where tag_names.tag_id = tags.id and tag_names.language_code = story_language
               limit 1),
              tags.name)
     from public.story_tags
     join public.tags on tags.id = story_tags.tag_id
     where story_tags.story_id = target_story_id
       and tags.status = 'approved' and tags.is_recommended
     order by story_tags.created_at, tags.name
     limit 1));
$$;

/**
 * get_link_preview: a story's public details for its shared link, its search tags and its footer. S1-E18-36
 * adds genre_names; the rest is as ADULT-18b left it.
 * Input: the story's slug and, for a chapter's link, the chapter's code.
 * Returns: the details, or null when there is no public preview. Anyone may call it.
 */
create or replace function public.get_link_preview(story_slug text, chapter_code text default NULL::text)
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare
  story public.stories;
  chapter public.chapters;
  chapter_part jsonb;
begin
  -- Step 1: a live story with at least one chapter published once, not hidden by a moderator.
  -- A private story is the writer's alone (NEW-1) and a class-only story is the class's
  -- (S1-E8-11): neither has a public preview (S1-E11-36).
  select * into story from public.stories
  where stories.slug = story_slug and stories.deleted_at is null and stories.first_published_at is not null;
  if not found or story.visibility = 'private' or story.class_only
     or public.is_moderated_away('story', story.id) then
    return null;
  end if;
  -- S1-E11-08: a link preview never shows a hidden title or cover.
  story := public.story_as_shown(story);
  -- Step 2: the chapter, when the address names one; it must be readable.
  if chapter_code is not null then
    select * into chapter from public.chapters
    where chapters.code = chapter_code and chapters.story_id = story.id;
    if not found or not public.chapter_is_readable(chapter.id) then
      return null;
    end if;
    chapter_part := jsonb_build_object('code', chapter.code, 'title', chapter.published_title);
  end if;
  -- Step 3: the preview. The same details for every rating (Robert, 11 Nov 2026); only the text
  -- stays closed to visitors on 16+ and 18+ (Q6), which `hides_text` tells the caller.
  return jsonb_build_object(
    'slug', story.slug,
    'title', story.title,
    'rating', public.chapter_rating_shown(story, chapter),
    'language_code', story.language_code,
    'hides_text', public.chapter_rating_shown(story, chapter) in ('16_plus', '18_plus'),
    -- Only a public story is for search engines; an unlisted one is shared by its link only.
    -- INDEX-16: and only when the writer's switch allows it, never under 16 (Robert, 3 and 16 Dec 2026).
    'is_listed', story.visibility = 'public'
      and public.story_writer_allows_search(story.classic_author_id, story.user_id),
    'is_app_only', public.story_app_only_applies(story.is_app_only),
    'is_hidden_somewhere', cardinality(story.hidden_in_countries) > 0,
    'blurb', story.blurb,
    -- The username links to the profile; a classic's author has none (S1-E5-06).
    'writer', (select jsonb_build_object(
        'display_name', public.story_writer_name(story.id, profiles.handle, profiles.pen_name),
        'handle', case when story.classic_author_id is null then profiles.handle end,
        -- FOOTER-SEO-1: a translated classic's translator, for the full credit in the page's title
        -- and the footer's statement; null for every other story.
        'translator_name', (select works.translator_name from public.classic_works as works
          where works.story_id = story.id))
      from public.profiles where profiles.id = story.user_id),
    'cover', jsonb_build_object(
      'kind', story.cover_kind, 'design', story.cover_design,
      'background', story.cover_background, 'accent', story.cover_accent,
        -- CALM-4: how the cover is drawn and the title's font.
        'style', story.cover_style, 'title_font', story.cover_title_font),
    'category_slug', (select categories.slug from public.categories where categories.id = story.category_id),
    'genre', public.story_genre_name(story.id, story.language_code),
    -- S1-E18-36: the same genre in every language of the site, for a preview in the sharer's.
    'genre_names', (select jsonb_object_agg(codes.code, public.story_genre_name(story.id, codes.code))
                    from unnest(public.interface_language_codes()) as codes (code)),
    'tags', public.story_search_tags(story.id, story.language_code),
    'first_published_at', story.first_published_at,
    'updated_at', greatest(story.updated_at, story.last_chapter_published_at),
    'editions', public.story_public_editions(story),
    'chapter', chapter_part,
    -- 13b-2: a chapter's link shows its own card (board P02, sky); a classic's chapter, or a
    -- chapter whose card isn't drawn yet, the story's.
    'card', case
      when chapter.id is not null then coalesce(public.link_card_of('chapter', chapter.id),
                                                public.link_card_of('story', story.id))
      else public.link_card_of('story', story.id) end);
end;
$$;


/* ---------- 5. A private space's or class's page ---------- */

/**
 * space_search_head: what a space's page may tell search engines and shared links. S1-E18-36 adds cards, the
 * no-name picture by language; card is now the English one, the site's main language (LANG-1).
 * Input: the space's slug and, for a thread's page, the thread's number.
 * Returns: { indexable, card, description, thread, cards }. Anyone may call it.
 */
create or replace function public.space_search_head(wanted_slug text, wanted_thread_number bigint default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  space public.spaces;
  is_searchable boolean;
  card jsonb;
  -- The no-name card in each language it is drawn in (S1-E18-36); null for a public space.
  cards jsonb;
  space_description text;
  found_thread_id uuid;
  thread_details jsonb;
begin
  -- Step 1: the live space behind the slug; none has no card and stays out of search.
  select * into space from public.spaces
  where spaces.slug = wanted_slug and spaces.deleted_at is null
  limit 1;
  if not found then
    return jsonb_build_object('indexable', false, 'card', null, 'description', null, 'thread', null);
  end if;
  is_searchable := public.space_is_searchable(space.id);
  -- Step 2: a fully public space: the thread's card and details (title and space name, for the
  -- page's description), else the space's card and description.
  if is_searchable then
    if wanted_thread_number is not null then
      select forum_threads.id into found_thread_id
      from public.forum_threads
      join public.forums on forums.id = forum_threads.forum_id
      where forums.space_id = space.id and forum_threads.thread_number = wanted_thread_number
        and forum_threads.deleted_at is null
      limit 1;
      if found_thread_id is not null then
        card := public.link_card_of('thread', found_thread_id);
        -- Null for a thread moderators hid, which then gets the space's words.
        thread_details := public.link_card_thread_details(found_thread_id);
      end if;
    end if;
    if thread_details is null then
      space_description := nullif(btrim(space.description), '');
    end if;
    card := coalesce(card, public.link_card_of('space', space.id));
  -- Step 3: any other live space: the card that names nothing (P07), and no description.
  elsif not public.is_moderated_away('space', space.id) then
    -- S1-E18-36: in every language, so the page can show the one its link asks for; English is
    -- the site's main language, so it stands in for the rest.
    select jsonb_object_agg(drawn.code, drawn.card) into cards
    from (select codes.code, public.link_card_of(
                   case when space.kind = 'class' then 'class' else 'private_space' end,
                   public.link_card_fixed_subject(codes.code)) as card
          from unnest(public.interface_language_codes()) as codes (code)) as drawn
    where drawn.card is not null;
    card := coalesce(cards -> 'en', cards -> 'ro');
  end if;
  return jsonb_build_object('indexable', is_searchable, 'card', card, 'description', space_description,
    'thread', thread_details, 'cards', cards);
end;
$$;

comment on function public.space_search_head(text, bigint) is
  'Whether a space''s pages may be listed by search engines, the link card its links show (the space''s or thread''s, or one that names nothing for a private space or class) and a fully public space''s description or public thread''s title and space name for the page''s og:description, by slug (GROWTH-4, NEWLOOK-13b, LINKCARDS-FIT Version 97).';

/* ---------- 5. Every card drawn again ---------- */

/**
 * link_card_drawing_version: 'v96', canvas Version 96's fit system (see LINKCARDS-V88 for why a
 * new drawing needs a new version).
 */
create or replace function public.link_card_drawing_version()
returns text
language sql
immutable
set search_path = ''
as $$
  select 'v96'::text;
$$;


/* ---------- 6. The worker ---------- */

/**
 * link_card_worker_claim: the next cards to draw, with what each may show, and the files to delete.
 * Input: how many cards to draw, 50 at most. Returns: { due, withdrawn }. Service role only.
 */
create or replace function public.link_card_worker_claim(batch_size integer default 25)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  card public.link_cards;
  details jsonb;
  version text;
  due jsonb := '[]'::jsonb;
  withdrawn jsonb := '[]'::jsonb;
  wanted_cards integer := least(greatest(coalesce(batch_size, 25), 1), 50);
begin
  for card in
    select * from public.link_cards
    where link_cards.stale
      and (link_cards.claimed_at is null or link_cards.claimed_at < now() - interval '5 minutes')
    order by (link_cards.subject_kind in ('site', 'join', 'invite')) desc, link_cards.updated_at
    -- S1-E18-36: look at up to 200, because most cards the hourly job makes due have not changed.
    -- Only a changed card counts towards the batch; a batch of four unchanged ones used to end the call.
    limit 200
    for update skip locked
  loop
    exit when jsonb_array_length(due) >= wanted_cards;
    -- Step 1: a claim that ran out means the call that drew it died (the processor limit): count
    -- it, and give up on this card for now after three in a row.
    if card.claimed_at is not null then
      if card.draw_failures + 1 >= 3 then
        update public.link_cards set stale = false, claimed_at = null, draw_failures = 0
        where link_cards.id = card.id;
        raise warning 'link card % (%) stopped drawing three times in a row; due again on its next change',
          card.id, card.subject_kind;
        continue;
      end if;
      card.draw_failures := card.draw_failures + 1;
    end if;
    details := public.link_card_details(card.subject_kind, card.subject_id);
    -- Step 2: no card allowed any more: forget the file now (no 30-day grace) and say which.
    if details is null then
      if card.file_path is not null then
        withdrawn := withdrawn || to_jsonb(card.file_path);
      end if;
      update public.link_cards
      set file_path = null, alt_text = null, drawn_version = null, stale = false, claimed_at = null,
          draw_failures = 0,
          previous_file_path = coalesce(card.file_path, card.previous_file_path),
          replaced_at = case when card.file_path is null then card.replaced_at end
      where link_cards.id = card.id;
      continue;
    end if;
    version := public.link_card_fingerprint(details);
    -- Step 3: drawn (or found undrawable) from the same details and drawing already: nothing to do.
    if card.drawn_version = version then
      update public.link_cards set stale = false, claimed_at = null, draw_failures = 0
      where link_cards.id = card.id;
      continue;
    end if;
    -- Step 4: due for drawing.
    update public.link_cards set claimed_at = now(), draw_failures = card.draw_failures
    where link_cards.id = card.id;
    due := due || jsonb_build_object('card_id', card.id, 'version', version, 'details', details);
  end loop;
  return jsonb_build_object('due', due, 'withdrawn', withdrawn);
end;
$$;

comment on function public.link_card_worker_claim(integer) is
  'The link cards due for drawing with what each may show (the site, join and invitation cards first), and the files of withdrawn cards; service role only (NEWLOOK-13b, LINKCARDS-V88).';
revoke all on function public.link_card_worker_claim(integer) from public, anon, authenticated;
grant execute on function public.link_card_worker_claim(integer) to service_role;

/* ---------- 4. Saving what the worker drew ---------- */

/**
 * link_card_worker_release: lets go of one claimed card the worker couldn't draw. A failed card
 * counts one failure and, after three in a row, stops being due until its next change (with a
 * warning in the database log); a card the call had no time for is only let go. Either way it
 * goes to the back of the queue (its updated_at moves). Inputs: the card's ID and true for a
 * failure. Returns: nothing. Internal: link_card_worker_save().
 */
create or replace function public.link_card_worker_release(target_card_id uuid, is_failure boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  card public.link_cards;
begin
  select * into card from public.link_cards where link_cards.id = target_card_id for update;
  -- Only a card that is still claimed; one saved or withdrawn meanwhile stays as it is.
  if not found or card.claimed_at is null then
    return;
  end if;
  if not is_failure then
    update public.link_cards set claimed_at = null where link_cards.id = card.id;
  elsif card.draw_failures + 1 >= 3 then
    update public.link_cards set claimed_at = null, stale = false, draw_failures = 0
    where link_cards.id = card.id;
    raise warning 'link card % (%) failed to draw three times in a row; due again on its next change',
      card.id, card.subject_kind;
  else
    update public.link_cards set claimed_at = null, draw_failures = card.draw_failures + 1
    where link_cards.id = card.id;
  end if;
end;
$$;


/* ---------- 7. The pictures that don't exist yet, a hundred at a time ---------- */

-- The first half hour leaves the link-cards Edge Function time to be deployed with its ten languages.
insert into public.settings (key, value, is_public, description)
select 'link_card_languages_walk',
  jsonb_build_object('starts_at', now() + interval '30 minutes', 'looked', 0, 'marked', 0, 'added', 0,
    'is_done', false),
  false, 'Where the job that draws link preview pictures in every language is (S1-E18-36). Not for editing.'
on conflict (key) do nothing;

/**
 * add_missing_website_link_cards: gives the website's pages the cards they don't have yet, due for drawing:
 * the fixed cards, live and waiting help pages and guides, and landing pages, in every language.
 * Input: how many at most. Returns: how many were added. Internal (mark_link_cards_in_every_language()).
 */
create function public.add_missing_website_link_cards(group_size integer)
returns integer
language sql
security definer
set search_path = ''
as $$
  with wanted (subject_kind, subject_id) as (
    -- Step 1: one card a language for the pages that have no words of their own.
    select kinds.kind, public.link_card_fixed_subject(codes.code)
    from unnest(array['site', 'join', 'invite', 'private_space', 'class']) as kinds (kind)
    cross join unnest(public.interface_language_codes()) as codes (code)
    union all
    -- Step 2: help pages and guides.
    select case versions.content_kind when 'help_page' then 'help' else 'guide' end, versions.id
    from public.cms_versions as versions
    where versions.content_kind in ('help_page', 'guide') and versions.status = 'published'
      and public.link_card_cms_version_counts(versions)
    union all
    -- Step 3: landing pages, in the languages they are written in; only the version visitors read.
    select 'landing', public.link_card_landing_subject(live.id, codes.code)
    from public.landing_pages as pages
    cross join lateral public.landing_page_live_version(pages.id) as live
    cross join lateral unnest(public.link_card_landing_languages(live.content)) as codes (code)
    where pages.archived_at is null and live.id is not null
  ), added as (
    insert into public.link_cards (subject_kind, subject_id)
    select wanted.subject_kind, wanted.subject_id from wanted
    where not exists (select 1 from public.link_cards
                      where link_cards.subject_kind = wanted.subject_kind
                        and link_cards.subject_id = wanted.subject_id)
    limit greatest(group_size, 1)
    on conflict on constraint link_cards_one_per_subject do nothing
    returning 1
  )
  select count(*)::integer from added;
$$;
revoke execute on function public.add_missing_website_link_cards(integer) from public, anon, authenticated;
comment on function public.add_missing_website_link_cards(integer) is
  'Internal: adds the website''s link cards that don''t exist yet, in every language (S1-E18-36).';

/**
 * mark_link_cards_in_every_language: one step of the job. First it adds the website's missing cards; after
 * the last one it walks the cards of stories, chapters, writers, spaces and threads, and makes the ones due
 * whose words are now in another language than Romanian and English. The old picture stays until the new one
 * is ready.
 * Input: how many cards to look at. Returns: how many it added or made due; 0 while it waits.
 * Internal: pg_cron, every five minutes; it removes its own job after the last card.
 */
create function public.mark_link_cards_in_every_language(group_size integer default 100)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  walk jsonb := public.setting_value('link_card_languages_walk');
  added integer;
  looked integer;
  marked integer;
  last_card uuid;
begin
  -- Step 1: wait for the first half hour, while other cards are due, and while books are being loaded.
  if now() < (walk ->> 'starts_at')::timestamptz
     or exists (select 1 from public.link_cards where link_cards.stale)
     or exists (select 1 from public.classic_works where classic_works.created_at > now() - interval '30 minutes') then
    return 0;
  end if;
  -- Step 2: the website's cards that don't exist yet.
  added := public.add_missing_website_link_cards(group_size);
  if added > 0 then
    update public.settings set value = walk || jsonb_build_object('added', (walk ->> 'added')::integer + added)
    where settings.key = 'link_card_languages_walk';
    return added;
  end if;
  -- Step 3: the next cards of members' and classic work, in the order of their IDs.
  with next_cards as (
    select link_cards.id, link_cards.subject_kind, link_cards.subject_id
    from public.link_cards
    where link_cards.subject_kind in ('story', 'chapter', 'writer', 'space', 'thread')
      and (walk ->> 'after' is null or link_cards.id > (walk ->> 'after')::uuid)
    order by link_cards.id
    limit greatest(group_size, 1)
  ), marked_cards as (
    -- A card in one of the eight languages that wasn't drawn from these words yet; and a Romanian story
    -- for adults, whose label "Pentru cititori maturi" was too long for the picture and got cut. Its
    -- details are the same, so only an empty version makes the worker draw it again.
    update public.link_cards set stale = true, drawn_version = null
    from next_cards
    cross join lateral public.link_card_details(next_cards.subject_kind, next_cards.subject_id) as details
    where link_cards.id = next_cards.id
      and (details ->> 'language' not in ('ro', 'en')
             and link_cards.drawn_version is distinct from public.link_card_fingerprint(details)
           or details ->> 'kind' = 'story' and details ->> 'language' = 'ro' and details ->> 'rating' = '18_plus')
    returning link_cards.id
  )
  select (select count(*) from next_cards), (select count(*) from marked_cards),
    (select next_cards.id from next_cards order by next_cards.id desc limit 1)
  into looked, marked, last_card;
  -- Step 4: remember the place; nothing left to look at ends the job.
  update public.settings set value = walk || jsonb_build_object(
    'after', coalesce(last_card::text, walk ->> 'after'), 'looked', (walk ->> 'looked')::integer + looked,
    'marked', (walk ->> 'marked')::integer + marked, 'is_done', looked = 0)
  where settings.key = 'link_card_languages_walk';
  if looked = 0 then
    perform cron.unschedule(job.jobname) from cron.job where job.jobname = 'mark-link-cards-in-every-language';
  end if;
  return marked;
end;
$$;
revoke execute on function public.mark_link_cards_in_every_language(integer) from public, anon, authenticated;
comment on function public.mark_link_cards_in_every_language(integer) is
  'Internal: draws the link preview pictures in every language in small groups, then removes its own job (S1-E18-36); pg_cron every 5 minutes.';

-- Naming the job makes this safe to run again: cron.schedule replaces a job of the same name.
select cron.schedule('mark-link-cards-in-every-language', '*/5 * * * *',
  'select public.mark_link_cards_in_every_language()');
