/**
 * ChapterHistoryVersions: History's left column (NEWLOOK-7b, board D20): the eyebrow
 * "Versions", then "Now · Draft · 1,240 words" and each kept version ("Today, 14:12 ·
 * Autosave", "Yesterday, 21:40 · Published"), newest first, and "Kept for 90 days." under them.
 *
 * Each row is a button; the one being compared is filled in Revolver with white words (the
 * selected chip's colours) and carries aria-current, so the choice never shows as colour alone.
 * Who uses it: ChapterHistoryView. What it calls: versionMoment; the hook does the reading.
 */
import { Notice } from '@/components/ui/Notice';
import { cn } from '@/lib/utils';

import type { ChapterHistoryState } from '../hooks/useChapterHistory';
import { versionMoment } from '../lib/versionMoment';
import { useEditorTranslation } from '../registerEditorTranslations';

/** What the column needs. */
export interface ChapterHistoryVersionsProps {
  history: ChapterHistoryState;
  /** The words on screen now, for "Draft · 1,240 words". */
  wordCount: number;
}

/** One row: a button with its moment and its reason. */
function VersionRow(props: {
  title: string;
  line: string;
  isChosen: boolean;
  onChoose: () => void;
}) {
  return (
    <li>
      <button
        type="button"
        aria-current={props.isChosen ? 'true' : undefined}
        onClick={props.onChoose}
        className={cn(
          'flex w-full flex-col items-start rounded-field px-3 py-2 text-left',
          props.isChosen ? 'bg-chip-on text-chip-on-text' : 'text-ink-heading hover:bg-tint',
        )}
      >
        <span className="type-label font-semibold">{props.title}</span>
        <span className={cn('type-meta', props.isChosen ? 'text-chip-on-text' : 'text-ink-muted')}>
          {props.line}
        </span>
      </button>
    </li>
  );
}

/** The state line under the rows: loading, a failure or no versions yet. */
function ListState({ history }: { history: ChapterHistoryState }) {
  const { t } = useEditorTranslation();
  if (history.isLoading)
    return <p className="m-0 type-meta text-ink-muted">{t('history.loading')}</p>;
  if (history.hasFailed) return <Notice tone="error">{t('history.failed')}</Notice>;
  if (history.versions.length === 0) {
    return <p className="m-0 type-meta text-ink-muted">{t('history.empty')}</p>;
  }
  return null;
}

/**
 * Renders the column.
 *
 * @returns the versions list as a navigation landmark of its own
 */
export function ChapterHistoryVersions({ history, wordCount }: ChapterHistoryVersionsProps) {
  const { t, i18n } = useEditorTranslation();
  const words = t('paper.words', {
    count: wordCount,
    formatted: new Intl.NumberFormat(i18n.language).format(wordCount),
  });
  return (
    <nav aria-labelledby="history-versions-heading" className="flex min-w-0 flex-col gap-3">
      <h2 id="history-versions-heading" className="eyebrow m-0">
        {t('history.versionsHeading')}
      </h2>
      <ul className="m-0 flex list-none flex-col gap-1 p-0">
        <VersionRow
          title={t('history.now')}
          line={t('history.nowLine', { words })}
          isChosen={history.chosen === null && !history.isLoading}
          onChoose={() => history.choose('now')}
        />
        {history.versions.map((version) => (
          <VersionRow
            key={version.id}
            title={versionMoment(version.createdAt, i18n.language)}
            line={t(`history.reasons.${version.reason}`)}
            isChosen={history.chosen?.id === version.id}
            onChoose={() => history.choose(version.id)}
          />
        ))}
      </ul>
      <ListState history={history} />
      <p className="m-0 type-meta text-ink-muted">{t('history.kept')}</p>
    </nav>
  );
}
