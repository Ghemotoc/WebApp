/**
 * MailThreadRows: a member's moderator mail threads as rows in one box (story S1-E10-11; user
 * stories bundle 10 and NEWLOOK-12b, board J22, kit `.setcard` with `.setrow`; it replaces the
 * glass table of bundle G8c).
 *
 * Each row: the subject, one meta line under it with the state in bold, the reference, the
 * decision it is about (when there is one) and the last update, then a quiet Open named with the
 * subject, so a screen reader tells the rows apart. Rows have a fine line between them (DoD label
 * rows).
 * Who shows it: MyMailPage. What it calls: MetaLine, dayAndTime, buttonClassName.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';
import { dayAndTime } from '@/lib/dayAndTime';

import type { MailThreadSummary } from '../api/moderatorMail';
import { useMailTranslation } from '../registerMailTranslations';

/**
 * The facts in a thread's meta line.
 *
 * @returns the facts, the state first
 */
function useThreadFacts(thread: MailThreadSummary): MetaFact[] {
  const { t, i18n } = useMailTranslation();
  const facts: MetaFact[] = [
    { text: t(`statuses.${thread.status}`), kind: 'state' },
    { text: thread.reference },
  ];
  // Only a thread about a decision names it.
  if (thread.statementReference !== null) {
    facts.push({ text: t('list.linkedTo', { decision: thread.statementReference }) });
  }
  facts.push({ text: dayAndTime(thread.lastMessageAt, i18n.language) });
  return facts;
}

/**
 * One thread.
 *
 * @returns a list item
 */
function ThreadRow({ thread }: { thread: MailThreadSummary }) {
  const { t } = useMailTranslation();
  const facts = useThreadFacts(thread);
  return (
    <li className="flex flex-wrap items-center gap-x-6 gap-y-2 border-t border-hairline py-4">
      <div className="flex min-w-0 flex-[999_1_240px] flex-col gap-1">
        <p className="m-0 font-semibold break-words text-ink-heading">{thread.subject}</p>
        <MetaLine facts={facts} />
      </div>
      <Link
        to={`/moderator-mail/${thread.reference}`}
        aria-label={t('list.openThread', { subject: thread.subject })}
        className={buttonClassName({ variant: 'secondary' })}
      >
        {t('list.open')}
      </Link>
    </li>
  );
}

/**
 * Renders the box of rows.
 *
 * @param props.threads - the person's threads, latest first
 * @returns the box with the list
 */
export function MailThreadRows({ threads }: { threads: MailThreadSummary[] }) {
  const { t } = useMailTranslation();
  return (
    <ul
      aria-label={t('list.title')}
      className="m-0 flex min-w-0 list-none flex-col rounded-card bg-surface px-6 py-2 [&>li:first-child]:border-t-0"
    >
      {threads.map((thread) => (
        <ThreadRow key={thread.reference} thread={thread} />
      ))}
    </ul>
  );
}
