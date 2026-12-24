/**
 * NotPublishedYet: "Not published yet" on Writing (story S1-E3-07; board D01's second `.lbox`,
 * NEWLOOK-7a; user story 5.1).
 *
 * The box (1 px line, 16 px corners, 24 px inside) with the heading in Literata 20/26, then one
 * word row per waiting chapter (kit .words: a line above and below each, 56 px at least): "Under
 * the Lift · chapter 4" in semibold, a meta line with the state in bold and its details ("Draft ·
 * saved just now · 1,240 words", "Scheduled · Friday 11 December 2026, 18:00"), and "Edit" or
 * "Reschedule" as a text link at the right. Newest first, at most four.
 * Who uses it: WriterDashboardTop. Its rows come from writer_dashboard() (the chapters list).
 */
import type { TFunction } from 'i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';
import { timeAgo } from '@/features/comments/lib/timeAgo';
import { formatLocalDateTime } from '@/lib/local-time';

import type { DashboardChapter } from '../api/dashboard';
import { waitingChapters } from '../lib/dashboardChapters';
import { useManageChaptersTranslation } from '../registerManageChaptersTranslations';
import { useYourWritingTranslation } from '../registerYourWritingTranslations';

/** What one waiting chapter's row needs. */
interface WaitingRowProps {
  chapter: DashboardChapter;
  storyTitle: string;
}

/**
 * The meta line's facts: the state in bold, then when it was saved and its words, or when it
 * publishes on the writer's own clock.
 *
 * @param chapter - the waiting chapter
 * @param isScheduled - whether it has a publishing time
 * @param t - the writing translations
 * @param language - the interface language
 * @returns the facts
 */
function rowFacts(
  chapter: DashboardChapter,
  isScheduled: boolean,
  t: TFunction<'writing'>,
  language: string,
): MetaFact[] {
  const state: MetaFact = {
    text: t(`manageChapters:state.${isScheduled ? 'scheduled' : 'draft'}`),
    kind: 'state',
  };
  // Step 1: a scheduled chapter says when it goes out.
  if (isScheduled) {
    return [state, { text: formatLocalDateTime(new Date(chapter.scheduledFor ?? ''), language) }];
  }
  // Step 2: a draft says when it was saved, then its words (board D01).
  const savedAt = chapter.draftSavedAt ?? new Date().toISOString();
  return [
    state,
    {
      text: t('yourWriting:dashboard.notPublished.savedWhen', { when: timeAgo(savedAt, language) }),
    },
    { text: t('manageChapters:meta.words', { count: chapter.wordCount }) },
  ];
}

/**
 * One waiting chapter: the story and chapter, the meta line, and the text link to the editor.
 *
 * @param props - the chapter and its story's title
 * @returns the list item
 */
function WaitingRow({ chapter, storyTitle }: WaitingRowProps) {
  useYourWritingTranslation();
  const { t, i18n } = useManageChaptersTranslation();
  const isScheduled = chapter.status === 'scheduled' && chapter.scheduledFor !== null;
  const title = t('yourWriting:dashboard.notPublished.rowTitle', {
    story: storyTitle,
    number: chapter.position,
  });
  const action = t(
    isScheduled
      ? 'yourWriting:dashboard.notPublished.reschedule'
      : 'yourWriting:dashboard.notPublished.edit',
  );
  return (
    <li className="flex min-h-14 items-center gap-3 border-b border-border px-1 py-3">
      <span className="flex min-w-0 flex-1 flex-col">
        <span className="type-label font-semibold break-words text-ink-heading">{title}</span>
        <MetaLine facts={rowFacts(chapter, isScheduled, t, i18n.language)} />
      </span>
      <Link
        to={`/write/s/${chapter.storySlug}/c/${chapter.chapterCode}`}
        aria-label={`${action}: ${title}`}
        className={buttonClassName({ variant: 'text' }, 'shrink-0')}
      >
        {action}
      </Link>
    </li>
  );
}

/** What the box needs. */
export interface NotPublishedYetProps {
  chapters: DashboardChapter[];
  /** Story titles by slug, for each row's first words. */
  storyTitles: Map<string, string>;
}

/**
 * Renders the box.
 *
 * @param props.chapters - every chapter of every story
 * @param props.storyTitles - story titles by slug
 * @returns the section
 */
export function NotPublishedYet({ chapters, storyTitles }: NotPublishedYetProps) {
  useYourWritingTranslation();
  const { t } = useManageChaptersTranslation();
  const waiting = waitingChapters(chapters);
  return (
    <section
      aria-labelledby="dashboard-waiting-heading"
      className="flex min-w-0 flex-col gap-3 rounded-card border border-border p-5 sm:p-6"
    >
      <h2 id="dashboard-waiting-heading" className="m-0 type-subheading text-ink-heading">
        {t('yourWriting:dashboard.notPublished.heading')}
      </h2>
      {waiting.length === 0 ? (
        <p className="m-0 type-body text-ink-muted">
          {t('yourWriting:dashboard.notPublished.empty')}
        </p>
      ) : (
        <ul className="m-0 list-none border-t border-border p-0">
          {waiting.map((chapter) => (
            <WaitingRow
              key={chapter.chapterCode}
              chapter={chapter}
              storyTitle={storyTitles.get(chapter.storySlug) ?? ''}
            />
          ))}
        </ul>
      )}
    </section>
  );
}
