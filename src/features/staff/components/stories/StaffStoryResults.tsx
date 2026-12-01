/**
 * StaffStoryResults: the Staff › Stories list (bundle ADMIN-2, part a; story S1-E11-07; board
 * AdminStories 8.10): each story's title and writer, the owner's short user ID with a Copy button,
 * category, language, status, who can read it, rating, chapters, last update and reports, and an
 * Open link. A table on wide screens and label-row cards on phones (CLAUDE.md rule 21: nothing
 * scrolls sideways at 390 px). No bulk actions (S1-E11-07).
 * Opening a row (S1-E11-45): a click on the row or its title, or Enter on the title, opens the
 * story in the side panel and marks the row; Ctrl or Cmd and a click on the title still opens the
 * story's own page in a new tab, because the title is a real link to it.
 *
 * Who shows it: StaffStoriesPage. What it reads: the rows from useStaffStories. Never a year of
 * birth, an email or a chapter's words (criterion 3).
 */
import type { MouseEvent, ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { InfoPill } from '@/components/ui/InfoPill';
import { LabelRows } from '@/components/ui/LabelRows';

import type { StaffStoryRow } from '../../api/staffStories';
import { recordRowId } from '../../hooks/useOpenRecord';
import { useStaffStoryWords } from '../../hooks/useStaffStoryWords';
import { ShortUserId } from '../users/ShortUserId';
import { languageAttributes } from '@/lib/text-direction';

/** What the results need to open a row in the side panel. */
interface RowOpening {
  /** The story open in the side panel, or null. */
  openId: string | null;
  /** Opens a story in the side panel. */
  onOpen: (storyId: string) => void;
}

/**
 * Says whether a click asks for a new tab or window (Ctrl, Cmd, Shift or the middle button), which
 * the browser should handle as an ordinary link.
 *
 * @param event - the click
 * @returns true when the click is not a plain left click
 */
function wantsNewTab(event: MouseEvent): boolean {
  return event.button !== 0 || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey;
}

/**
 * The story cell: the title as a link to the story's staff page (a plain click opens the side
 * panel instead), then "@username", "under 18" and the account's status when it isn't active.
 *
 * @returns the cell's content
 */
function StoryCell({
  story,
  onOpen,
  titleId,
}: {
  story: StaffStoryRow;
  onOpen: RowOpening['onOpen'];
  titleId?: string;
}) {
  const { t } = useTranslation('staff');
  const writer = story.ownerHandle === null ? t('shell.noHandle') : `@${story.ownerHandle}`;

  /** A plain click opens the side panel; a new-tab click goes on to the full page. */
  function handleClick(event: MouseEvent<HTMLAnchorElement>) {
    if (wantsNewTab(event)) return;
    event.preventDefault();
    event.stopPropagation();
    onOpen(story.id);
  }

  return (
    <span className="flex flex-col gap-1">
      <Link
        id={titleId}
        to={`/staff/stories/${story.id}`}
        onClick={handleClick}
        className="font-semibold text-link underline"
      >
        {story.title}
      </Link>
      <span className="type-body text-ink-muted">
        {writer}
        {story.ownerIsMinor && <> · {t('stories.under18')}</>}
        {story.ownerStatus !== 'active' && <> · {t(`users.statuses.${story.ownerStatus}`)}</>}
      </span>
    </span>
  );
}

/**
 * The reports cell: "1 open" as a gold pill, or 0, and the closed ones under it.
 *
 * @returns the cell's content
 */
function ReportsCell({ story }: { story: StaffStoryRow }) {
  const { t } = useTranslation('staff');
  return (
    <span className="flex flex-col items-start gap-1">
      {story.openReports > 0 ? (
        <InfoPill tone="gold">{t('stories.openCount', { count: story.openReports })}</InfoPill>
      ) : (
        <span>0</span>
      )}
      {story.closedReports > 0 && (
        <span className="type-body text-ink-muted">
          {t('stories.closedCount', { count: story.closedReports })}
        </span>
      )}
    </span>
  );
}

/**
 * The cells after the story, in column order, with their headings.
 *
 * @returns cellsOf(story) and the headings
 */
function useColumns() {
  const { t } = useTranslation('staff');
  const words = useStaffStoryWords();
  const headings = [
    t('stories.columns.owner'),
    t('stories.columns.category'),
    t('stories.columns.language'),
    t('stories.columns.status'),
    t('stories.columns.readBy'),
    t('stories.columns.rating'),
    t('stories.columns.chapters'),
    t('stories.columns.updated'),
    t('stories.columns.reports'),
  ];
  const cellsOf = (story: StaffStoryRow): ReactNode[] => [
    <ShortUserId key="owner" userId={story.ownerUserId} />,
    words.category(story.categorySlug),
    <span key="language" {...languageAttributes(story.languageCode)}>
      {words.language(story.languageCode)}
    </span>,
    <InfoPill key="status" tone={words.statusTone(story.status)}>
      {words.status(story.status)}
    </InfoPill>,
    words.audience(story.readableBy),
    <InfoPill key="rating" tone="plum">
      {words.rating(story.rating)}
    </InfoPill>,
    String(story.chapterCount),
    words.date(story.updatedAt),
    <ReportsCell key="reports" story={story} />,
  ];
  return { headings, cellsOf };
}

/**
 * The wide-screen table.
 *
 * @returns the table
 */
function StoriesTable({ stories, openId, onOpen }: { stories: StaffStoryRow[] } & RowOpening) {
  const { t } = useTranslation('staff');
  const { headings, cellsOf } = useColumns();
  return (
    <table className="hidden w-full border-collapse type-body xl:table">
      <caption className="sr-only">{t('stories.resultsHeading')}</caption>
      <thead>
        <tr className="border-b border-border text-left text-ink-muted">
          {[t('stories.columns.story'), ...headings].map((heading) => (
            <th key={heading} scope="col" className="py-2 pr-4 font-semibold">
              {heading}
            </th>
          ))}
        </tr>
      </thead>
      <tbody>
        {stories.map((story) => (
          // A click anywhere on the row opens it; the title link is the keyboard's way in.
          <tr
            key={story.id}
            aria-current={story.id === openId ? 'true' : undefined}
            onClick={() => onOpen(story.id)}
            className={`cursor-pointer border-b border-border align-top ${story.id === openId ? 'bg-surface' : ''}`}
          >
            <td className="max-w-[220px] py-3 pr-4">
              <StoryCell story={story} onOpen={onOpen} titleId={recordRowId('story', story.id)} />
            </td>
            {cellsOf(story).map((cell, index) => (
              <td key={headings[index]} className="py-3 pr-4">
                {cell}
              </td>
            ))}
          </tr>
        ))}
      </tbody>
    </table>
  );
}

/**
 * Renders the results.
 *
 * @param props.stories - the stories on this page
 * @param props.openId - the story open in the side panel, marked in the list
 * @param props.onOpen - opens a story in the side panel
 * @returns the table and the phone cards
 */
export function StaffStoryResults({
  stories,
  openId,
  onOpen,
}: { stories: StaffStoryRow[] } & RowOpening) {
  const { headings, cellsOf } = useColumns();
  return (
    <>
      <StoriesTable stories={stories} openId={openId} onOpen={onOpen} />
      <ul className="m-0 flex list-none flex-col gap-4 p-0 xl:hidden">
        {stories.map((story) => (
          <li
            key={story.id}
            aria-current={story.id === openId ? 'true' : undefined}
            className="rounded-card border border-border bg-surface p-4"
          >
            <StoryCell story={story} onOpen={onOpen} />
            <LabelRows
              rows={cellsOf(story).map((cell, index) => ({
                label: headings[index] ?? '',
                value: cell,
              }))}
            />
          </li>
        ))}
      </ul>
    </>
  );
}
