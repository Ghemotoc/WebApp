-- ABOUT-4 to ABOUT-5e: the About us page after Robert's first look at it live (ABOUT thread, 22 Dec
-- 2026, 20:26 to 20:45 UTC; board v10) and the Classes page's countries (Robert, 19 Dec 2026, 09:52
-- UTC: "Worldwide too."). Handoff: 05_product-and-build/handoffs/2026-12-19_about-rebuild_brief.md
-- (v6 to v10) and …_ro-copy.md (its lines marked [NEW]).
--
-- What it changes, and why:
-- 1. landing_about_problems(): the icon "spark" is gone and "pin", a map pin, takes its place,
--    because "We are here" is a place (Robert, 20:45 UTC: never the sparkle).
-- 2. about_cover_wall(): at most one anthem and one work per writer or classic author. Half of the
--    18 covers were town anthems, because every classic had the same chance (Robert, 20:33 UTC).
-- 3. New published versions of /c/about and /c/teachers with a few words changed: the new title
--    "Every story starts tangled.", nine Romanian wording fixes, "pin" for "spark", and class
--    spaces in schools worldwide instead of five countries.
-- What stays: every other word. Each change swaps one exact phrase in one field, so a text staff
-- have edited since is kept as they wrote it. Drafts and scheduled versions get the same swaps,
-- so Publish still accepts them. Running it twice changes nothing the second time.
-- Who reads it: landing_page() for /c/about and /c/teachers, the page builder and the About hero.

/* ---------- 1. The map pin in the icon list ---------- */

/*
 * landing_about_problems: the problems of the About us page's blocks beyond their text fields.
 * The same as …101303_about3_about_us_rebuild.sql, which explains each line format, with the icon
 * "pin" in place of "spark" (src/features/landing-pages/lib/aboutLines.ts lists the same icons).
 * Inputs: the block and its path. Returns: the problems, empty when there are none.
 * Where it fits: landing_block_extra_problems(), so Publish and the seeding below both use it.
 */
create or replace function public.landing_about_problems(block jsonb, block_path text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  block_kind text := block ->> 'kind';
  -- The pieces of the patterns: an icon, a part with words and a part that may be empty.
  icon text := '\s*(pen|chat|book|pin|news|hands|building|bookmark|cap|library|globe|heart|languages|key|no_ai|eye_off|person_check|code|coins|mail)\s*';
  words text := '[^|]*[^|[:space:]][^|]*';
  any_words text := '[^|]*';
  problems text[] := '{}';
  block_link text := btrim(coalesce(block ->> 'link', ''));
begin
  -- Step 1: each kind's lines.
  problems := case block_kind
    when 'mission_values' then public.landing_about_lines_problems(block, block_path, 'values', 3, 3,
      '^' || words || '\|' || any_words || '\|\s*(notebook|journal|road)\s*\|' || any_words || '$')
    when 'name_meanings' then public.landing_about_lines_problems(block, block_path, 'meanings', 2, 4,
      '^' || words || '\|' || any_words || '\|\s*(yarn|fluff|cat|paper)\s*$')
    when 'person_facts' then public.landing_about_lines_problems(block, block_path, 'fact_lines', 1, 8,
      '^' || icon || '\|' || words || '$')
    when 'big_numbers' then
      public.landing_about_lines_problems(block, block_path, 'numbers', 2, 4,
        '^' || words || '\|' || any_words || '$')
      || public.landing_about_lines_problems(block, block_path, 'sources', 0, 6,
        '^' || words || '\|\s*https://[^[:space:]|]+\s*$')
    when 'goal_cards' then public.landing_about_lines_problems(block, block_path, 'goals', 1, 5,
      '^\s*(4|5|8|10|16)\s*\|' || words || '\|' || any_words || '$')
    when 'journey' then public.landing_about_lines_problems(block, block_path, 'stops', 2, 10,
      '^' || icon || '\|' || any_words || '\|' || words || '\|' || any_words || '(\|\s*now\s*)?$')
    when 'icon_tiles' then public.landing_about_lines_problems(block, block_path, 'tiles', 2, 4,
      '^' || icon || '\|' || words || '\|' || any_words || '$')
    when 'help_band' then public.landing_about_lines_problems(block, block_path, 'ways', 1, 4,
      '^' || icon || '\|' || words || '\|' || any_words || '$')
    else '{}'::text[]
  end;
  -- Step 2: Meet Robert's and the UN goals' link, when either language shows its words.
  if block_kind in ('person_facts', 'goal_cards')
     and (btrim(coalesce(block #>> '{ro,link_label}', '')) <> ''
          or btrim(coalesce(block #>> '{en,link_label}', '')) <> '') then
    if block_link = '' then
      problems := problems || (block_path || '.link:empty');
    elsif block_link !~ '^(/([a-z0-9_-][a-z0-9/_-]*)?|https://[^\s]+)$' then
      problems := problems || (block_path || '.link:bad_link');
    end if;
  end if;
  return problems;
end;
$$;

comment on function public.landing_about_problems(jsonb, text) is
  'Internal: the problems of the About us page''s blocks beyond their text fields: their line formats and links (ABOUT-3; the map pin icon, ABOUT-5e).';
revoke all on function public.landing_about_problems(jsonb, text) from public;

/* ---------- 2. The About hero's wall of covers ---------- */

/*
 * about_cover_wall: the covers on the About us hero's wall (ABOUT-3, board v5.8), varied since
 * ABOUT-5b (Robert, 22 Dec 2026, 20:33 UTC: the covers should not look alike).
 * Inputs: none. Returns: jsonb, a list of up to 18 story cards (story_card_json), in a new random
 *   order on every call: up to 9 members' stories first, then classics to fill the wall.
 * Varied: one story per writer; one work per classic author, or per series when a work has no
 *   author; and one anthem at most, whoever wrote it.
 * The rules, the same as the join prompt's covers (board A19), because a visitor reads this page
 * signed out: rated All ages only (never 13+, 16+ or 18+, and so never Erotica); public and not
 * only for a class; written by a member aged 18 or over, so no minor's work is put on show; not
 * held back by moderation (featured_ineligible_reason); never a story hidden in the visitor's
 * country (COUNTRY-1). The cheap checks run first, then a random few go through the slower ones,
 * so the page doesn't wait on twenty thousand classics.
 * Errors: none. Where it fits: src/features/landing-pages/api/aboutCoverWall.ts, once per visit.
 */
create or replace function public.about_cover_wall()
returns jsonb
language sql
volatile
security definer
set search_path = ''
as $$
  with classics_account as (
    select profiles.id from public.profiles
    where profiles.handle = (public.setting_value('classics_account_handle') #>> '{}')
      and profiles.deleted_at is null
  ),
  open_stories as (
    select stories.id, stories.user_id, stories.hidden_in_countries, stories.classic_author_id,
           stories.user_id in (select classics_account.id from classics_account) as is_classic
    from public.stories
    where stories.rating = 'all_ages'
      and stories.deleted_at is null
      and stories.visibility = 'public'
      and not stories.class_only
  ),
  -- Members: a random 300 stories with a chapter out, then one per writer. The chapter is asked
  -- for here, so a writer with one empty story keeps a place through the others.
  member_draw as (
    select * from open_stories
    where not open_stories.is_classic
      and exists (select 1 from public.chapters
                  where chapters.story_id = open_stories.id and chapters.status = 'published'
                    and chapters.deleted_at is null)
    order by random() limit 300
  ),
  member_pool as (
    select distinct on (member_draw.user_id) member_draw.* from member_draw
    order by member_draw.user_id, random()
  ),
  members_picked as (
    select shuffled.id from (select * from member_pool order by random() limit 60) as shuffled
    where public.featured_ineligible_reason(shuffled.id) is null
      and public.age_band_of(shuffled.user_id) = '18_plus'
      and not public.story_hidden_here(shuffled.hidden_in_countries, shuffled.user_id)
    limit 9
  ),
  -- Classics: a random 300 works, each with the group only one cover may come from.
  classic_draw as (
    select * from open_stories where open_stories.is_classic order by random() limit 300
  ),
  classic_groups as (
    select classic_draw.*,
      case when works.anthem_kind is not null then 'anthem'
           else coalesce(classic_draw.classic_author_id, series.series_id, classic_draw.id)::text
      end as one_cover_group
    from classic_draw
    left join public.classic_works as works on works.story_id = classic_draw.id
    left join lateral (
      select entries.series_id from public.story_series_stories as entries
      where entries.story_id = classic_draw.id order by entries.series_id limit 1
    ) as series on true
  ),
  classic_pool as (
    select distinct on (classic_groups.one_cover_group) classic_groups.* from classic_groups
    order by classic_groups.one_cover_group, random()
  ),
  classics_picked as (
    select shuffled.id from (select * from classic_pool order by random() limit 60) as shuffled
    where public.featured_ineligible_reason(shuffled.id) is null
      and not public.story_hidden_here(shuffled.hidden_in_countries, shuffled.user_id)
    limit 18
  ),
  wall as (
    select chosen.id from (
      select members_picked.id, 0 as turn from members_picked
      union all
      select classics_picked.id, 1 as turn from classics_picked
    ) as chosen
    order by chosen.turn, random()
    limit 18
  )
  select coalesce(jsonb_agg(public.story_card_json(wall.id) order by random()), '[]'::jsonb)
  from wall;
$$;

comment on function public.about_cover_wall() is
  'Up to 18 story covers for the About us hero, shuffled on every call: All ages, public, members aged 18 or over and classics, never hidden here, one per writer or classic author and one anthem at most (ABOUT-3, ABOUT-5b).';
revoke all on function public.about_cover_wall() from public;
grant execute on function public.about_cover_wall() to anon, authenticated;

/* ---------- 3. The words ---------- */

/*
 * pg_temp.about5_swaps: the exact phrases to change, by page, block, language and field. A
 * temporary table, gone when the migration's session ends.
 */
create temporary table about5_swaps (
  page_slug text, block_id text, language_code text, field_name text, old_words text, new_words text
);

insert into about5_swaps values
  -- The title (Robert, 22 Dec 2026, 20:43 UTC).
  ('about', 'about-hero', 'en', 'title', 'Every story starts as a', 'Every story starts'),
  ('about', 'about-hero', 'en', 'title_accent', 'tangle.', 'tangled.'),
  ('about', 'about-hero', 'ro', 'title', 'Orice poveste începe ca un', 'Orice poveste începe'),
  ('about', 'about-hero', 'ro', 'title_accent', 'ghem încâlcit.', 'încâlcită.'),
  -- The Romanian wording fixes (ABOUT-4). An editor of texts is a "redactor" in Romanian;
  -- "editor" there means a publisher.
  ('about', 'about-name', 'ro', 'meanings', '{{productName}} de puf |', 'Ghem de puf |'),
  ('about', 'about-founder', 'ro', 'body', 'în drum spre serviciu, în pauză', 'pe drum, în pauză'),
  ('about', 'about-goals', 'ro', 'goals', 'pentru scriitori, editori și freelanceri',
    'pentru scriitori, redactori și freelanceri'),
  ('about', 'about-goals', 'ro', 'goals', '10 | Reducerea inegalităților |', '10 | Inegalități reduse |'),
  ('about', 'about-journey', 'ro', 'stops', 'Așa că începe să construiască unul singur.',
    'Așa că începe să construiască un singur loc pentru toate.'),
  ('about', 'about-journey', 'ro', 'stops', 'Editori, traducători și ghostwriteri',
    'Redactori, traducători și ghostwriteri'),
  ('about', 'about-journey', 'ro', 'stops', 'O editură la care scriitorii aplică. Plătește editorul,',
    'O editură la care scriitorii își trimit propunerile. Plătește redactorul,'),
  ('about', 'about-journey', 'ro', 'end_words', 'Dar sigur va exista ceva, iar tu ne poți ajuta să-l scriem.',
    'Dar sigur va fi ceva, iar tu ne poți ajuta să-l facem posibil.'),
  ('about', 'about-help', 'ro', 'ways', 'investitori angel', 'business angels'),
  -- Today's stop gets the map pin (Robert, 22 Dec 2026, 20:45 UTC).
  ('about', 'about-journey', 'en', 'stops', 'spark | ', 'pin | '),
  ('about', 'about-journey', 'ro', 'stops', 'spark | ', 'pin | '),
  -- Class spaces are for schools anywhere (Robert, 19 Dec 2026, 09:52 UTC).
  ('teachers', 'teachers-facts', 'en', null, 'Schools in Sweden, Denmark, Norway, Romania and Moldova.',
    'Schools worldwide.'),
  ('teachers', 'teachers-facts', 'ro', null, 'Școli din Suedia, Danemarca, Norvegia, România și Moldova.',
    'Școli din toată lumea.');

/*
 * pg_temp.about5_new_words: one page's content with the phrases above swapped.
 * Inputs: the page's slug and a version's content. Returns: the content; the same when nothing
 *   matched, so staff's own words are never touched.
 * A field name of null means a facts table, whose words sit in its entries' "body".
 */
create function pg_temp.about5_new_words(page_slug_wanted text, page_content jsonb)
returns jsonb
language plpgsql
as $$
declare
  swap record;
  block_place integer;
  entry_place integer;
  field_path text[];
begin
  for swap in select * from about5_swaps where about5_swaps.page_slug = page_slug_wanted loop
    -- Step 1: where the block sits in this version; staff may have moved or removed it.
    select blocks.place::integer - 1 into block_place
    from jsonb_array_elements(page_content -> 'blocks') with ordinality as blocks (block, place)
    where blocks.block ->> 'id' = swap.block_id;
    continue when block_place is null;
    field_path := array['blocks', block_place::text, swap.language_code];
    -- Step 2: the field, or the facts table's entry that holds exactly the old words.
    if swap.field_name is null then
      select entries.place::integer - 1 into entry_place
      from jsonb_array_elements(page_content #> array_append(field_path, 'entries')) with ordinality as entries (entry, place)
      where entries.entry ->> 'body' = swap.old_words;
      continue when entry_place is null;
      field_path := field_path || array['entries', entry_place::text, 'body'];
    else
      field_path := field_path || swap.field_name;
    end if;
    -- Step 3: swap the phrase, only where the field still has it.
    if strpos(coalesce(page_content #>> field_path, ''), swap.old_words) > 0 then
      page_content := jsonb_set(page_content, field_path,
        to_jsonb(replace(page_content #>> field_path, swap.old_words, swap.new_words)));
    end if;
  end loop;
  return page_content;
end;
$$;

/*
 * pg_temp.about5_publish: gives one page its new words.
 * It publishes a new version from today when the live one changes, so the earlier version stays
 * in the page's history, and swaps the same words inside drafts and scheduled versions. Nothing
 * happens when the page doesn't exist or already has the new words.
 * Errors: raises check_violation when the new content would not pass Publish in the editor.
 */
create function pg_temp.about5_publish(page_slug_wanted text)
returns void
language plpgsql
as $$
declare
  page public.landing_pages;
  live_content jsonb;
  new_content jsonb;
  content_problems text[];
begin
  -- Step 1: the page and its live version.
  select * into page from public.landing_pages where landing_pages.slug = page_slug_wanted;
  if not found then
    return;
  end if;
  live_content := (public.landing_page_live_version(page.id)).content;
  new_content := pg_temp.about5_new_words(page_slug_wanted, live_content);
  -- Step 2: drafts and scheduled versions keep staff's work and get the same words.
  update public.landing_page_versions as versions
  set content = pg_temp.about5_new_words(page_slug_wanted, versions.content)
  where versions.page_id = page.id
    and (versions.status = 'draft'
         or (versions.status = 'published' and versions.show_from > public.romania_today()))
    and versions.content <> pg_temp.about5_new_words(page_slug_wanted, versions.content);
  -- Step 3: a new live version, only when its words changed and it passes Publish's checks.
  if live_content is null or new_content = live_content then
    return;
  end if;
  content_problems := public.landing_page_problems(page.page_type, new_content);
  if cardinality(content_problems) > 0 then
    raise exception 'The page % has problems: %', page_slug_wanted, content_problems
      using errcode = 'check_violation';
  end if;
  insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
  values (page.id, new_content, 'published', public.romania_today(), clock_timestamp());
end;
$$;

select pg_temp.about5_publish('about');
select pg_temp.about5_publish('teachers');

-- Earlier versions of About us keep every word, but their sparkle becomes the pin too: Publish no
-- longer knows the sparkle, so a version staff restore would otherwise be refused.
update public.landing_page_versions as versions
set content = replace(versions.content::text, 'spark | ', 'pin | ')::jsonb
from public.landing_pages as pages
where pages.id = versions.page_id and pages.slug = 'about'
  and versions.content::text like '%spark | %';

drop function pg_temp.about5_publish(text);
drop function pg_temp.about5_new_words(text, jsonb);
drop table about5_swaps;
