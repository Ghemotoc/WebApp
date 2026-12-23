/*
 * Migration: the three rating names on the Help pages and in the staff lists (story S1-E3-15).
 *
 * Why: people see Everyone, Young Adult and Adult on every screen, as in the Terms and the
 * Community guidelines (Robert, 3 Dec 2026). The stored ratings stay all_ages, 13_plus, 16_plus
 * and 18_plus, and rating_allows() stays as it is, so nobody gains or loses a story.
 * What it does:
 *   1. The staff story list and Featured this week find all_ages and 13_plus together, because
 *      both are called Everyone.
 *   2. The Help page "Ratings and labels" gets the three names as a list. Its table showed as
 *      plain text, because Help pages draw no tables.
 *   3. The rules page about ratings gets the three names.
 *   4. The Help page "Getting started" calls the page by its name in the menu, Read.
 *   5. The offer lines "Join by 31 January" say the year.
 * What stays: a text that staff changed. Running the file twice adds nothing the second time.
 */

/* ---------- 1. Everyone in the staff lists ---------- */

/*
 * admin_search_stories: Staff › Stories, the same as before except the rating filter (S1-E3-15).
 * Inputs: the search words, the filters (null or false means "any") and the page, from 0.
 * Returns: the total, the page size and one page of stories, without any story text.
 * Errors: insufficient_privilege for anyone without the Stories area.
 * Who calls it: src/features/staff/api/staffStories.ts.
 */
create or replace function public.admin_search_stories(
  search_text text default '',
  story_status text default null,
  category_slug text default null,
  language_code text default null,
  wanted_rating public.story_rating default null,
  only_open_reports boolean default false,
  only_minor_writers boolean default false,
  readable_by text default null,
  page_number integer default 0
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  wanted text := lower(btrim(coalesce(search_text, '')));
  page_size constant integer := 50;
  result jsonb;
begin
  -- Step 1: owner, admin, moderator and support, in a staff session (architecture 1.8.3).
  if not public.staff_may('stories', 'view') then
    raise exception 'Only staff with the Stories area can list stories.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;

  -- Step 2: every matching story, filtered, counted and cut to one page.
  with matching as (
    select stories.*
    from public.stories
    left join public.categories on categories.id = stories.category_id
    where stories.deleted_at is null
      and public.admin_story_matches(stories, wanted)
      and (story_status is null or public.admin_story_status(stories) = story_status)
      and (admin_search_stories.category_slug is null or categories.slug = admin_search_stories.category_slug)
      and (admin_search_stories.language_code is null or stories.language_code = admin_search_stories.language_code)
      -- Everyone is two stored ratings, all_ages and 13_plus: asking for either finds both (S1-E3-15).
      and (wanted_rating is null or stories.rating = wanted_rating
           or (wanted_rating <= '13_plus' and stories.rating <= '13_plus'))
      and (not only_open_reports
           or (public.admin_story_report_counts(stories.id) ->> 'open')::integer > 0)
      and (not only_minor_writers or public.admin_story_owner_is_minor(stories.user_id))
      -- "Where it can be read": everyone, or one class only (S1-E8-11). App-only stories aren't
      -- built yet (S1-E3-08 is after March), so these are the two places today.
      and (admin_search_stories.readable_by is null
           or (admin_search_stories.readable_by = 'class') = stories.class_only)
  ),
  one_page as (
    select matching.* from matching
    order by matching.updated_at desc, matching.id
    limit page_size offset greatest(page_number, 0) * page_size
  )
  select jsonb_build_object(
    'total', (select count(*) from matching),
    'page_size', page_size,
    'stories', coalesce((select jsonb_agg(public.admin_story_row(one_page::public.stories)
                                          order by one_page.updated_at desc, one_page.id)
                         from one_page), '[]'::jsonb))
  into result;
  return result;
end;
$$;

/*
 * admin_featured_candidates: the stories staff may feature, the same as before except the rating
 * filter (S1-E3-15).
 * Inputs: the view, the category and rating filters (null means "any") and the page.
 * Returns: the totals, the current picks and one page of stories.
 * Errors: insufficient_privilege without the Featured area; invalid_parameter_value for an
 *   unknown view.
 * Who calls it: src/features/staff/api/featured.ts.
 */
create or replace function public.admin_featured_candidates(
  view text default 'all',
  category_slug text default null,
  rating public.story_rating default null,
  page_size integer default 200,
  page_offset integer default 0
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  promising_through double precision :=
    (public.setting_value('featured_promising_read_through'))::text::double precision;
  first_row integer := greatest(page_offset, 0);
  last_row integer := greatest(page_offset, 0) + least(greatest(page_size, 1), 500);
  answer jsonb;
begin
  -- Step 1: admins and the owner only, in a staff session.
  if not public.staff_may('featured', 'view') then
    raise exception 'Only admins can open Featured this week.' using errcode = 'insufficient_privilege';
  end if;
  if view not in ('all', 'rising', 'new_writers', 'promising') then
    raise exception 'Unknown view: %', view using errcode = 'invalid_parameter_value';
  end if;
  -- Step 2: the candidates once; the median of this week's reads across all of them; then the
  -- view and filters, numbered in the view's order (rising: biggest climb first; else by rank).
  with candidate_rows as materialized (
    select * from public.featured_candidate_rows()
  ),
  median as (
    select coalesce(percentile_cont(0.5) within group (order by candidate_rows.reads_7d), 0) as reads
    from candidate_rows
  ),
  chosen as (
    select candidate_rows.*,
      row_number() over (order by
        case when view = 'rising' then -coalesce(candidate_rows.rank_change, 0) end,
        candidate_rows.rank nulls last, candidate_rows.title) as sort_order,
      count(*) over () as matching_total
    from candidate_rows, median
    where (admin_featured_candidates.category_slug is null
           or candidate_rows.category_slug = admin_featured_candidates.category_slug)
      and (admin_featured_candidates.rating is null
           or candidate_rows.rating = admin_featured_candidates.rating
           -- Everyone is two stored ratings: asking for either finds both (S1-E3-15).
           or (admin_featured_candidates.rating <= '13_plus' and candidate_rows.rating <= '13_plus'))
      and (view <> 'rising' or coalesce(candidate_rows.rank_change, 0) > 0)
      and (view <> 'new_writers' or candidate_rows.is_new_writer)
      and (view <> 'promising'
           or (candidate_rows.read_through >= promising_through and candidate_rows.reads_7d < median.reads))
  )
  -- Step 3: one page, with the totals and the current picks so the screen can tick them.
  select jsonb_build_object(
    'total', coalesce((select max(chosen.matching_total) from chosen), 0),
    'median_reads_7d', (select median.reads from median),
    'featured_max', (public.setting_value('featured_max'))::text::integer,
    'picks', coalesce((select jsonb_agg(featured_picks.story_id order by featured_picks.position)
                       from public.featured_picks where featured_picks.removed_at is null), '[]'::jsonb),
    'stories', coalesce((select jsonb_agg(
        (to_jsonb(chosen) - 'story_id' - 'sort_order' - 'matching_total')
          || jsonb_build_object('id', chosen.story_id)
        order by chosen.sort_order)
      from chosen where chosen.sort_order > first_row and chosen.sort_order <= last_row), '[]'::jsonb))
  into answer;
  return answer;
end;
$$;

/* ---------- 2 to 4. The Help pages ---------- */

/*
 * pg_temp.help_words: the body one Help page should have.
 * Inputs: the page, its language and the body it has now. Returns: the new body, or the same one
 *   when staff changed the words this file looks for.
 */
create or replace function pg_temp.help_words(page_key text, page_language text, body text)
returns text
language sql
immutable
as $help$
  select case page_key || ' ' || page_language
    -- The whole page, only while its body is exactly the one from 23 December 2026.
    when 'how-to-ratings-and-labels en' then
      case when md5(body) = '90ef745d5df18ec34725a4363f90ced6' then $en$The rating says who a story is for. Nobody sees a story rated above their age.

## The three ratings

- **Everyone**: for anyone old enough to join, and fine for class. Can include mild violence and peril, some swearing, romance without sexual detail, sad or scary themes.
- **Young Adult**: for readers of 16 and over. Can include strong swearing, more intense violence, sex mentioned but not described, drugs and alcohol. It can also include self-harm handled with care, with a content note where needed.
- **Adult**: for readers of 18 and over. Can include explicit sex between adults, graphic violence and the Erotica genre, which always sets Adult.

Writers under 16 can pick only Everyone. Writers under 18 can pick Everyone or Young Adult.

## Choose the rating

1. When you start a story, or later in **Story settings**, find **Labels**.
2. Pick the **Rating**.
3. For Young Adult and Adult, tick every reason that applies, for example strong language or dark themes. Readers see the reasons before they start.

## The other labels

- **Fan fiction** and **Parody**, when the story builds on someone else's work.
- **Deals with abuse or coercion**: needs the Young Adult or Adult rating and a content note.
- **Content note**: a few words of your own about what's in the story.
- **Did you use AI?**: say whether and how AI helped.

If a moderator thinks a rating is wrong, they can change it and tell you why. They never change the words of the story.
$en$ else body end
    when 'how-to-ratings-and-labels ro' then
      case when md5(body) = '7e5c2345c6f007bd6b353da20b8cd384' then $ro$Clasificarea spune cui i se adresează povestea. Nimeni nu vede o poveste clasificată pentru o vârstă mai mare decât a lui.

## Cele trei clasificări

- **Pentru toți**: pentru oricine are vârsta de înscriere; potrivită pentru clasă. Poate include violență și pericol ușoare, câteva înjurături, romantism fără detalii sexuale, teme triste sau înfricoșătoare.
- **Young Adult**: pentru cititori de 16 ani și peste. Poate include înjurături tari, violență mai intensă, sex menționat, dar nedescris, droguri și alcool. Poate include și autovătămare tratată cu grijă, cu o notă despre conținut unde e nevoie.
- **Adulți**: pentru cititori de 18 ani și peste. Poate include sex explicit între adulți, violență explicită și genul Erotica, care setează mereu Adulți.

Scriitorii sub 16 ani pot alege doar Pentru toți. Scriitorii sub 18 ani pot alege Pentru toți sau Young Adult.

## Alege clasificarea

1. Când începi o poveste, sau mai târziu din **Setările poveștii**, găsește **Etichete**.
2. Alege **Clasificarea**.
3. Pentru Young Adult și Adulți, bifează fiecare motiv care se potrivește, de exemplu limbaj vulgar sau teme întunecate. Cititorii văd motivele înainte să înceapă.

## Celelalte etichete

- **Fan fiction** și **Parodie**, când povestea pornește de la opera altcuiva.
- **Vorbește despre abuz sau constrângere**: cere clasificarea Young Adult sau Adulți și o notă de conținut.
- **Notă de conținut**: câteva cuvinte proprii despre ce e în poveste.
- **Ai folosit AI?**: spune dacă și cum te-a ajutat AI.

Dacă un moderator crede că o clasificare nu e potrivită, o poate schimba și îți spune de ce. Nu schimbă niciodată cuvintele poveștii.
$ro$ else body end
    -- One phrase each on the other two pages.
    when 'rules-walkthrough-3-ratings en' then
      replace(body, 'All ages, 13+, 16+ or 18+', 'Everyone, Young Adult or Adult')
    when 'rules-walkthrough-3-ratings ro' then
      replace(body, 'Toate vârstele, 13+, 16+ sau 18+', 'Pentru toți, Young Adult sau Adulți')
    when 'getting-started en' then
      replace(body, 'in [Discover](/discover)', 'in [Read](/discover)')
    when 'getting-started ro' then
      replace(body, 'În [Descoperă](/discover)', 'În [Citește](/discover)')
    else body
  end;
$help$;

-- A new version from today for each live page whose words change; the earlier one stays in the
-- page's history, so staff can restore it.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
select live.content_kind, live.entry_key, live.market_code, live.language_code,
  jsonb_set(live.content, '{body}', to_jsonb(new_words.body)),
  'published', public.romania_today(), clock_timestamp()
from public.cms_live_versions('help_page') as live
cross join lateral (
  select pg_temp.help_words(live.entry_key, live.language_code, live.content ->> 'body') as body
) as new_words
where new_words.body <> live.content ->> 'body';

drop function pg_temp.help_words(text, text, text);

/* ---------- 5. The year in the offer lines ---------- */

-- The offer ends on 31 January 2027. Only lines that still hold the exact old words change.
update public.join_prompt_promotions as promotions
set words = replace(promotions.words, swaps.old_words, swaps.new_words)
from (values
  ('en', 'by 31 January:', 'by 31 January 2027:'),
  ('ro', 'pe 31 ianuarie:', 'pe 31 ianuarie 2027:')
) as swaps (language_code, old_words, new_words)
where promotions.language_code = swaps.language_code
  and strpos(promotions.words, swaps.old_words) > 0;
