/**
 * StaffStoryPanel: one story in the Stories list's side panel (story S1-E11-45, "Lists open a row
 * on the side"; board AdminStories 8.10).
 *
 * The summary staff need to decide whether to open the story: the writer, the owner's short user
 * ID, status, rating, who can read it, chapters, last update and reports, and "Open full page",
 * where every change is made with its reason (S1-E11-08). Never a year of birth, an email or a
 * chapter's words (S1-E11-07, criterion 3).
 * Who shows it: StaffStoriesPage, beside the list, when a row is open. What it calls:
 * StaffRowPanel, LabelRows and useStaffStoryWords.
 */
import { useTranslation } from 'react-i18next';

import { LabelRows } from '@/components/ui/LabelRows';
import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';

import type { StaffStoryRow } from '../../api/staffStories';
import { useStaffStoryWords } from '../../hooks/useStaffStoryWords';
import { StaffRowPanel } from '../list/StaffRowPanel';
import { ShortUserId } from '../users/ShortUserId';

/** What the panel needs. */
interface StaffStoryPanelProps {
  story: StaffStoryRow;
  onClose: () => void;
}

/**
 * The label rows of the summary.
 *
 * @param story - the open story
 * @returns the rows, in the list's column order
 */
function useSummaryRows(story: StaffStoryRow) {
  const { t } = useTranslation('staff');
  const words = useStaffStoryWords();
  const writer = story.ownerHandle === null ? t('shell.noHandle') : `@${story.ownerHandle}`;
  const reports = t('stories.openCount', { count: story.openReports });
  return [
    { label: t('stories.columns.story'), value: writer },
    { label: t('stories.columns.owner'), value: <ShortUserId userId={story.ownerUserId} /> },
    { label: t('stories.columns.category'), value: words.category(story.categorySlug) },
    { label: t('stories.columns.language'), value: words.language(story.languageCode) },
    { label: t('stories.columns.readBy'), value: words.audience(story.readableBy) },
    { label: t('stories.columns.rating'), value: words.rating(story.rating) },
    { label: t('stories.columns.chapters'), value: String(story.chapterCount) },
    { label: t('stories.columns.updated'), value: words.date(story.updatedAt) },
    { label: t('stories.columns.reports'), value: reports },
  ];
}

/**
 * Renders the panel.
 *
 * @returns the side panel with the story's summary
 */
export function StaffStoryPanel({ story, onClose }: StaffStoryPanelProps) {
  const { t } = useTranslation('staff');
  const words = useStaffStoryWords();
  const rows = useSummaryRows(story);
  // The state first, as every record's meta line does (MetaLine, CALM-2).
  const facts: MetaFact[] = [{ text: words.status(story.status), kind: 'state' }];
  if (story.ownerIsMinor) facts.push({ text: t('stories.under18') });
  return (
    <StaffRowPanel
      title={story.title}
      fullPageHref={`/staff/stories/${story.id}`}
      onClose={onClose}
    >
      <MetaLine facts={facts} />
      <LabelRows rows={rows} />
    </StaffRowPanel>
  );
}
