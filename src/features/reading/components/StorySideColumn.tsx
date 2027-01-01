/**
 * StorySideColumn: the right column under the story page's band: people and labels (S1-E3-05;
 * S1-E20-13, board R8-StoryPage of the design review; approved by Robert, 31 Dec 2026).
 *
 * First who wrote it: the writer's box (StoryWriterCard), or for a public-domain classic its
 * author's lighter box (ClassicAuthorCard: the name, "Died 1889" and "12 classics"; DESIGN, 16 Dec
 * 2026, boards B09, B21 and B24), because a classic's author has no account. Then what the work is:
 * the labels with the content note (StoryLabels), "About this edition" for a story in several
 * languages (TRANSLATE-1b), and for a classic where its text comes from (ClassicCredit, S1-E11-16)
 * and "Why some are missing" (MissingPartsBox, board B21).
 * Who uses it: StoryPage. What it calls: the parts named above.
 */
import { useTranslation } from 'react-i18next';

import type { StoryPageData } from '../api/storyPage';

import { ClassicAuthorCard } from './ClassicAuthorCard';
import { ClassicCredit } from './ClassicCredit';
import { MissingPartsBox } from './MissingPartsBox';
import { StoryLabels } from './StoryLabels';
import { AboutEditionCard } from './StoryLanguageNote';
import { StoryWriterCard } from './StoryWriterCard';

/**
 * Renders the column.
 *
 * @param props.story - the story the page shows
 * @returns the side column
 */
export function StorySideColumn({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  const { classicAuthor } = story.writer;
  return (
    <aside
      aria-label={t('storyPage.sideColumnLabel')}
      className="grid min-w-0 grid-cols-[minmax(0,1fr)] content-start gap-10"
    >
      {classicAuthor === null ? (
        <StoryWriterCard writer={story.writer} isOwner={story.isOwner} />
      ) : (
        <ClassicAuthorCard author={classicAuthor} />
      )}
      <div className="grid min-w-0 content-start gap-4">
        <StoryLabels story={story} />
        {classicAuthor !== null && <ClassicCredit author={classicAuthor} />}
      </div>
      <AboutEditionCard story={story} />
      {classicAuthor !== null && <MissingPartsBox story={story} />}
    </aside>
  );
}
