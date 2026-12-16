/*
 * Migration: "Keeping a writing habit" links Anthony Trollope's name to his "An Autobiography"
 * (story GUIDES-9b). The book was loaded as a classic on 16 Dec 2026, approved by Robert so the
 * guide can link to it; chapter XV is where he describes writing 250 words every quarter of an hour.
 *
 * Why it looks the story up: the classic's address ends in six random characters the database chose
 * when it was loaded, so the link can't be written here by hand. The migration finds the published
 * classic by its title and its author, and publishes a new version of the guide with only the
 * words "Anthony Trollope" in step 2 turned into a link to it (/s/<address>, a story address
 * cms_link_problems() accepts). Nothing else in the guide changes.
 * Where the book isn't loaded (a fresh local or CI database), or the live guide already links it,
 * or staff changed those words, it does nothing, so it is safe to run twice.
 */
with trollope_book as (
  -- Step 1: the published, not deleted classic "An Autobiography" by Anthony Trollope.
  select stories.slug
  from public.stories as stories
  join public.classic_authors as authors on authors.id = stories.classic_author_id
  where stories.title = 'An Autobiography'
    and authors.name ilike '%Trollope%'
    and stories.deleted_at is null
    and stories.first_published_at is not null
  order by stories.first_published_at
  limit 1
),
live_guide as (
  -- Step 2: the live English guide, only while its step 2 still has the plain name.
  select live.*
  from public.cms_live_versions('guide') as live
  where live.entry_key = 'keeping-a-writing-habit'
    and live.language_code = 'en'
    and live.content -> 'steps' -> 1 ->> 'body' like 'Ten minutes, or 150 words, is enough. Anthony Trollope wrote%'
)
-- Step 3: a new published version with the name linked; clock_timestamp() so it sorts after
-- GUIDES-9's version when every migration runs in one session.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
select live_guide.content_kind, live_guide.entry_key, live_guide.market_code, live_guide.language_code,
  jsonb_set(live_guide.content, '{steps,1,body}', to_jsonb(replace(
    live_guide.content -> 'steps' -> 1 ->> 'body',
    'Anthony Trollope wrote',
    '[Anthony Trollope](/s/' || trollope_book.slug || ') wrote'))),
  'published', public.romania_today(), clock_timestamp()
from live_guide
cross join trollope_book;
