/**
 * StoryAdSlot: the story page's one advert (story S1-E12-01). Since design version V83 (board B01;
 * Robert, 12 Dec 2026, 10:22 UTC) it sits in the middle column of the lower band, 40 px under
 * "Shared by the writer", centred in a 360 px box for a 336 by 280 advert; the old 300 by 250 box
 * in the right-hand column is gone.
 *
 * The slot is chosen from the story's category and language only, never from the reader
 * (CLAUDE.md rule 7); the server leaves it out on a class-only story (Q70).
 * While ads are paused (`ads_paused`) PageAdSlot draws nothing, exactly as on every other page.
 * Who uses it: StoryMiddleColumn. What it calls: PageAdSlot (pick_banner()).
 */
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';

/**
 * The page's one ad slot, chosen from the story's category and language only (S1-E12-01); the
 * server leaves it out on a class-only story (Q70).
 *
 * @param props.story - the story the page shows
 * @param props.className - where the slot sits in its column (margins, width), drawn only when
 *   there is an ad to show
 * @returns the slot, or nothing
 */
export function StoryAdSlot({
  story,
  className = '',
}: {
  story: { slug: string; categorySlug: string; languageCode: string };
  className?: string;
}) {
  return (
    <PageAdSlot
      pageKey="story"
      position={1}
      className={className}
      context={{
        storySlug: story.slug,
        category: story.categorySlug,
        language: story.languageCode,
      }}
    />
  );
}
