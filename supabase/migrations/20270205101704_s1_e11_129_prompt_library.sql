/*
 * S1-E11-129: writing prompts by kind and topic (Robert, 31 Dec 2026, 22:45 UTC: "The names and the
 * writing prompts pages should be open to anybody as well, indexable."; 23:37 UTC: yes to the pages;
 * 23:39 UTC: a story from a prompt "should somehow link back to it").
 *
 * The prompts of the library join the weekly ones in writing_prompts, as a third kind, so a story
 * keeps its prompt the way it always did (stories.writing_prompt_id). A prompt of the library has a
 * number, one kind of writing and one topic, and it never ends. This migration holds no prompts: the
 * workflow "Load prompts" loads them (scripts/prompts/load-prompts.sql), so new words need no release.
 *
 * What is kept about a visitor: nothing. Nobody counts which prompts somebody looks at.
 *
 * Flow: the loader -> writing_prompts -> prompt_library_page(), prompt_library_list(),
 * library_prompt_page() and random_library_prompt() -> the pages under /prompts; the sitemap reads
 * prompt_library_sitemap_paths().
 * Tested in: supabase/tests/database/756-prompt-library.test.sql.
 */

/* ---------- 1. The table ---------- */

alter table public.writing_prompts
  -- The number in the address, "/prompts/the-quiet-dragon-2". It stays when the words change.
  add column library_number integer,
  -- What people write from it: "story", "poem" or "play".
  add column writing_kind text,
  -- The last part of the topic's address, "first-lines". src/lib/promptLibrary.ts has the list.
  add column topic text,
  -- True for the prompts that stand first, on /prompts itself.
  add column is_first_view boolean not null default false,
  -- False for a prompt that was taken out. Its page stays for the stories that carry its tag.
  add column is_listed boolean not null default true,
  drop constraint writing_prompts_kind_is_known,
  add constraint writing_prompts_kind_is_known check (prompt_kind in ('weekly', 'campaign', 'library')),
  add constraint writing_prompts_writing_kind_is_known check (writing_kind in ('story', 'poem', 'play')),
  add constraint writing_prompts_topic_is_a_key check (topic ~ '^[a-z]+(-[a-z]+)*$'),
  add constraint writing_prompts_library_number_is_positive check (library_number > 0),
  -- A prompt of the library has a number, a kind of writing, a topic and a name; no other prompt has.
  add constraint writing_prompts_library_is_complete check (
    (prompt_kind = 'library') = (library_number is not null)
    and (prompt_kind = 'library') = (writing_kind is not null)
    and (prompt_kind = 'library') = (topic is not null)
    and (prompt_kind <> 'library' or tag_names ? 'en'));
create unique index writing_prompts_library_number on public.writing_prompts (library_number)
  where library_number is not null;
comment on column public.writing_prompts.library_number is
  'The number of a prompt of the library, in its address; null for the prompt of a week or a campaign (S1-E11-129).';
comment on column public.writing_prompts.writing_kind is
  'What people write from a prompt of the library: story, poem or play (S1-E11-129).';
comment on column public.writing_prompts.topic is
  'The topic of a prompt of the library, as the last part of its address (S1-E11-129).';
comment on column public.writing_prompts.is_first_view is
  'Whether a prompt of the library stands first on the page with every kind (S1-E11-129).';
comment on column public.writing_prompts.is_listed is
  'False once a prompt was taken out of the library; its page stays for the stories written from it (S1-E11-129).';

/*
 * writing_prompt_tags_are_valid(): as before, with names of up to 40 signs. The longest name of a
 * translated prompt has 33 (German), and the old limit was 30.
 */
CREATE OR REPLACE FUNCTION public.writing_prompt_tags_are_valid(tag_names jsonb)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select case when jsonb_typeof(tag_names) <> 'object' then false else not exists (
    select 1 from jsonb_each(tag_names) as held (code, name)
    where not held.code = any (public.interface_language_codes())
      or jsonb_typeof(held.name) <> 'string'
      or char_length(btrim(held.name #>> '{}')) not between 1 and 40
  ) end;
$function$;

/* ---------- 2. One prompt ---------- */

/*
 * library_prompt_address(): the last part of a prompt's address, its English name and its number.
 *
 * The number alone finds the prompt (Leo, 1 Jan 2027), so the words can change. "Grandpa's hat" with
 * the number 7 gives "grandpas-hat-7"; an accent gives its plain letter. Null for any other prompt.
 * Who may call it: everybody, it reads only what it is given. Errors: none.
 */
create function public.library_prompt_address(prompt public.writing_prompts)
returns text
language sql immutable set search_path = ''
as $$
  select btrim(regexp_replace(regexp_replace(
      -- An accent becomes a sign of its own here, and the next step drops it with the apostrophes.
      normalize(lower(prompt.tag_names ->> 'en'), nfkd), '[''’‘\u0300-\u036f]', '', 'g'),
      '[^a-z0-9]+', '-', 'g'), '-') || '-' || prompt.library_number
  where prompt.library_number is not null;
$$;
comment on function public.library_prompt_address(public.writing_prompts) is
  'The last part of the address of a prompt of the library, for everybody: its English name and its number; null for any other prompt (S1-E11-129).';

/*
 * library_prompt_speaks(): whether a prompt of the library has its name and its words in a language.
 * Who may call it: everybody. Errors: none.
 */
create function public.library_prompt_speaks(prompt public.writing_prompts, wanted_language text)
returns boolean
language sql immutable set search_path = ''
as $$
  select case when wanted_language = 'en' then true
    else prompt.tag_names ? wanted_language
      and case when wanted_language = 'ro' then prompt.prompt_ro is not null
               else prompt.other_words ? wanted_language end end;
$$;
comment on function public.library_prompt_speaks(public.writing_prompts, text) is
  'Whether a prompt of the library is translated into a language, for everybody (S1-E11-129).';

/*
 * is_open_library_prompt(): the one rule for a prompt that the library shows today: it belongs to the
 * library, its first day came, and nobody deleted it or took it out.
 * Who may call it: everybody. Errors: none.
 */
create function public.is_open_library_prompt(prompt public.writing_prompts)
returns boolean
language sql stable set search_path = ''
as $$
  select prompt.prompt_kind = 'library' and prompt.deleted_at is null and prompt.is_listed
    and prompt.starts_on <= public.romania_today();
$$;
comment on function public.is_open_library_prompt(public.writing_prompts) is
  'Whether the library shows a prompt today, for everybody (S1-E11-129).';

/*
 * library_prompt_cards(): prompts as the pages show them, in the order of the given IDs.
 *
 * Inputs: the IDs and the language of the page.
 * Returns: [{"prompt_id", "number", "address", "name", "words", "words_language", "writing_kind", "topic",
 * "written": {"story", "poem", "play", "other"}}]. The words are English when the prompt isn't
 * translated, and words_language says so. written counts the stories that this reader may see, by
 * their category; "other" is an essay. Who may call it: only the functions below, because it takes
 * any ID. Errors: none.
 */
create function public.library_prompt_cards(prompt_ids uuid[], wanted_language text)
returns jsonb
language sql stable security definer set search_path = ''
as $$
  with written as (
    -- Step 1: the stories this reader may see. Only prompts that have a story are asked about.
    select found.prompt_id,
      count(*) filter (where categories.slug = 'fiction') as story,
      count(*) filter (where categories.slug = 'poetry') as poem,
      count(*) filter (where categories.slug = 'plays') as play,
      count(*) filter (where categories.slug is null or categories.slug not in ('fiction', 'poetry', 'plays')) as other
    from public.stories_by_prompt(array(
      select asked.id from unnest(prompt_ids) as asked (id)
      where exists (select 1 from public.stories where stories.writing_prompt_id = asked.id))) as found
    join public.stories on stories.id = found.story_id
    left join public.categories on categories.id = stories.category_id
    group by found.prompt_id
  )
  -- Step 2: each prompt in the language of the page, or in English.
  select coalesce(jsonb_agg(jsonb_build_object(
      'prompt_id', prompts.id, 'number', prompts.library_number,
      'address', public.library_prompt_address(prompts),
      'name', prompts.tag_names ->> spoken.code,
      'words', case spoken.code when 'en' then prompts.prompt_en when 'ro' then prompts.prompt_ro
        else prompts.other_words ->> spoken.code end,
      'words_language', spoken.code,
      'writing_kind', prompts.writing_kind, 'topic', prompts.topic,
      'written', jsonb_build_object('story', coalesce(written.story, 0), 'poem', coalesce(written.poem, 0),
        'play', coalesce(written.play, 0), 'other', coalesce(written.other, 0)))
    order by asked.place), '[]'::jsonb)
  from unnest(prompt_ids) with ordinality as asked (id, place)
  join public.writing_prompts as prompts on prompts.id = asked.id
  cross join lateral (select case when public.library_prompt_speaks(prompts, wanted_language)
    then wanted_language else 'en' end as code) as spoken
  left join written on written.prompt_id = prompts.id;
$$;
comment on function public.library_prompt_cards(uuid[], text) is
  'Prompts of the library as the pages show them, with how many stories this reader may see. Only for the functions of the library (S1-E11-129).';

/* ---------- 3. The pages ---------- */

/*
 * random_library_prompt(): one prompt by chance, for "Surprise me" and "Help me pick".
 *
 * Inputs: the language of the page; a kind of writing and a topic, or null for any; the number of the
 * prompt that stands there now, which doesn't come again at once.
 * Returns: one of library_prompt_cards(), or null when nothing fits. When only the prompt that stands
 * there fits, it comes again. Who may call it: everybody. Errors: none.
 */
create function public.random_library_prompt(
  wanted_language text, wanted_kind text default null, wanted_topic text default null,
  but_not integer default null)
returns jsonb
language sql volatile security definer set search_path = ''
as $$
  select public.library_prompt_cards(array[picked.id], wanted_language) -> 0
  from (
    select prompts.id from public.writing_prompts as prompts
    where public.is_open_library_prompt(prompts)
      and public.library_prompt_speaks(prompts, wanted_language)
      and (wanted_kind is null or prompts.writing_kind = wanted_kind)
      and (wanted_topic is null or prompts.topic = wanted_topic)
    order by (prompts.library_number is not distinct from but_not), random()
    limit 1) as picked;
$$;
comment on function public.random_library_prompt(text, text, text, integer) is
  'One prompt of the library by chance, of a kind and a topic or any, for everybody; null when nothing fits (S1-E11-129).';

/*
 * prompt_library_topics(): the kinds of writing and the topics that have a prompt in a language.
 *
 * Returns: {"story": {"fantasy": 43}, "poem": {...}}, with the number of prompts of each topic. A kind
 * without prompts is missing. The pages put the topics in their own order (src/lib/promptLibrary.ts).
 * Who may call it: everybody. Errors: none.
 */
create function public.prompt_library_topics(wanted_language text)
returns jsonb
language sql stable security definer set search_path = ''
as $$
  select coalesce(jsonb_object_agg(kinds.writing_kind, kinds.topics), '{}'::jsonb)
  from (
    select counted.writing_kind, jsonb_object_agg(counted.topic, counted.total) as topics
    from (
      select prompts.writing_kind, prompts.topic, count(*) as total
      from public.writing_prompts as prompts
      where public.is_open_library_prompt(prompts) and public.library_prompt_speaks(prompts, wanted_language)
      group by prompts.writing_kind, prompts.topic) as counted
    group by counted.writing_kind) as kinds;
$$;
comment on function public.prompt_library_topics(text) is
  'How many prompts of the library each kind and topic has in a language, for everybody (S1-E11-129).';

/*
 * library_languages(): the open languages of the website with a prompt of a kind and a topic (null:
 * any), for the links between the languages of a page. Who may call it: everybody. Errors: none.
 */
create function public.library_languages(wanted_kind text default null, wanted_topic text default null)
returns jsonb
language sql stable security definer set search_path = ''
as $$
  select coalesce(jsonb_agg(languages.code order by languages.code), '[]'::jsonb)
  from public.languages
  where public.is_open_interface_language(languages.code)
    and exists (
      select 1 from public.writing_prompts as prompts
      where public.is_open_library_prompt(prompts) and public.library_prompt_speaks(prompts, languages.code)
        and (wanted_kind is null or prompts.writing_kind = wanted_kind)
        and (wanted_topic is null or prompts.topic = wanted_topic));
$$;
comment on function public.library_languages(text, text) is
  'The open languages of the website that have a prompt of a kind and a topic, for everybody (S1-E11-129).';

/*
 * started_prompts(): the prompts of weeks and campaigns with their stories, as prompts_page() gave
 * them until now. New: only_weekly_now leaves only the prompt of this week, for the top of /prompts.
 * Who may call it: only prompts_page() and prompt_library_page(). Errors: none.
 */
create function public.started_prompts(wanted_language text, only_weekly_now boolean)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $$
  with started as (
    -- Step 1: the prompts the site shows, with their last day.
    select prompts.*, coalesce(prompts.ends_on, prompts.starts_on + 6) as last_day,
      public.romania_today() <= coalesce(prompts.ends_on, prompts.starts_on + 6) as is_running,
      case when wanted_language = 'ro' then prompts.prompt_ro
        else prompts.other_words ->> wanted_language end as own_words
    from public.writing_prompts as prompts
    where prompts.deleted_at is null and prompts.starts_on <= public.romania_today()
      -- The library has pages of its own (S1-E11-129).
      and prompts.prompt_kind <> 'library'
      and (not only_weekly_now or (prompts.prompt_kind = 'weekly'
        and public.romania_today() <= prompts.starts_on + 6))
  ),
  seen as (
    -- Step 2: the stories this reader may see, numbered in each prompt, the newest first.
    select found.prompt_id, found.story_id,
      row_number() over (partition by found.prompt_id
        order by stories.first_published_at desc nulls last, stories.slug) as place
    from public.stories_by_prompt(array(select started.id from started)) as found
    join public.stories on stories.id = found.story_id
  ),
  row_of_prompt as (
    -- Step 3: each prompt's number of stories and its row, at most 20 cards (CLAUDE.md rule 20).
    select seen.prompt_id, count(*) as total,
      jsonb_agg(public.story_card_json(seen.story_id) order by seen.place)
        filter (where seen.place <= 20) as cards
    from seen group by seen.prompt_id
  )
  -- Step 4: the reader's own words, or the English ones; what runs today first, weekly before campaign.
  select coalesce(jsonb_agg(jsonb_build_object(
      'prompt_id', started.id,
      'prompt_kind', started.prompt_kind,
      'words', coalesce(started.own_words, started.prompt_en),
      'words_language', case when started.own_words is null then 'en' else wanted_language end,
      'tag_name', coalesce(started.tag_names ->> wanted_language, started.tag_names ->> 'en'),
      'starts_on', started.starts_on,
      'ends_on', started.last_day,
      'is_current', started.is_running,
      'campaign_slug', public.open_campaign_slug(started.campaign_slug),
      'total', coalesce(row_of_prompt.total, 0),
      'stories', coalesce(row_of_prompt.cards, '[]'::jsonb))
    order by started.is_running desc,
      case when started.is_running and started.prompt_kind = 'weekly' then 0 else 1 end,
      started.starts_on desc, started.prompt_kind desc), '[]'::jsonb)
  from started left join row_of_prompt on row_of_prompt.prompt_id = started.id;
$$;

comment on function public.started_prompts(text, boolean) is
  'The prompts of weeks and campaigns with the stories this reader may see, or only the prompt of this week. Only for prompts_page() and prompt_library_page() (S1-E11-107, S1-E11-129).';

/* prompts_page(): the same answer as before (S1-E11-107), without the prompts of the library. */
create or replace function public.prompts_page(wanted_language text default 'en'::text)
returns jsonb
language sql stable security definer set search_path = ''
as $$
  select public.started_prompts(wanted_language, false);
$$;

/*
 * prompt_library_page(): everything /prompts shows, in one answer.
 *
 * Returns: {"card": one prompt by chance, "week": the prompt of this week as prompts_page() gives it, or
 * null, "kinds": {"story": [five cards], "poem", "play"}, "topics": prompt_library_topics()}; null when
 * the library has no prompt in this language, and then the page of earlier prompts shows.
 * Who may call it: everybody. Errors: none.
 */
create function public.prompt_library_page(wanted_language text)
returns jsonb
language plpgsql volatile security definer set search_path = ''
as $$
declare
  open_topics jsonb := public.prompt_library_topics(wanted_language);
begin
  -- Step 1: no prompt in this language, no page.
  if open_topics = '{}'::jsonb then return null; end if;
  return jsonb_build_object(
    'card', public.random_library_prompt(wanted_language),
    'week', public.started_prompts(wanted_language, true) -> 0,
    -- Step 2: five prompts of each kind, the ones marked for the first view before the rest.
    'kinds', (
      select jsonb_object_agg(kinds.writing_kind, public.library_prompt_cards(array(
        select prompts.id from public.writing_prompts as prompts
        where public.is_open_library_prompt(prompts) and prompts.writing_kind = kinds.writing_kind
          and public.library_prompt_speaks(prompts, wanted_language)
        order by prompts.is_first_view desc, prompts.library_number limit 5), wanted_language))
      from jsonb_object_keys(open_topics) as kinds (writing_kind)),
    'topics', open_topics);
end;
$$;
comment on function public.prompt_library_page(text) is
  'Everything the page with writing prompts shows, for everybody; null when the library has no prompt in the language (S1-E11-129).';

/*
 * prompt_library_list(): the page of a kind of writing, or of one topic.
 *
 * Inputs: the language of the page, the kind, and a topic or null.
 * Returns: {"prompts": the cards, "total", "topics": prompt_library_topics(), "languages": the
 * languages with this page}. A topic has every prompt (Leo: Google reads them at one address), a kind
 * the first 24, because each prompt stands on a topic's page. Null when there is no such prompt in
 * the language. Who may call it: everybody. Errors: none.
 */
create function public.prompt_library_list(wanted_language text, wanted_kind text, wanted_topic text default null)
returns jsonb
language sql stable security definer set search_path = ''
as $$
  with found as (
    select prompts.id,
      row_number() over (order by prompts.is_first_view desc, prompts.library_number) as place
    from public.writing_prompts as prompts
    where public.is_open_library_prompt(prompts) and prompts.writing_kind = wanted_kind
      and (wanted_topic is null or prompts.topic = wanted_topic)
      and public.library_prompt_speaks(prompts, wanted_language)
  )
  select jsonb_build_object(
    'prompts', public.library_prompt_cards(array(
      select found.id from found where wanted_topic is not null or found.place <= 24 order by found.place),
      wanted_language),
    'total', (select count(*) from found),
    'topics', public.prompt_library_topics(wanted_language),
    'languages', public.library_languages(wanted_kind, wanted_topic))
  where exists (select 1 from found);
$$;
comment on function public.prompt_library_list(text, text, text) is
  'The prompts of a kind of writing or of one topic, for everybody; null when the language has none (S1-E11-129).';

/*
 * library_prompt_page(): one prompt with the stories written from it.
 *
 * Inputs: the language of the page and the number of the prompt.
 * Returns: {"prompt": its card, "is_listed", "stories": at most 20 story cards, "total", "is_worth_listing":
 * whether this reader can see a story from it (Leo: the page names itself to search engines only
 * then), "languages": the languages it is translated into}. Null for an unknown number, and for a
 * prompt that was taken out and has no story that this reader may see.
 * Who may call it: everybody. Errors: none.
 */
create function public.library_prompt_page(wanted_language text, prompt_number integer)
returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  asked public.writing_prompts;
  written jsonb;
begin
  -- Step 1: the prompt, also one that was taken out.
  select * into asked from public.writing_prompts as prompts
  where prompts.library_number = prompt_number and prompts.starts_on <= public.romania_today();
  if not found then return null; end if;
  -- Step 2: the newest 20 stories this reader may see, and how many there are.
  with seen as (
    select stories.id, row_number() over (order by stories.first_published_at desc nulls last, stories.slug) as place
    from public.prompt_story_ids(asked.id) as listed
    join public.stories on stories.id = listed.story_id
  )
  select jsonb_build_object('total', count(*), 'stories', coalesce(
      jsonb_agg(public.story_card_json(seen.id) order by seen.place) filter (where seen.place <= 20), '[]'::jsonb))
  into written from seen;
  -- Step 3: a prompt that was taken out has a page only for the stories that carry its tag.
  if not public.is_open_library_prompt(asked) and (written ->> 'total')::integer = 0 then return null; end if;
  return written || jsonb_build_object(
    'prompt', public.library_prompt_cards(array[asked.id], wanted_language) -> 0,
    'is_listed', public.is_open_library_prompt(asked),
    'is_worth_listing', (written ->> 'total')::integer > 0,
    'languages', (
      select coalesce(jsonb_agg(languages.code order by languages.code), '[]'::jsonb) from public.languages
      where public.is_open_interface_language(languages.code) and public.library_prompt_speaks(asked, languages.code)));
end;
$$;
comment on function public.library_prompt_page(text, integer) is
  'One prompt of the library with the stories this reader may see, for everybody; null when there is none (S1-E11-129).';

/* ---------- 4. Stories and the writers' hub ---------- */

/* start_story_from_prompt(): as before, and a prompt that was taken out of the library starts nothing. */
CREATE OR REPLACE FUNCTION public.start_story_from_prompt(story_slug text, prompt_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  caller_id uuid := (select auth.uid());
  changed_rows integer;
begin
  -- Step 1: a signed-in writer only.
  if caller_id is null then
    raise exception 'Log in to write from a prompt.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: the prompt must be one the hub shows (started, not deleted, not taken out of the library).
  if not exists (select 1 from public.writing_prompts
                 where writing_prompts.id = prompt_id and writing_prompts.deleted_at is null
                   and writing_prompts.is_listed
                   and writing_prompts.starts_on <= public.romania_today()) then
    return false;
  end if;
  -- Step 3: the caller's own live story, and only if it has no prompt yet.
  update public.stories set writing_prompt_id = prompt_id
  where stories.slug = story_slug and stories.user_id = caller_id
    and stories.deleted_at is null and stories.writing_prompt_id is null;
  get diagnostics changed_rows = row_count;
  return changed_rows = 1;
end;
$function$;

/* hub_writing_prompts(): as before; a prompt of the library that a link asks for never ends. */
CREATE OR REPLACE FUNCTION public.hub_writing_prompts(wanted_language text DEFAULT 'en'::text, wanted_prompt_id uuid DEFAULT NULL::uuid)
 RETURNS TABLE(prompt_id uuid, prompt_kind text, words text, words_language text, tag_name text, starts_on date, ends_on date, is_current boolean, writer_count integer, campaign_slug text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  with weekly as (
    -- Step 1: the weekly prompts, exactly the ones the apps show.
    select listed.prompt_id as id, listed.ends_on, listed.is_current, listed.writer_count
    from public.writers_hub_prompts() as listed
  ),
  shown as (
    select weekly.id, weekly.ends_on, weekly.is_current, weekly.writer_count from weekly
    union all
    -- Step 2: the campaign prompt that runs today, and the prompt a link asks for.
    select writing_prompts.id, last_day.ends_on,
      -- A prompt of the library has no last day (S1-E11-129).
      last_day.ends_on is null or public.romania_today() <= last_day.ends_on,
      (select count(distinct stories.user_id)::integer from public.stories
        where stories.writing_prompt_id = writing_prompts.id and stories.deleted_at is null)
    from public.writing_prompts
    cross join lateral (
      select case when writing_prompts.prompt_kind <> 'library'
        then coalesce(writing_prompts.ends_on, writing_prompts.starts_on + 6) end as ends_on) as last_day
    where (select auth.uid()) is not null
      and writing_prompts.deleted_at is null
      and writing_prompts.starts_on <= public.romania_today()
      and ((writing_prompts.prompt_kind = 'campaign' and public.romania_today() <= writing_prompts.ends_on)
        or (writing_prompts.id = wanted_prompt_id and writing_prompts.is_listed))
      and writing_prompts.id not in (select weekly.id from weekly)
  )
  -- Step 3: the reader's own words, or the English ones.
  select prompts.id, prompts.prompt_kind,
    coalesce(own.words, prompts.prompt_en),
    case when own.words is null then 'en' else wanted_language end,
    coalesce(prompts.tag_names ->> wanted_language, prompts.tag_names ->> 'en'),
    prompts.starts_on, shown.ends_on, shown.is_current, shown.writer_count,
    -- Step 4: the link to the page only while the page is there to open.
    public.open_campaign_slug(prompts.campaign_slug)
  from shown
  join public.writing_prompts as prompts on prompts.id = shown.id
  cross join lateral (select case when wanted_language = 'ro' then prompts.prompt_ro
    else prompts.other_words ->> wanted_language end as words) as own
  order by prompts.prompt_kind desc, prompts.starts_on desc;
$function$;

/*
 * story_prompt_json(): as before, with the address of a prompt of the library, so the tag on a story
 * leads to the prompt's own page. The prompt of a week or a campaign has no address here.
 */
CREATE OR REPLACE FUNCTION public.story_prompt_json(story stories)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select jsonb_build_object('prompt_id', prompts.id, 'prompt_kind', prompts.prompt_kind,
    'names', prompts.tag_names)
    || case when prompts.prompt_kind = 'library'
         then jsonb_build_object('address', public.library_prompt_address(prompts)) else '{}'::jsonb end
  from public.writing_prompts as prompts
  where prompts.deleted_at is null and prompts.id = coalesce(story.writing_prompt_id,
    (select written.writing_prompt_id from public.stories as written
      where written.id = story.edition_of_story_id));
$function$;

/* ---------- 5. Search engines ---------- */

/*
 * prompt_library_sitemap_paths(): the addresses of the library that search engines may list.
 *
 * Returns: one row for each address and the day it last changed, with "/ro" in front of any language but
 * English: a kind and a topic in every open language with a prompt there, and one prompt as soon as a
 * visitor can see a story from it (Leo, 1 Jan 2027). /prompts itself is step 17 of sitemap_entries().
 * Who may call it: only sitemap_entries(). Errors: none.
 */
create function public.prompt_library_sitemap_paths()
returns table (path text, changed_on date)
language sql stable security definer set search_path = ''
as $$
  with site as (
    select languages.code, case when languages.code = 'en' then '' else '/' || languages.code end as prefix
    from public.languages where public.is_open_interface_language(languages.code)),
  listed as (
    select prompts.id, case prompts.writing_kind when 'story' then 'stories' else prompts.writing_kind || 's' end as kind_address,
      prompts.topic, prompts.updated_at::date as changed_on, site.prefix
    from public.writing_prompts as prompts
    join site on public.library_prompt_speaks(prompts, site.code)
    where public.is_open_library_prompt(prompts))
  -- Step 1: the three kinds of writing.
  select listed.prefix || '/prompts/' || listed.kind_address, max(listed.changed_on)
  from listed group by listed.prefix, listed.kind_address
  union all
  -- Step 2: the topics.
  select listed.prefix || '/prompts/' || listed.kind_address || '/' || listed.topic, max(listed.changed_on)
  from listed group by listed.prefix, listed.kind_address, listed.topic
  union all
  -- Step 3: a prompt with a story that is open to everyone.
  select listed.prefix || '/prompts/' || public.library_prompt_address(prompts), written.newest::date
  from (
    select stories.writing_prompt_id, max(stories.first_published_at) as newest from public.stories
    where stories.writing_prompt_id is not null and public.story_is_searchable(stories.id)
    group by stories.writing_prompt_id) as written
  join listed on listed.id = written.writing_prompt_id
  join public.writing_prompts as prompts on prompts.id = listed.id;
$$;
comment on function public.prompt_library_sitemap_paths() is
  'The addresses of the prompts that search engines may list, per language of the website. Only for sitemap_entries() (S1-E11-129; Leo, 31 Dec 2026).';

/* sitemap_entries(): the same list as before, with step 20, the prompts of the library. */
CREATE OR REPLACE FUNCTION public.sitemap_entries()
 RETURNS TABLE(path text, changed_on date)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  with places as (
    -- Each open market in each of its open languages: "/ro/ro", "/ro/en".
    select listed.country_code, spoken.language_code,
      '/' || lower(listed.country_code) || '/' || spoken.language_code as prefix
    from public.website_places() as listed
    cross join unnest(listed.listed_languages) as spoken (language_code)
  )
  (
    -- Step 1: the home page and the help centre at each place, and Discover. The home page and
    -- Discover change every day.
    select places.prefix, public.romania_today() from places
    union all
    select '/discover', public.romania_today()
    union all
    select places.prefix || '/help', null::date from places
    union all
    -- Step 2: each help page a visitor there can read (in that language or in English), unless
    -- staff hid it (S1-E11-37).
    select places.prefix || '/help/' || live.entry_key, max(live.show_from)
    from places
    join public.cms_live_versions('help_page') as live
      on (live.market_code is null or live.market_code = places.country_code)
      and live.language_code in (places.language_code, 'en')
    where (live.content -> 'search' -> 'hidden') is distinct from 'true'::jsonb
    group by places.prefix, live.entry_key
    union all
    -- Step 3: each landing page with a live version, unless staff hid it (S1-E11-38).
    select places.prefix || '/c/' || pages.slug, live.show_from
    from places
    cross join public.landing_pages as pages
    cross join lateral public.landing_page_live_version(pages.id) as live
    where pages.archived_at is null and live.id is not null
      and (live.content -> 'search' -> 'hidden') is distinct from 'true'::jsonb
      -- S1-E18-21: only at the addresses of the languages the page is complete in.
      and places.language_code = any (live.languages)
    union all
    -- Step 4: public stories: published once, public, for everyone (not a class's), readable on
    -- the web, not deleted and not hidden by a moderator. Every rating alike (S1-E11-36).
    select '/s/' || stories.slug, coalesce(stories.last_chapter_published_at, stories.first_published_at)::date
    from public.stories
    where stories.first_published_at is not null and stories.deleted_at is null
      and stories.visibility = 'public' and not stories.class_only
      and not public.story_app_only_applies(stories.is_app_only)
      and not public.is_moderated_away('story', stories.id)
      -- INDEX-16: every rating, Young Adult and Adult included (Robert, 16 Dec 2026, 18:10 UTC),
      -- and only when the writer's switch allows it, never under 16 (Robert, 3 and 16 Dec 2026).
      and public.story_writer_allows_search(stories.classic_author_id, stories.user_id)
      -- COUNTRY-2: a story hidden in some countries keeps its book page here; readers there see
      -- "Sorry, this book isn't available in your country" (Robert, 27 Nov 2026, 22:17 UTC).
    union all
    -- Step 5 (GROWTH-2, narrowed by GROWTH-4): each readable chapter of a public-domain classic
    -- listed in step 4. A writer's chapters stay out of search (Robert, 26 Nov 2026, 19:45 UTC:
    -- "the chapters of user generated content should not be crawlable, just the book page").
    -- 16+ and 18+ chapters show visitors no text, so they stay out too.
    select '/s/' || stories.slug || '/' || chapters.code,
      coalesce(chapters.edited_at, chapters.first_published_at)::date
    from public.stories
    join public.chapters on chapters.story_id = stories.id
    where stories.first_published_at is not null and stories.deleted_at is null
      and stories.visibility = 'public' and not stories.class_only
      and stories.rating not in ('16_plus', '18_plus')
      and not public.story_app_only_applies(stories.is_app_only)
      and not public.is_moderated_away('story', stories.id)
      -- COUNTRY-2: no chapter of a story hidden anywhere is listed, a classic's included.
      and cardinality(stories.hidden_in_countries) = 0
      and stories.classic_author_id is not null
      and public.chapter_is_readable(chapters.id)
    union all
    -- Step 6 (GROWTH-3): the profile of each adult who shows it to everyone and has a story in
    -- step 4 or a public reading list in step 7. Under-18s never appear here (Robert, 26 Nov
    -- 2026, 15:13 UTC: "Profile for adults").
    select '/u/' || profiles.handle, profiles.updated_at::date
    from public.profiles
    where public.profile_is_searchable(profiles.id)
      and (exists (select 1 from public.stories
                   where stories.user_id = profiles.id and public.story_is_searchable(stories.id))
           or exists (select 1 from public.reading_lists
                      where reading_lists.user_id = profiles.id
                        and public.reading_list_is_searchable(reading_lists.id)))
    union all
    -- Step 7 (GROWTH-3): each public reading list of such an adult with a listed story in it.
    select '/library/lists/' || reading_lists.id, reading_lists.updated_at::date
    from public.reading_lists
    where public.reading_list_is_searchable(reading_lists.id)
    union all
    -- Step 8 (GROWTH-3): each category's See all page, once a listed story is in it.
    select '/discover/c/' || categories.slug, public.romania_today()
    from public.categories
    where exists (select 1 from public.stories
                  where stories.category_id = categories.id and public.story_is_searchable(stories.id))
    union all
    -- Step 9 (GROWTH-4): each live thread in a staff forum or in a fully public space (Robert,
    -- 26 Nov 2026, 19:47 and 19:48 UTC: "public forum threads"; "fully public spaces can be
    -- crawlable and indexable"). Private spaces and classes never appear.
    select '/forums/' || forums.slug || '/' || forum_threads.thread_number,
      forum_threads.last_post_at::date
    from public.forum_threads
    join public.forums on forums.id = forum_threads.forum_id and forums.deleted_at is null
    where forum_threads.deleted_at is null
      and not public.is_moderated_away('forum_thread', forum_threads.id)
      and (forums.space_id is null or public.space_is_searchable(forums.space_id))
    union all
    -- Step 10 (GROWTH-4): each fully public space's own page.
    select '/spaces/' || spaces.slug, spaces.updated_at::date
    from public.spaces
    where public.space_is_searchable(spaces.id)
    union all
    -- Step 11 (GUIDES-3): the writing guides, with the Guides home, their areas and their authors.
    select listed.path, listed.changed_on from public.sitemap_guide_entries() as listed
    union all
    -- Step 12 (SEO-FIX-5): each tag page with at least tag_page_story_minimum() listed stories,
    -- under the tag as first written, so a new tag joins by itself once enough stories use it.
    select '/discover/t/' || public.url_path_segment(tags.name), public.romania_today()
    from public.tags
    where tags.status = 'approved'
      and (select count(*) from public.story_tags
           where story_tags.tag_id = tags.id and public.story_is_searchable(story_tags.story_id))
          >= public.tag_page_story_minimum()
    union all
    -- Step 13 (SEO-FIX-5): each legal document with a live version (terms, privacy notice,
    -- community guidelines and the rest), at /legal/<document>, dated by its newest version.
    select '/legal/' || documents.slug, max(versions.published_at)::date
    from public.legal_documents as documents
    join public.legal_document_versions as versions
      on versions.document_id = documents.id and versions.published_at <= now()
    group by documents.slug
    union all
    -- Step 14 (SEO-FIX-6): each genre page for every age with at least tag_page_story_minimum()
    -- listed stories, so a genre staff add later joins by itself once enough stories use it.
    select '/discover/g/' || genres.slug, public.romania_today()
    from public.genres
    where genres.minimum_rating = 'all_ages'
      and (select count(*) from public.stories
           where stories.genre_slugs @> array[genres.slug] and public.story_is_searchable(stories.id))
          >= public.tag_page_story_minimum()
    union all
    -- Step 15 (MOODS-3): each mood page with at least one listed story (Robert, 17 Dec 2026:
    -- "Google lists them when Google wants").
    select '/discover/m/' || moods.slug, public.romania_today()
    from public.moods
    where exists (select 1 from public.stories
                  where stories.mood_slugs @> array[moods.slug]
                    and public.story_is_searchable(stories.id))
    union all
    -- Step 16 (SAVED-1): each saved-search page with at least one listed story.
    select saved.path, public.romania_today()
    from public.saved_search_paths() as saved
    union all
    -- Step 17 (S1-E11-107): the page of every writing prompt, once a prompt has started. It changes
    -- when a new prompt starts.
    select '/prompts', max(prompts.starts_on)
    from public.writing_prompts as prompts
    where prompts.deleted_at is null and prompts.starts_on <= public.romania_today()
    having count(*) > 0
    union all
    -- Step 18 (S1-E5-17): the page of every classic writer with enough works for a visitor. Google
    -- reads mostly from the United States, so a page that is missing there is not listed.
    select '/authors/' || authors.slug, greatest(authors.updated_at, kept.newest_work_at)::date
    from public.classic_author_totals as kept
    join public.classic_authors as authors on authors.id = kept.author_id
    where kept.country_code = '' and kept.lowest_rating in ('all_ages', '13_plus')
      and not exists (
        select 1 from public.classic_author_totals as american
        where american.author_id = kept.author_id and american.country_code = 'US'
          and (american.lowest_rating is null or american.lowest_rating not in ('all_ages', '13_plus')))
    union all
    -- Step 19 (S1-E3-28): the names for characters, each page in the languages it says enough in.
    select names.path, names.changed_on from public.character_name_sitemap_paths() as names
    union all
    -- Step 20 (S1-E11-129): the prompts of the library, each page in the languages it has prompts in.
    select library.path, library.changed_on from public.prompt_library_sitemap_paths() as library
  );
$function$;


/* ---------- 6. Who may call what ---------- */

revoke all on function public.library_prompt_cards(uuid[], text), public.started_prompts(text, boolean),
  public.prompt_library_sitemap_paths() from public, anon, authenticated;
revoke all on function public.library_prompt_address(public.writing_prompts),
  public.library_prompt_speaks(public.writing_prompts, text),
  public.is_open_library_prompt(public.writing_prompts),
  public.random_library_prompt(text, text, text, integer), public.prompt_library_topics(text),
  public.library_languages(text, text), public.prompt_library_page(text),
  public.prompt_library_list(text, text, text), public.library_prompt_page(text, integer) from public;
grant execute on function public.library_prompt_address(public.writing_prompts),
  public.library_prompt_speaks(public.writing_prompts, text),
  public.is_open_library_prompt(public.writing_prompts),
  public.random_library_prompt(text, text, text, integer), public.prompt_library_topics(text),
  public.library_languages(text, text), public.prompt_library_page(text),
  public.prompt_library_list(text, text, text), public.library_prompt_page(text, integer)
  to anon, authenticated, service_role;
