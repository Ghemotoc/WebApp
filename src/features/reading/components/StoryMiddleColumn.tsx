/**
 * StoryMiddleColumn: the middle column of the story page's lower band (design version V83, board
 * B01 day and night, kit `.srows .col-48`; Robert, 12 Dec 2026, 10:22 UTC).
 *
 * What it shows: "Shared by the writer", the boxes for the parts of the Story Atlas the writer
 * shares (StoryWorldLinks), and nothing else; then, 40 px below, the page's one advert, centred
 * in a 360 px box (kit `.ad-box.large`: a 336 by 280 advert with 12 px around it). A classic has
 * no writer and no Story Atlas, so its middle column holds "About this edition" (the source and
 * edition box, board B09) in the Atlas's place, then the same advert.
 * While ads are paused (the `ads_paused` flag, ADS-PAUSE) the slot draws nothing at all, as every
 * slot does, so the column ends with the Atlas.
 * Who uses it: StoryPage's StoryLowerRow. What it calls: StoryWorldLinks (get_public_story_plan()),
 * AboutEditionCard and StoryAdSlot (pick_banner() through PageAdSlot).
 */
import type { StoryPageData } from '../api/storyPage';

import { StoryAdSlot } from './StoryAdSlot';
import { AboutEditionCard } from './StoryLanguageNote';
import { StoryWorldLinks } from './StoryWorldLinks';

/**
 * Renders the column.
 *
 * @param props.story - the story the page shows
 * @returns the column: the Atlas (or a classic's edition box) and the advert
 */
export function StoryMiddleColumn({ story }: { story: StoryPageData }) {
  const isClassic = story.writer.classicAuthor !== null;
  return (
    <div className="flex min-w-0 flex-col">
      {/* Step 1: a member's story shows what its writer shares from the Story Atlas
          (S1-E17-33); a classic has no Atlas, so it shows its edition box instead (V83). */}
      {isClassic ? <AboutEditionCard story={story} /> : <StoryWorldLinks storySlug={story.slug} />}
      {/* Step 2: the one advert, 40 px under the Atlas and centred in a 360 px box (V83, kit
          `.ad-box.large`). It replaces the old 300 by 250 box of the right-hand column. */}
      <StoryAdSlot story={story} className="mx-auto mt-10 w-full max-w-[360px]" />
    </div>
  );
}
