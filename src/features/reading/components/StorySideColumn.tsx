/**
 * StorySideColumn: the right-hand column of the story page's lower band (story S1-E3-05;
 * redrawn to board B01 in NEWLOOK-5a, kit `.srows aside.col-24`; design version V83, Robert,
 * 12 Dec 2026, 10:22 UTC).
 *
 * From 1200 px it is the third column, right of the labels and "Shared by the writer"; from
 * 1024 px to 1199 px it spreads under the other two as two columns of its own; narrower, it stacks
 * last. In the board's order: the writer's box (StoryWriterCard), "About this edition" for a
 * member's story in several languages (TRANSLATE-1b), and "Why some are missing" for a classic we
 * only partly have (MissingPartsBox, board B21). The board's "First readers" box comes with its
 * database part (docs/board-fixes.md). Since V83 the advert is no longer here: one bigger advert
 * sits in the middle column (StoryMiddleColumn), and the right-hand column has none.
 * A public-domain classic has no writer's box (board B21): its author and translator are in the
 * hero, its source and licence under the blurb (S1-E5-06, S1-E11-16, CLASSIC-CREDIT), and its
 * "About this edition" in the middle column, where the Story Atlas would be (V83, board B09).
 * Report moved to the links under the numbers (StoryAtGlance), where board B01 puts it.
 * Who uses it: StoryPage.
 */
import { useTranslation } from 'react-i18next';

import type { StoryPageData } from '../api/storyPage';

import { MissingPartsBox } from './MissingPartsBox';
import { AboutEditionCard } from './StoryLanguageNote';
import { StoryWriterCard } from './StoryWriterCard';

/**
 * Renders the column.
 *
 * @returns the side column
 */
export function StorySideColumn({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  const isClassic = story.writer.classicAuthor !== null;
  return (
    // From 1024 px to 1199 px the board spreads this column under the other two, as two columns
    // of its own (kit `.w1024 .srows>aside`). A classic with nothing to show here hides it.
    <aside
      aria-label={t('storyPage.sideColumnLabel')}
      className="grid min-w-0 grid-cols-[minmax(0,1fr)] content-start gap-6 empty:hidden min-[1024px]:col-span-2 min-[1024px]:grid-cols-2 min-[1200px]:col-span-1 min-[1200px]:grid-cols-1"
    >
      {/* Step 1: the writer's box. A classic's author has no account: board B21 has no author
          box, and the author's name and translator sit in the hero (StoryHero), the source under
          the blurb (ClassicCredit). */}
      {!isClassic && <StoryWriterCard writer={story.writer} isOwner={story.isOwner} />}
      {/* Step 2: TRANSLATE-1b, only for a member's story in several languages; a classic shows
          it in the middle column instead (V83). */}
      {!isClassic && <AboutEditionCard story={story} />}
      {/* Step 3: B21, why a classic collection lists parts that aren't in the library. */}
      <MissingPartsBox story={story} />
    </aside>
  );
}
