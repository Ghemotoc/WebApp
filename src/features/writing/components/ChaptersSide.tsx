/**
 * ChaptersSide: the side column of a story's Chapters page, as board D03 of the website new look
 * draws it (NEWLOOK-7a; user story 5.3).
 *
 * Two boxes, top to bottom: the sky box "3 readers waiting" with "They get a ping the moment
 * chapter 4 goes up." (only while a draft is the next chapter and at least 5 readers finished the
 * last one out: my_story_readers_waiting() sends null under 5, the "fewer than 5" rule of S1-E3-07),
 * and the lined box "The plan" with a link into the story's Story Atlas.
 * Not built yet (board-fixes, NEWLOOK-7a): the board quotes the newest reader comment in the sky
 * box ("corbu · why oranges?") and counts the plan's characters, places and scenes; both wait for
 * the Write bundle's database part, so the boxes show the words without them until then.
 * Who uses it: ManageChaptersPage. What it calls: useReadersWaiting (hub) and atlasEntryAddress.
 */
import { Link } from 'react-router';

import { atlasEntryAddress } from '@/features/atlas/lib/atlasSections';
import { useReadersWaiting } from '@/features/hub/hooks/useReadersWaiting';

import { useManageChaptersTranslation } from '../registerManageChaptersTranslations';

/** What the column needs. */
export interface ChaptersSideProps {
  slug: string;
  /** The first draft's number in the reading order, or null when no chapter is in draft. */
  draftNumber: number | null;
}

/**
 * The sky box: how many readers wait for the draft, once there are 5 or more.
 *
 * @param props.slug - the story
 * @param props.draftNumber - the draft they wait for
 * @returns the box, or nothing
 */
function ReadersWaitingBox({ slug, draftNumber }: { slug: string; draftNumber: number }) {
  const { t } = useManageChaptersTranslation();
  const waiting = useReadersWaiting(slug);
  // Only a real count of 5 or more shows; anything else leaves the box out.
  if (waiting.kind !== 'count' || waiting.count === 0) return null;
  return (
    <section className="flex flex-col gap-2 rounded-card bg-card-sky p-5 text-on-card">
      <h2 className="m-0 eyebrow-type text-on-card">
        {t('manageChapters:side.waiting', { count: waiting.count })}
      </h2>
      <p className="m-0 type-body text-on-card">
        {t('manageChapters:side.ping', { number: draftNumber })}
      </p>
    </section>
  );
}

/**
 * Renders the column.
 *
 * @returns the aside
 */
export function ChaptersSide({ slug, draftNumber }: ChaptersSideProps) {
  const { t } = useManageChaptersTranslation();
  return (
    <aside aria-label={t('manageChapters:side.label')} className="flex flex-col gap-5">
      {draftNumber !== null && <ReadersWaitingBox slug={slug} draftNumber={draftNumber} />}
      <section
        aria-labelledby="chapters-plan-heading"
        className="flex flex-col gap-3 rounded-card border border-hairline bg-page p-6"
      >
        <h2 id="chapters-plan-heading" className="m-0 type-subheading text-ink-heading">
          {t('manageChapters:side.planHeading')}
        </h2>
        <p className="m-0 type-body text-ink">{t('manageChapters:side.planText')}</p>
        <Link to={atlasEntryAddress(slug)} className="w-fit text-link underline">
          {t('manageChapters:openPlan')}
        </Link>
      </section>
    </aside>
  );
}
