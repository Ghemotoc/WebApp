/**
 * StorySideColumn: the right column under the story page's band: people and labels (S1-E3-05;
 * S1-E20-13, board R8-StoryPage of the design review; approved by Robert, 31 Dec 2026).
 *
 * A member's story: who wrote it (StoryWriterCard), then the facts (StoryLabels). A public-domain
 * classic: the facts first, with the source, the license and the tags in the same box, then its
 * author's lighter box (ClassicAuthorCard), because a classic's author has no account and readers
 * come for the work. Last, "Why some are missing" for a collection that we only partly have
 * (MissingPartsBox, board B21).
 * Who uses it: StoryPage. What it calls: the parts named above.
 */
import { useTranslation } from 'react-i18next';

import type { StoryPageData } from '../api/storyPage';

import { ClassicAuthorCard } from './ClassicAuthorCard';
import { MissingPartsBox } from './MissingPartsBox';
import { StoryLabels } from './StoryLabels';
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
      className="grid min-w-0 grid-cols-[minmax(0,1fr)] content-start gap-6"
    >
      {classicAuthor === null ? (
        <>
          <StoryWriterCard writer={story.writer} isOwner={story.isOwner} />
          <StoryLabels story={story} />
        </>
      ) : (
        <>
          <StoryLabels story={story} />
          <ClassicAuthorCard author={classicAuthor} />
          <MissingPartsBox story={story} />
        </>
      )}
    </aside>
  );
}
