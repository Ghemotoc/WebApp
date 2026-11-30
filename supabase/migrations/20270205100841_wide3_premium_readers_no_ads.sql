-- wide3_premium_readers_no_ads: premium readers see no ads anywhere (WIDE-3; Robert, 27 Nov 2026:
-- "no ads for premium readers, under-16s, class spaces or Erotica").
--
-- Story: WIDE-3 (the wide reader bundle, board B18-ReaderWide). The other three rules are already
-- live: class spaces in ads_are_barred() (Q70), under-16s and Erotica in network_ads_barred()
-- (AD-GATES). Premium doesn't exist yet: there are no paid plans until the company exists, so
-- is_premium_reader() is the one place that will answer it, and answers false for everyone now.
-- Who calls it: ads_are_barred(), which page_ads() (every slot on every page) and reader_rail_ad()
-- (the reader's rails, WIDE-2) ask first, so a premium reader gets no house ad, no booked banner
-- and no network ad. What it calls: auth.uid().

/**
 * is_premium_reader: true when the signed-in reader pays for premium (Reader or Reader and
 * Writer). Premium plans are not built yet, so it is false for everyone; the plans story replaces
 * the body and nothing else changes.
 * Inputs: none (the signed-in reader). Returns: false for now; always false when signed out.
 * Internal: ads_are_barred().
 */
create or replace function public.is_premium_reader()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  -- No paid plans yet: nobody is premium. A signed-out visitor never is.
  select auth.uid() is not null and false;
$$;
comment on function public.is_premium_reader() is
  'Internal: true when the signed-in reader has premium; false for everyone until paid plans exist (WIDE-3).';
revoke execute on function public.is_premium_reader() from public, anon, authenticated;

/**
 * ads_are_barred: true when the page must show no ad at all: a class space, a story shared only
 * with a class (S1-E12-01 criterion 4; Q70), or a premium reader anywhere (WIDE-3).
 * Inputs: context, the page's context as the screen sent it (space_slug, story_slug).
 * Returns: true when the page must show no ad. Internal: page_ads(), reader_rail_ad().
 */
create or replace function public.ads_are_barred(context jsonb)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_premium_reader()
      or exists (select 1 from public.spaces
                 where spaces.slug = context ->> 'space_slug' and spaces.kind = 'class')
      or exists (select 1 from public.stories
                 where stories.slug = context ->> 'story_slug' and stories.class_only);
$$;
comment on function public.ads_are_barred(jsonb) is
  'Internal: no ads in a class space, on a class-only story (S1-E12-01, Q70) or for a premium reader (WIDE-3).';
revoke execute on function public.ads_are_barred(jsonb) from public, anon, authenticated;
