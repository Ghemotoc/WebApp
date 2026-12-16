/**
 * StorySideColumn: the right-hand column of the story page's lower band (story S1-E3-05;
 * redrawn to board B01 in NEWLOOK-5a, kit `.srows aside.col-24`; design version V83, Robert,
 * 12 Dec 2026, 10:22 UTC).
 *
 * From 1200 px it is the third column, right of the labels and "Shared by the writer"; from
 * 1024 px to 1199 px it spreads under the other two as two columns of its own; narrower, it stacks
 * last. In the board's order: the writer's box (StoryWriterCard) and "About this edition" for a
 * member's story in several languages (TRANSLATE-1b). A classic's "About this edition" and "Why
 * some are missing" (MissingPartsBox, board B21) open the left column instead (StoryPage; Robert,
 * 16 Dec 2026, 20:16 UTC). The board's "First readers" box comes with its
 * database part (docs/board-fixes.md). Since V83 the advert is no longer here: one bigger advert
 * sits in the middle column (StoryMiddleColumn), and the right-hand column has none.
 * A public-domain classic has no writer's box: its author's lighter box (ClassicAuthorCard: the
 * name, "Died 1889" and "12 classics in the library", no bio or Follow; DESIGN, 16 Dec 2026,
 * 20:37 UTC, boards B09, B21 and B24) takes its place, and its translator stays in the hero and
 * its source and licence under the blurb (S1-E5-06, S1-E11-16, CLASSIC-CREDIT).
 * Report moved to the links under the numbers (StoryAtGlance), where board B01 puts it.
 * Who uses it: StoryPage.
 */
import { useTranslation } from 'react-i18next';

import type { StoryPageData } from '../api/storyPage';

import { ClassicAuthorCard } from './ClassicAuthorCard';
import { AboutEditionCard } from './StoryLanguageNote';
import { StoryWriterCard } from './StoryWriterCard';

/**
 * Renders the column.
 *
 * @returns the side column
 */
export function StorySideColumn({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  const classicAuthor = story.writer.classicAuthor;
  const isClassic = classicAuthor !== null;
  return (
    // From 1024 px to 1199 px the board spreads this column under the other two, as two columns
    // of its own (kit `.w1024 .srows>aside`).
    <aside
      aria-label={t('storyPage.sideColumnLabel')}
      className="grid min-w-0 grid-cols-[minmax(0,1fr)] content-start gap-6 empty:hidden min-[1024px]:col-span-2 min-[1024px]:grid-cols-2 min-[1200px]:col-span-1 min-[1200px]:grid-cols-1"
    >
      {/* Step 1: the writer's box, or for a classic its author's lighter box (no account, so no
          face, bio or Follow). */}
      {classicAuthor === null ? (
        <StoryWriterCard writer={story.writer} isOwner={story.isOwner} />
      ) : (
        <ClassicAuthorCard author={classicAuthor} />
      )}
      {/* Step 2: TRANSLATE-1b, only for a member's story in several languages; a classic shows
          it at the top of the left column instead (boards B09, B24). */}
      {!isClassic && <AboutEditionCard story={story} />}
    </aside>
  );
}
