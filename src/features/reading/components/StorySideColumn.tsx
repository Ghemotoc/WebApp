/**
 * StorySideColumn: the third column of the row under the story's columns (story S1-E3-05;
 * redrawn to board B01 in NEWLOOK-5a, kit `.srows aside.col-24`).
 *
 * From 1024 px it sits right of Tags and Labels; narrower, it moves under them. In the board's
 * order: the writer's box (StoryWriterCard), "About this edition" for a story in several languages
 * (TRANSLATE-1b), "Why some are missing" for a classic we only partly have (MissingPartsBox,
 * board B21), then the 300 by 250 advert (S1-E12-01; none on a class-only story, Q70). The
 * board's "First readers" box comes with its database part (docs/board-fixes.md).
 * A public-domain classic shows its real author, the translator, the source edition and its
 * licence instead of the writer (S1-E5-06, S1-E11-16; ClassicCredit, CLASSIC-CREDIT).
 * Report moved to the links under the numbers (StoryAtGlance), where board B01 puts it.
 * Who uses it: StoryPage.
 */
import { historicalYear } from '@/lib/historicalYear';
import { useTranslation } from 'react-i18next';

import type { ClassicAuthor, StoryPageData } from '../api/storyPage';

import { ClassicCredit } from './ClassicCredit';
import { MissingPartsBox } from './MissingPartsBox';
import { StoryAdSlot } from './StoryAdSlot';
import { AboutEditionCard } from './StoryLanguageNote';
import { StoryWriterCard } from './StoryWriterCard';

/**
 * The card for a public-domain classic: the real author and the year they died, with no Follow
 * and no profile, because the author has no account (S1-E5-06, 25 Oct 2026), and the credit lines
 * (ClassicCredit, CLASSIC-CREDIT).
 *
 * @returns the card
 */
function ClassicAuthorCard({ author }: { author: ClassicAuthor }) {
  const { t } = useTranslation('reading');
  return (
    <section aria-labelledby="story-author-heading" className="flex flex-col gap-2">
      <p className="m-0 type-meta leading-[18px] text-ink-muted">{t('storyPage.authorEyebrow')}</p>
      <h2 id="story-author-heading" className="m-0 type-subheading text-ink-heading">
        {author.name}
      </h2>
      <p className="m-0 type-body leading-normal text-ink-muted">
        {t('storyPage.classicAuthorNote', { year: historicalYear(author.diedYear, t) })}
      </p>
      {/* CLASSIC-CREDIT: the translator, the source and its licence, both linked. */}
      <ClassicCredit author={author} />
    </section>
  );
}

/**
 * Renders the column.
 *
 * @returns the side column
 */
export function StorySideColumn({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  return (
    // From 1024 px to 1199 px the board spreads this column under the other two, as two columns
    // of its own (kit `.w1024 .srows>aside`).
    <aside
      aria-label={t('storyPage.sideColumnLabel')}
      className="grid content-start gap-6 min-[1024px]:col-span-2 min-[1024px]:grid-cols-2 min-[1200px]:col-span-1 min-[1200px]:grid-cols-1"
    >
      {story.writer.classicAuthor === null ? (
        <StoryWriterCard writer={story.writer} isOwner={story.isOwner} />
      ) : (
        <ClassicAuthorCard author={story.writer.classicAuthor} />
      )}
      {/* TRANSLATE-1b: only for a story in several languages. */}
      <AboutEditionCard story={story} />
      {/* B21: why a classic collection lists parts that aren't in the library. */}
      <MissingPartsBox story={story} />
      <StoryAdSlot story={story} />
    </aside>
  );
}
