/**
 * GuideEntryList: the guides, areas or authors one tab of Staff › Guides lists, with Edit, and a
 * button to start a new one (story GUIDES-4; staff board S10).
 *
 * Each row says where the entry stands: live or a draft, waiting for review, approved or sent
 * back, and in Due for review the day it was due.
 * Who shows it: GuidesStaffPage. What it calls: nothing; Edit and New tell the page.
 */
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { formatCalendarDate } from '@/lib/local-time';
import type { GuideContentKind } from '@/schemas/guides';

import {
  newestContentOf,
  reviewDayOf,
  titleOfContent,
  type GuideEditorEntry,
  type GuideEditorTab,
} from '../../lib/guideEditorLists';

/** What the list needs. */
interface GuideEntryListProps {
  tab: GuideEditorTab;
  entries: GuideEditorEntry[];
  onEdit: (entry: GuideEditorEntry) => void;
  onNew: (kind: GuideContentKind) => void;
}

/** The kind each tab starts with New. */
const newKindOfTab: Record<GuideEditorTab, GuideContentKind> = {
  drafts: 'guide',
  waiting: 'guide',
  published: 'guide',
  due: 'guide',
  areas: 'guide_area',
  authors: 'guide_author',
};

/**
 * The words saying where an entry stands.
 *
 * @returns for example "Draft · Waiting for review"
 */
function useStateWords() {
  const { t, i18n } = useTranslation('guidesAdmin');
  return (entry: GuideEditorEntry, tab: GuideEditorTab) => {
    const words: string[] = [];
    if (entry.versions.live !== null) words.push(t('row.live'));
    if (entry.versions.draft !== null) words.push(t('row.draft'));
    if (entry.review !== null) words.push(t(`row.${entry.review.state}`));
    const reviewDay = reviewDayOf(entry);
    if (tab === 'due' && reviewDay !== null) {
      words.push(t('row.reviewBy', { date: formatCalendarDate(reviewDay, i18n.language) }));
    }
    return words.join(' · ');
  };
}

/**
 * Renders the list.
 *
 * @returns the button and the rows
 */
export function GuideEntryList({ tab, entries, onEdit, onNew }: GuideEntryListProps) {
  const { t } = useTranslation('guidesAdmin');
  const stateWordsOf = useStateWords();
  const newKind = newKindOfTab[tab];
  return (
    <div className="flex flex-col gap-4">
      <div>
        <Button onClick={() => onNew(newKind)}>{t(`new.${newKind}`)}</Button>
      </div>
      {entries.length === 0 && <p className="m-0 text-ink-muted">{t(`empty.${tab}`)}</p>}
      <ul className="m-0 flex list-none flex-col p-0">
        {entries.map((entry) => {
          const title = titleOfContent(newestContentOf(entry)) || t('row.untitled');
          return (
            <li
              key={`${entry.kind}-${entry.entryKey}`}
              className="flex flex-wrap items-center justify-between gap-3 border-b border-hairline py-3"
            >
              <span className="min-w-0 flex-1">
                <span className="block break-words font-semibold text-ink">{title}</span>
                <span className="block type-body text-ink-muted">
                  /{entry.entryKey} · {stateWordsOf(entry, tab)}
                </span>
              </span>
              <Button
                variant="secondary"
                aria-label={t('row.editLabel', { title })}
                onClick={() => onEdit(entry)}
              >
                {t('row.edit')}
              </Button>
            </li>
          );
        })}
      </ul>
    </div>
  );
}
