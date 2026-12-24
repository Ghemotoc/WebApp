/*
 * Migration: writing prompts in every language of the site, and campaign prompts (S1-E11-104; epic
 * S1-E11). Database group 1: no book table changes, and stories.writing_prompt_id stays as it is.
 *
 * Why: a prompt had Romanian and English words only (GAPS-12c), so a reader in Swedish saw it in
 * English. And Robert decided on 24 Dec 2026 (13:05 and 13:06 UTC) that two things run side by side:
 * a simple prompt each week, and one campaign every two months, about one classic.
 * What changes:
 *   1. writing_prompts holds words in any language of the site. English is needed, the others not;
 *      a reader whose language is missing gets the English words.
 *   2. A prompt has a kind. A weekly prompt is what every prompt was: 7 days from its start day.
 *      A campaign prompt has a first and a last day and may name its page (/c/<slug>). Only one
 *      campaign runs at a time.
 *   3. A prompt has a short name in each language ("The suitcase"), the tag its stories carry from
 *      S1-E11-105 on. It may be left out.
 *   4. hub_writing_prompts() gives the website both kinds in the reader's language.
 *      writers_hub_prompts() keeps its answer, because the apps read it: weekly prompts only.
 *   5. The first campaign prompt, The Wizard of Oz, 4 January to 28 February 2027. The weekly
 *      prompts of the community plan come in a migration of their own, once their words are final.
 * Nothing that is there changes: each prompt stays weekly and keeps its words, days and stories.
 * Personal data: none. Policies: none change; the new columns are read under the table's own policy.
 * Who calls the functions: src/features/hub/api/hubPrompts.ts. Tests: 687-prompt-languages-and-campaigns.test.sql.
 */

-- 1. The words in every language, and the two kinds -----------------------------------------------

/**
 * writing_prompt_words_are_valid: whether a prompt's words in the languages after English and
 * Romanian may be saved: each under a language the site knows, each a text of 1 to 300 characters.
 *
 * @param other_words - an object such as {"sv": "Tänk dig …"}
 * @returns true when every entry is fine; an empty object is fine too
 * Errors: none. Who calls it: the check on writing_prompts.other_words.
 */
create function public.writing_prompt_words_are_valid(other_words jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select case when jsonb_typeof(other_words) <> 'object' then false else not exists (
    select 1 from jsonb_each(other_words) as held (code, words)
    where held.code in ('en', 'ro')
      or not held.code = any (public.interface_language_codes())
      or jsonb_typeof(held.words) <> 'string'
      or char_length(btrim(held.words #>> '{}')) not between 1 and 300
  ) end;
$$;
comment on function public.writing_prompt_words_are_valid(jsonb) is
  'Internal: whether a writing prompt''s words in the languages after English and Romanian may be saved (S1-E11-104).';
revoke all on function public.writing_prompt_words_are_valid(jsonb) from public, anon, authenticated;

/**
 * writing_prompt_tags_are_valid: whether a prompt's short names may be saved: each under a language
 * the site knows, English and Romanian included, each a text of 1 to 30 characters.
 *
 * @param tag_names - an object such as {"en": "The suitcase", "sv": "Resväskan"}
 * @returns true when every entry is fine; an empty object is fine too
 * Errors: none. Who calls it: the check on writing_prompts.tag_names.
 */
create function public.writing_prompt_tags_are_valid(tag_names jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select case when jsonb_typeof(tag_names) <> 'object' then false else not exists (
    select 1 from jsonb_each(tag_names) as held (code, name)
    where not held.code = any (public.interface_language_codes())
      or jsonb_typeof(held.name) <> 'string'
      or char_length(btrim(held.name #>> '{}')) not between 1 and 30
  ) end;
$$;
comment on function public.writing_prompt_tags_are_valid(jsonb) is
  'Internal: whether a writing prompt''s short names, the tag its stories carry, may be saved (S1-E11-104).';
revoke all on function public.writing_prompt_tags_are_valid(jsonb) from public, anon, authenticated;

alter table public.writing_prompts
  add column other_words jsonb not null default '{}'
    constraint writing_prompts_other_words_valid check (public.writing_prompt_words_are_valid(other_words)),
  add column tag_names jsonb not null default '{}'
    constraint writing_prompts_tag_names_valid check (public.writing_prompt_tags_are_valid(tag_names)),
  add column prompt_kind text not null default 'weekly'
    constraint writing_prompts_kind_is_known check (prompt_kind in ('weekly', 'campaign')),
  add column ends_on date,
  add column campaign_slug text references public.landing_pages (slug) on update cascade on delete set null,
  -- English is the main language; Romanian is one of the others now.
  alter column prompt_ro drop not null,
  -- A weekly prompt's last day is always its seventh; only a campaign has a last day and a page.
  add constraint writing_prompts_days_fit_the_kind check (
    case prompt_kind
      when 'campaign' then ends_on is not null and ends_on >= starts_on
      else ends_on is null and campaign_slug is null
    end),
  -- Two campaigns can never share a day.
  add constraint writing_prompts_one_campaign_at_a_time
    exclude using gist (daterange(starts_on, ends_on, '[]') with &&)
    where (prompt_kind = 'campaign' and deleted_at is null);

comment on table public.writing_prompts is
  'kind: platform
The writing prompts on the Writers'' hub: staff-written words in the site''s languages. A weekly prompt runs 7 days from its start day (GAPS-12c); a campaign prompt runs from its first to its last day (S1-E11-104). No personal data.';
comment on column public.writing_prompts.other_words is
  'The words in the languages after English and Romanian, by code: {"sv": "…"}. A missing one is read in English (S1-E11-104).';
comment on column public.writing_prompts.tag_names is
  'The prompt''s short name in each language, {"en": "The suitcase"}: the tag its stories carry (S1-E11-104, S1-E11-105).';
comment on column public.writing_prompts.prompt_kind is
  'weekly: 7 days, the prompt of the week. campaign: from starts_on to ends_on, beside the weekly one (S1-E11-104).';
comment on column public.writing_prompts.ends_on is
  'A campaign prompt''s last day, included, in Romanian time. Null for a weekly prompt, which always runs 7 days (S1-E11-104).';
comment on column public.writing_prompts.campaign_slug is
  'The campaign''s page at /c/<slug>, or null when it has none (S1-E11-104).';

-- A campaign may start on the same day as a weekly prompt, so only the weekly ones share this rule.
drop index public.writing_prompts_one_per_start_day;
create unique index writing_prompts_one_per_start_day
  on public.writing_prompts (starts_on) where deleted_at is null and prompt_kind = 'weekly';
create index writing_prompts_campaign_slug on public.writing_prompts (campaign_slug)
  where campaign_slug is not null;

-- 2. What members read ----------------------------------------------------------------------------

/**
 * writers_hub_prompts: the weekly prompts that have started, newest first (GAPS-12c). The apps read
 * it, so its answer keeps its shape: campaign prompts are left out, and a prompt without Romanian
 * words gives the English ones in prompt_ro.
 * Inputs: none. Returns: up to 8 rows: the prompt's ID and words, its first and last day, whether
 *   today is one of its 7 days and how many writers have a story started from it (a number only;
 *   deleted stories don't count). Nothing for a signed-out caller.
 * Flow: the apps, and hub_writing_prompts() below.
 */
create or replace function public.writers_hub_prompts()
returns table (
  prompt_id uuid,
  prompt_ro text,
  prompt_en text,
  starts_on date,
  ends_on date,
  is_current boolean,
  writer_count integer
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    writing_prompts.id,
    coalesce(writing_prompts.prompt_ro, writing_prompts.prompt_en),
    writing_prompts.prompt_en,
    writing_prompts.starts_on,
    writing_prompts.starts_on + 6,
    public.romania_today() <= writing_prompts.starts_on + 6,
    (select count(distinct stories.user_id)::integer from public.stories
      where stories.writing_prompt_id = writing_prompts.id and stories.deleted_at is null)
  from public.writing_prompts
  where (select auth.uid()) is not null
    and writing_prompts.deleted_at is null
    and writing_prompts.prompt_kind = 'weekly'
    -- An upcoming prompt stays hidden until its first day.
    and writing_prompts.starts_on <= public.romania_today()
  order by writing_prompts.starts_on desc
  limit 8;
$$;
comment on function public.writers_hub_prompts() is
  'The weekly writing prompts that have started, newest first, each with how many writers started a story from it, in Romanian and English; the apps read it (GAPS-12c, S1-E11-104).';

/**
 * hub_writing_prompts: what the website shows of the writing prompts, in the reader's language.
 *
 * @param wanted_language - the page's language ("sv"); an unknown one, or null, reads in English
 * @param wanted_prompt_id - one more prompt to include, for a link to it, even when it is older than
 *   the ones shown; one that is deleted or hasn't started is left out
 * @returns the started weekly prompts, newest first (at most 8, as writers_hub_prompts()), then the
 *   campaign prompt that runs today, if any. For each: the words and the language they are in, its
 *   short name (null without one), its days, whether it runs today, how many writers have a story from it, and the campaign's page
 *   while visitors can open it. Nothing for a signed-out caller.
 * Errors: none. Flow: HubPrompt, HubCampaignPrompt, HomeHubCard, TogetherPrompt and PromptNote →
 *   useHubPrompts → api/hubPrompts.ts → this function.
 */
create function public.hub_writing_prompts(wanted_language text default 'en',
  wanted_prompt_id uuid default null)
returns table (
  prompt_id uuid,
  prompt_kind text,
  words text,
  words_language text,
  tag_name text,
  starts_on date,
  ends_on date,
  is_current boolean,
  writer_count integer,
  campaign_slug text
)
language sql
stable
security definer
set search_path = ''
as $$
  with weekly as (
    -- Step 1: the weekly prompts, exactly the ones the apps show.
    select listed.prompt_id as id, listed.ends_on, listed.is_current, listed.writer_count
    from public.writers_hub_prompts() as listed
  ),
  shown as (
    select weekly.id, weekly.ends_on, weekly.is_current, weekly.writer_count from weekly
    union all
    -- Step 2: the campaign prompt that runs today, and the prompt a link asks for.
    select writing_prompts.id, last_day.ends_on, public.romania_today() <= last_day.ends_on,
      (select count(distinct stories.user_id)::integer from public.stories
        where stories.writing_prompt_id = writing_prompts.id and stories.deleted_at is null)
    from public.writing_prompts
    cross join lateral (
      select coalesce(writing_prompts.ends_on, writing_prompts.starts_on + 6) as ends_on) as last_day
    where (select auth.uid()) is not null
      and writing_prompts.deleted_at is null
      and writing_prompts.starts_on <= public.romania_today()
      and ((writing_prompts.prompt_kind = 'campaign' and public.romania_today() <= writing_prompts.ends_on)
        or writing_prompts.id = wanted_prompt_id)
      and writing_prompts.id not in (select weekly.id from weekly)
  )
  -- Step 3: the reader's own words, or the English ones.
  select prompts.id, prompts.prompt_kind,
    coalesce(own.words, prompts.prompt_en),
    case when own.words is null then 'en' else wanted_language end,
    coalesce(prompts.tag_names ->> wanted_language, prompts.tag_names ->> 'en'),
    prompts.starts_on, shown.ends_on, shown.is_current, shown.writer_count,
    -- Step 4: the link to the page only while the page is there to open.
    (select pages.slug from public.landing_pages as pages
      cross join lateral public.landing_page_live_version(pages.id) as live
      where pages.slug = prompts.campaign_slug and pages.archived_at is null and live.id is not null
        and (live.take_down_on is null or live.take_down_on > public.romania_today()))
  from shown
  join public.writing_prompts as prompts on prompts.id = shown.id
  cross join lateral (select case when wanted_language = 'ro' then prompts.prompt_ro
    else prompts.other_words ->> wanted_language end as words) as own
  order by prompts.prompt_kind desc, prompts.starts_on desc;
$$;
comment on function public.hub_writing_prompts(text, uuid) is
  'The started weekly prompts and the campaign prompt that runs today, in the reader''s language or in English, for the website (S1-E11-104).';
revoke all on function public.hub_writing_prompts(text, uuid) from public, anon;
grant execute on function public.hub_writing_prompts(text, uuid) to authenticated;

/**
 * hub_prompt_picks: as NEWLOOK-3c wrote it, with one change: a prompt without Romanian words gives
 * its English ones, so its answer never misses a text.
 */
create or replace function public.hub_prompt_picks()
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
  ),
  latest_prompt as (
    -- The newest prompt that has started and still has picks.
    select writing_prompts.id, writing_prompts.prompt_en,
      -- S1-E11-104: a prompt without Romanian words is read in English.
      coalesce(writing_prompts.prompt_ro, writing_prompts.prompt_en) as prompt_ro
    from public.writing_prompts
    where writing_prompts.deleted_at is null
      and writing_prompts.starts_on <= public.romania_today()
      and exists (select 1 from public.prompt_picks
                  where prompt_picks.writing_prompt_id = writing_prompts.id
                    and prompt_picks.removed_at is null)
    order by writing_prompts.starts_on desc
    limit 1
  ),
  shown as (
    select prompt_picks.position, (public.story_card_json(stories.id)) as card,
      public.story_like_total(stories.id) as likes, public.story_read_total(stories.id) as reads
    from latest_prompt
    join public.prompt_picks on prompt_picks.writing_prompt_id = latest_prompt.id
      and prompt_picks.removed_at is null
    join public.stories on stories.id = prompt_picks.story_id
    where public.prompt_pick_refusal(latest_prompt.id, stories.id) is null
      -- CLAUDE.md rule 18: never above the reader's rating; rule 6: never across a block.
      and public.rating_allows(stories.rating)
      and not exists (select 1 from blocked where blocked.person_id = stories.user_id)
      -- COUNTRY-1: never a story hidden in the reader's country.
      and not public.story_hidden_here(stories.hidden_in_countries, stories.user_id)
  )
  select case
    -- Signed in only, and only while staff keep the section on.
    when (select caller.id from caller) is null or not public.is_feature_enabled('prompt_picks') then null
    when not exists (select 1 from shown) then null
    else (
      select jsonb_build_object('prompt_id', latest_prompt.id, 'prompt_ro', latest_prompt.prompt_ro,
        'prompt_en', latest_prompt.prompt_en,
        'stories', (select jsonb_agg(jsonb_build_object('story_id', shown.card ->> 'id',
            'slug', shown.card ->> 'slug', 'title', shown.card ->> 'title',
            'writer_handle', shown.card -> 'writer' ->> 'handle',
            'likes', shown.likes, 'reads', shown.reads) order by shown.position) from shown))
      from latest_prompt)
    end;
$$;

-- 3. What staff save ------------------------------------------------------------------------------

/**
 * writing_prompt_log_values: what the audit log keeps of a prompt.
 *
 * @param prompt - the row
 * @returns its kind, words, days and page
 * Errors: none. Who calls it: admin_save_writing_prompt() and admin_delete_writing_prompt().
 */
create function public.writing_prompt_log_values(prompt public.writing_prompts)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select jsonb_build_object('prompt_kind', prompt.prompt_kind, 'prompt_ro', prompt.prompt_ro,
    'prompt_en', prompt.prompt_en, 'other_words', prompt.other_words, 'tag_names', prompt.tag_names, 'starts_on', prompt.starts_on,
    'ends_on', prompt.ends_on, 'campaign_slug', prompt.campaign_slug);
$$;
comment on function public.writing_prompt_log_values(public.writing_prompts) is
  'Internal: a writing prompt as the audit log keeps it (S1-E11-104).';
revoke all on function public.writing_prompt_log_values(public.writing_prompts) from public, anon, authenticated;

/**
 * tidy_texts_by_language: a list of texts by language, ready to save.
 *
 * @param texts - {"sv": " Resväskan ", "de": ""}, or null
 * @returns {"sv": "Resväskan"}: no spaces around a text and no empty ones; {} for null
 * Errors: check_violation when it isn't such a list. Who calls it: admin_save_writing_prompt().
 */
create function public.tidy_texts_by_language(texts jsonb)
returns jsonb
language plpgsql
immutable
set search_path = ''
as $$
begin
  if texts is not null and jsonb_typeof(texts) <> 'object' then
    raise exception 'The texts must be listed by language.' using errcode = 'check_violation';
  end if;
  return (select coalesce(jsonb_object_agg(held.code, btrim(held.words)), '{}')
    from jsonb_each_text(coalesce(texts, '{}')) as held (code, words)
    where btrim(coalesce(held.words, '')) <> '');
end;
$$;
comment on function public.tidy_texts_by_language(jsonb) is
  'Internal: texts by language without the empty ones and without spaces around them (S1-E11-104).';
revoke all on function public.tidy_texts_by_language(jsonb) from public, anon, authenticated;

/*
 * The new values come after the old ones and may be left out, so a staff page that is still open
 * from before the release saves a weekly prompt as it did.
 */
drop function public.admin_save_writing_prompt(uuid, text, text, date);

/**
 * admin_save_writing_prompt: adds a writing prompt, or changes one.
 *
 * @param prompt_id - null to add one
 * @param prompt_ro - the Romanian words, or empty
 * @param prompt_en - the English words, 1 to 300 characters
 * @param starts_on - the first day
 * @param other_words - the words in the other languages, {"sv": "…"}; an empty text takes that
 *   language away; null leaves them as they are
 * @param prompt_kind - weekly or campaign, for a new prompt; a saved prompt keeps its kind
 * @param ends_on - a campaign's last day; null for a weekly prompt
 * @param campaign_slug - a campaign's page, the part after /c/, or empty
 * @param tag_names - the short name in each language, up to 30 characters, by the same rules as
 *   other_words
 * @returns the prompt's ID
 * Errors: insufficient_privilege unless the caller may act on contests; check_violation for a
 *   missing, long or unknown value or a last day before the first; unique_violation when another
 *   weekly prompt starts that day; exclusion_violation when another campaign has one of the days;
 *   foreign_key_violation when there is no such page; no_data_found for an unknown prompt.
 * Logged as writing_prompt.saved with the before and after values.
 */
create function public.admin_save_writing_prompt(prompt_id uuid, prompt_ro text, prompt_en text,
  starts_on date, other_words jsonb default null, prompt_kind text default 'weekly',
  ends_on date default null, campaign_slug text default null, tag_names jsonb default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  before_row public.writing_prompts;
  saved public.writing_prompts;
  romanian_words text := nullif(btrim(coalesce(admin_save_writing_prompt.prompt_ro, '')), '');
  page_slug text := nullif(btrim(coalesce(admin_save_writing_prompt.campaign_slug, '')), '');
  tidy_words jsonb;
  tidy_tags jsonb;
begin
  -- Step 1: staff with the contests area only (the server decides, architecture 1.8.1).
  if not public.staff_may('contests', 'act') then
    raise exception 'Only contest staff can change writing prompts.' using errcode = 'insufficient_privilege';
  end if;
  if starts_on is null then
    raise exception 'A prompt needs a start day.' using errcode = 'check_violation';
  end if;
  -- Step 2: the other languages and the short names, without the empty ones.
  tidy_words := public.tidy_texts_by_language(other_words);
  tidy_tags := public.tidy_texts_by_language(tag_names);
  -- Step 3: a new prompt, or the change to one that exists. The table's own checks refuse a
  -- value that doesn't fit.
  if prompt_id is null then
    insert into public.writing_prompts (prompt_ro, prompt_en, starts_on, other_words, tag_names,
      prompt_kind, ends_on, campaign_slug, updated_by_user_id)
    values (romanian_words, btrim(coalesce(prompt_en, '')), starts_on, tidy_words,
      tidy_tags, prompt_kind, ends_on, page_slug, (select auth.uid()))
    returning * into saved;
  else
    select * into before_row from public.writing_prompts
    where writing_prompts.id = prompt_id and deleted_at is null for update;
    if before_row.id is null then
      raise exception 'There is no such writing prompt.' using errcode = 'no_data_found';
    end if;
    update public.writing_prompts set prompt_ro = romanian_words,
      prompt_en = btrim(coalesce(admin_save_writing_prompt.prompt_en, '')),
      starts_on = admin_save_writing_prompt.starts_on,
      other_words = case when admin_save_writing_prompt.other_words is null
        then before_row.other_words else tidy_words end,
      tag_names = case when admin_save_writing_prompt.tag_names is null
        then before_row.tag_names else tidy_tags end,
      ends_on = admin_save_writing_prompt.ends_on,
      campaign_slug = page_slug,
      updated_by_user_id = (select auth.uid())
    where id = prompt_id returning * into saved;
  end if;
  -- Step 4: the audit log keeps what changed, in the same transaction.
  perform public.log_staff_action('writing_prompt.saved', 'writing_prompts', saved.id::text, null, null,
    case when before_row.id is null then null else public.writing_prompt_log_values(before_row) end,
    public.writing_prompt_log_values(saved));
  return saved.id;
end;
$$;
comment on function public.admin_save_writing_prompt(uuid, text, text, date, jsonb, text, date, text, jsonb) is
  'Contest staff add or change a weekly or campaign writing prompt, in any language of the site; logged with before and after (GAPS-12c, S1-E11-104).';
revoke all on function public.admin_save_writing_prompt(uuid, text, text, date, jsonb, text, date, text, jsonb) from public, anon;
grant execute on function public.admin_save_writing_prompt(uuid, text, text, date, jsonb, text, date, text, jsonb) to authenticated;

/**
 * admin_delete_writing_prompt: takes a writing prompt off the hub and the staff list (GAPS-12c).
 * Stories started from it keep their link; the audit log keeps every language's words.
 * Input: prompt_id. Returns: true.
 * Errors: insufficient_privilege unless the caller may act on contests; no_data_found for an
 *   unknown prompt.
 */
create or replace function public.admin_delete_writing_prompt(prompt_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  deleted public.writing_prompts;
begin
  -- Step 1: staff with the contests area only.
  if not public.staff_may('contests', 'act') then
    raise exception 'Only contest staff can change writing prompts.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: a soft delete, so a story keeps the prompt it was started from.
  update public.writing_prompts set deleted_at = now(), updated_by_user_id = (select auth.uid())
  where id = prompt_id and deleted_at is null returning * into deleted;
  if deleted.id is null then
    raise exception 'There is no such writing prompt.' using errcode = 'no_data_found';
  end if;
  -- Step 3: the audit log keeps what it said.
  perform public.log_staff_action('writing_prompt.deleted', 'writing_prompts', deleted.id::text, null, null,
    public.writing_prompt_log_values(deleted), null);
  return true;
end;
$$;

-- 4. The first campaign ---------------------------------------------------------------------------

/*
 * The Wizard of Oz, 4 January to 28 February 2027. Words: the community plan of 23 Dec 2026 and the
 * LANGUAGES thread (S1-E18-26). It is left out when a campaign already has one of these days.
 * Its page is the one S1-E11-101 publishes; a database without that page gets the prompt without a link.
 */
insert into public.writing_prompts (prompt_kind, starts_on, ends_on, campaign_slug, prompt_en, prompt_ro, other_words, tag_names)
select 'campaign', date '2027-01-04', date '2027-02-28',
  (select pages.slug from public.landing_pages as pages where pages.slug = 'retell-the-wizard-of-oz'),
  $words$Reimagine The Wizard of Oz in a world of your own. What if the yellow brick road became a river, and the Tin Man took the shape of a ship? Write a story, a poem or an essay. Around 1,000 words is plenty.$words$,
  $words$Reimaginează Vrăjitorul din Oz într-o lume inventată de tine. Ce-ar fi dacă drumul de cărămidă galbenă ar deveni un râu, iar Omul de Tinichea ar lua forma unei corăbii? Scrie o poveste, o poezie sau un eseu. În jur de 1.000 de cuvinte ajung.$words$,
  $words${
     "sv": "Tänk dig Trollkarlen från Oz i en värld som du själv har hittat på. Tänk om den gula tegelstensvägen blev en flod och Plåtmannen tog formen av ett skepp? Skriv en berättelse, en dikt eller en essä. Omkring 1 000 ord räcker gott.",
     "nb": "Se for deg Trollmannen fra Oz i en verden du har funnet på selv. Hva om den gule mursteinsveien ble en elv, og Blikkmannen fikk form som et skip? Skriv en fortelling, et dikt eller et essay. Rundt 1000 ord er mer enn nok.",
     "da": "Forestil dig Troldmanden fra Oz i en verden, du selv har fundet på. Hvad nu, hvis den gule murstensvej blev en flod, og Blikmanden fik form som et skib? Skriv en fortælling, et digt eller et essay. Omkring 1.000 ord er rigeligt.",
     "de": "Stell dir den Zauberer von Oz in einer Welt vor, die du erfunden hast. Was wäre, wenn aus der gelben Ziegelsteinstraße ein Fluss würde und der Blechmann die Gestalt eines Schiffs annähme? Schreib eine Geschichte, ein Gedicht oder einen Essay. Rund 1.000 Wörter reichen völlig.",
     "fr": "Imagine Le Magicien d’Oz dans un monde bien à toi. Et si la route de briques jaunes devenait un fleuve, et que l’Homme de fer-blanc prenait la forme d’un bateau ? Écris une histoire, un poème ou un essai. Environ 1 000 mots suffisent largement.",
     "es": "Imagina El mago de Oz en un mundo inventado por ti. ¿Y si el camino de baldosas amarillas se convirtiera en un río y el Hombre de Hojalata tomara la forma de un barco? Escribe una historia, un poema o un ensayo. Con unas 1000 palabras basta.",
     "it": "Immagina Il mago di Oz in un mondo tutto tuo. E se la strada di mattoni gialli diventasse un fiume e l’Uomo di Latta prendesse la forma di una nave? Scrivi una storia, una poesia o un saggio. Bastano circa 1000 parole.",
     "pt": "Imagine O Mágico de Oz em um mundo inventado por você. E se a estrada de tijolos amarelos virasse um rio e o Homem de Lata tomasse a forma de um navio? Escreva uma história, um poema ou um ensaio. Cerca de 1.000 palavras já bastam."
   }$words$::jsonb,
  $words${"en": "Oz retold", "ro": "Oz repovestit", "sv": "Oz på nytt", "nb": "Oz på nytt", "da": "Oz på ny", "de": "Oz neu erzählt", "fr": "Oz, autrement", "es": "Oz a tu manera", "it": "Oz raccontato di nuovo", "pt": "Oz recontado"}$words$::jsonb
where not exists (
  select 1 from public.writing_prompts as others
  where others.prompt_kind = 'campaign' and others.deleted_at is null
    and daterange(others.starts_on, others.ends_on, '[]') && daterange('2027-01-04', '2027-02-28', '[]'));
