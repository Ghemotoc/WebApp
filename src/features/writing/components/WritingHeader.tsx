/**
 * WritingHeader: the top of Writing as board D01 draws it (NEWLOOK-7a; user story 5.1).
 *
 * "Writing" in display type, the lead line under it ("Four stories. Chapter 4 of Under the Lift is
 * waiting, and 3 readers with it.", lib/writingLead.ts), then a row of buttons at the left:
 * "Continue chapter 4" (the page's one main button, the latest draft's editor), "New story" and
 * "Story Atlas" (quiet, each with its line icon), then the small links to the prompts and the
 * Writers' hub (WriteIdeaLinks, S1-E21-01). With no draft the row starts at New story.
 * While the stories load, or signed out, the header shows the title alone. Board D04's empty page
 * brings its own top (WriteEmptyState), so the header isn't drawn there.
 * Who uses it: YourWritingPage. What it calls: useReadersWaiting (readers_waiting(), only once a
 * draft is known) and writingLead.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { useReadersWaiting } from '@/features/hub/hooks/useReadersWaiting';

import type { DashboardChapter } from '../api/dashboard';
import { latestDraftOf } from '../lib/dashboardChapters';
import { writingLead } from '../lib/writingLead';
import { useYourWritingTranslation } from '../registerYourWritingTranslations';

import { WriteIdeaLinks } from './WriteIdeaLinks';

/** What the header needs. */
export interface WritingHeaderProps {
  /** False while the stories load or when signed out: only the title shows. */
  showsDetails: boolean;
  /** The live stories, counted in the lead. */
  storyCount: number;
  /** Every chapter of every story, from the dashboard; the latest draft is picked from them. */
  chapters: DashboardChapter[];
  /** Story titles by slug, to name the draft's story. */
  storyTitles: Map<string, string>;
}

/**
 * The three buttons.
 *
 * @param props.draft - the latest draft chapter, or undefined when none is in draft
 * @returns the row
 */
function HeaderButtons({ draft }: { draft: DashboardChapter | undefined }) {
  const { t } = useYourWritingTranslation();
  return (
    <div className="mt-1 flex flex-wrap items-center gap-3">
      {draft !== undefined && (
        <Link
          to={`/write/s/${draft.storySlug}/c/${draft.chapterCode}`}
          className={buttonClassName({ variant: 'primary' })}
        >
          {t('storyCard.continueChapter', { number: draft.position })}
        </Link>
      )}
      <Link to="/write/new" className={buttonClassName({ variant: 'secondary' })}>
        <ActionIcon name="plus" />
        {t('yourWriting:newStory')}
      </Link>
      <Link to="/plan" className={buttonClassName({ variant: 'secondary' })}>
        <ActionIcon name="map" />
        {t('storyCard.atlas')}
      </Link>
    </div>
  );
}

/**
 * Renders the header.
 *
 * @returns the header
 */
export function WritingHeader({
  showsDetails,
  storyCount,
  chapters,
  storyTitles,
}: WritingHeaderProps) {
  const { t } = useYourWritingTranslation();
  const draft = showsDetails ? latestDraftOf(chapters) : undefined;
  // The readers waiting are read only once there is a draft to name (null skips the call).
  const readers = useReadersWaiting(draft?.storySlug ?? null);
  const waiting =
    draft === undefined
      ? null
      : { number: draft.position, storyTitle: storyTitles.get(draft.storySlug) ?? '' };
  const lead = showsDetails ? writingLead(t, storyCount, waiting, readers) : '';
  return (
    <header className="flex flex-col items-start gap-3">
      <h1 id="write-heading" className="m-0 type-display text-ink-heading">
        {t('yourWriting:heading')}
      </h1>
      {lead !== '' && <p className="m-0 type-lead text-ink">{lead}</p>}
      {showsDetails && <HeaderButtons draft={draft} />}
      {showsDetails && <WriteIdeaLinks />}
    </header>
  );
}
