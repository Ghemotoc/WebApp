/**
 * CaseList: "Cases", the list the filters leave (story S1-E10-03a; board 8.2's "Open cases").
 *
 * Who shows it: ModerationQueuePage. What it shows: one CaseRow per case, most urgent first (the
 * database orders them), and a plain note while loading or when nothing matches.
 */
import { useTranslation } from 'react-i18next';

import type { QueueCase } from '../api/moderationQueue';
import { queueCaseListId } from '../hooks/useQueueClaim';

import { CaseRow } from './CaseRow';

/** What the list needs. */
interface CaseListProps {
  cases: QueueCase[];
  isLoading: boolean;
  /** The case open in the side panel, if any (board S02). */
  openId: string | null;
  onOpen: (caseId: string) => void;
}

/**
 * Renders the list.
 *
 * @returns the section with its heading, the count line and the rows
 */
export function CaseList({ cases, isLoading, openId, onOpen }: CaseListProps) {
  const { t } = useTranslation('moderation');
  return (
    <section aria-labelledby="cases-heading" className="flex flex-col gap-4">
      <div className="flex flex-wrap items-baseline justify-between gap-2">
        <h2 id="cases-heading" className="m-0 type-h2 text-ink-heading">
          {t('queue.listHeading')}
        </h2>
        <p className="m-0 type-body text-ink-muted">{t('queue.grouped')}</p>
      </div>
      {isLoading && <p className="m-0 text-ink-muted">{t('queue.loading')}</p>}
      {!isLoading && cases.length === 0 && <p className="m-0 text-ink-muted">{t('queue.none')}</p>}
      {!isLoading && cases.length > 0 && (
        <p className="m-0 type-body text-ink-muted">
          {t('queue.showing', { count: cases.length })}
        </p>
      )}
      {/* The queue keys (S1-E11-46) move through the case links inside this table. Board S02
          (NEWLOOK-14): one bordered box, the column names on the Isabelline fill; under 768 px
          the names hide and each row's cells stack, so nothing scrolls sideways. */}
      {cases.length > 0 && (
        <div className="overflow-hidden rounded-card border border-border bg-paper">
          <table id={queueCaseListId} className="w-full border-collapse max-md:block">
            <thead className="border-b border-border bg-surface max-md:sr-only">
              <tr>
                {(['case', 'what', 'deadline', 'claimed'] as const).map((column) => (
                  <th
                    key={column}
                    scope="col"
                    className="px-4 py-3 text-left type-meta font-semibold whitespace-nowrap text-ink-muted"
                  >
                    {t(`queue.columns.${column}`)}
                  </th>
                ))}
              </tr>
            </thead>
            <tbody className="max-md:block">
              {cases.map((theCase) => (
                <CaseRow
                  key={theCase.id}
                  theCase={theCase}
                  isOpen={theCase.id === openId}
                  onOpen={onOpen}
                />
              ))}
            </tbody>
          </table>
        </div>
      )}
    </section>
  );
}
