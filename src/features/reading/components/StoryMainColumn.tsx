/**
 * StoryMainColumn: the left, wide column under the story page's band: the story itself (S1-E20-13,
 * board R8-StoryPage of the design review; approved by Robert, 31 Dec 2026).
 *
 * Top to bottom: the chapters (StoryChapters), what the writer shares from the Story Atlas
 * (StoryWorldLinks, S1-E17-33) or, for a classic, the languages it can be read in
 * (ClassicEditions), Ranked and Tags side by side from 600 px (a classic's tags are in its box of facts),
 * the lists the story belongs to (StoryMoreLinks, MORELINKS-1), and the page's one advert, centered
 * in a 360 px box. While ads are paused (the `ads_paused` flag, ADS-PAUSE) the slot draws nothing.
 * Each part draws nothing when it has nothing to say, so the column closes up.
 * Who uses it: StoryPage. What it calls: the parts named above.
 */
import { RankBadges } from '@/features/tags/components/RankBadges';

import type { StoryPageData } from '../api/storyPage';

import { ClassicEditions } from './ClassicEditions';
import { StoryAdSlot } from './StoryAdSlot';
import { StoryChapters } from './StoryChapters';
import { StoryMoreLinks } from './StoryMoreLinks';
import { StoryTagChips } from './StoryTagChips';
import { StoryWorldLinks } from './StoryWorldLinks';

/**
 * Renders the column.
 *
 * @param props.story - the story the page shows
 * @returns the column
 */
export function StoryMainColumn({ story }: { story: StoryPageData }) {
  const isClassic = story.writer.classicAuthor !== null;
  return (
    <div className="flex min-w-0 flex-col gap-12">
      <StoryChapters story={story} />
      {isClassic ? (
        <ClassicEditions editions={story.editions} />
      ) : (
        <StoryWorldLinks story={story} />
      )}
      {/* Two halves when both are there; one alone takes the whole width. */}
      <div className="flex flex-col gap-12 empty:hidden min-[600px]:flex-row min-[600px]:*:flex-1">
        <RankBadges slug={story.slug} />
        {!isClassic && <StoryTagChips tags={story.tags} prompt={story.writingPrompt ?? null} />}
      </div>
      <StoryMoreLinks storySlug={story.slug} />
      <StoryAdSlot story={story} className="mx-auto w-full max-w-[360px]" />
    </div>
  );
}
