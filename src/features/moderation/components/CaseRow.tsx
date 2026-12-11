/**
 * CaseRow: one case on the queue (story S1-E10-03a; board 8.2's table: case, what was reported,
 * signals, account, deadline).
 *
 * One card per case at every width (a six-column table doesn't fit a phone, and cards read well
 * everywhere): the reference is the link to the case page, then what was reported, the signals,
 * the account by username and age group (never the year of birth, architecture 1.8.3) and the
 * deadline. A decided case shows its decision instead of a countdown. A claimed case says who
 * has it (S1-E10-03b). The reference link carries the queue keys' row mark, so J, K, C and N
 * find it (S1-E11-46).
 * Who shows it: CaseList.
 */
import type { TFunction } from 'i18next';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { queueRowMark } from '@/features/staff/hooks/useQueueKeys';

import type { QueueCase } from '../api/moderationQueue';

import { CaseSignals } from './CaseSignals';
import { DeadlineLabel } from './DeadlineLabel';

/**
 * What was reported: the reason (or the source for an order or a picture) and the item.
 *
 * @param theCase - the case
 * @param t - the moderation translator
 * @returns the heading words
 */
function reasonText(theCase: QueueCase, t: TFunction<'moderation'>): string {
  if (theCase.source !== 'report') return t(`sources.${theCase.source}`);
  return theCase.topReason === null ? t('reasons.none') : t(`reasons.${theCase.topReason}`);
}

/** A table cell: 12 px by 16 px; under 768 px the cells stack (board S02, NEWLOOK-14). */
const cellClasses = 'px-4 py-3 align-top max-md:block max-md:py-1';

/**
 * Who holds the case, in a few words: "You", the moderator's username or "Not claimed".
 *
 * @param theCase - the case
 * @param t - the moderation translations
 * @returns the words for the Claimed cell
 */
function claimedText(theCase: QueueCase, t: TFunction<'moderation'>): string {
  if (theCase.claimedByMe) return t('claims.cellMine');
  if (theCase.claimedByHandle === null) return t('claims.cellNone');
  return `@${theCase.claimedByHandle}`;
}

/**
 * Renders the row (board S02's table row): the case code and its tier, what was reported with
 * the signals and the account, the deadline, and who holds it.
 *
 * @param props.theCase - the case
 * @returns a table row
 */
export function CaseRow({ theCase }: { theCase: QueueCase }) {
  const { t } = useTranslation('moderation');
  const account =
    theCase.reportedHandle === null
      ? t('case.noHandle')
      : t('case.reportedAccount', {
          handle: theCase.reportedHandle,
          ageBand: t(`ageBands.${theCase.reportedAgeBand}`),
        });
  return (
    <tr className="border-b border-border last:border-b-0 max-md:block max-md:py-2">
      {/* Step 1: the code opens the case; the tier says how long the team has. */}
      <td className={`${cellClasses} whitespace-nowrap`}>
        <Link
          to={`/staff/moderation/cases/${theCase.id}`}
          {...queueRowMark(theCase.id)}
          aria-label={t('queue.open', { reference: theCase.reference })}
          className="type-label font-semibold text-ink-heading underline decoration-border underline-offset-4"
        >
          {theCase.reference}
        </Link>
        <span className="mt-1 block type-meta text-ink-muted">{t(`tiers.${theCase.tier}`)}</span>
      </td>
      {/* Step 2: what was reported, its signals, the account and any decision. */}
      <td className={cellClasses}>
        <span className="block type-label font-semibold text-ink-heading">
          {reasonText(theCase, t)}
        </span>
        <span className="mt-1 block type-meta text-ink-muted">
          {theCase.itemSummary} · {account}
        </span>
        <div className="mt-2">
          <CaseSignals theCase={theCase} />
        </div>
        {theCase.decision !== null && (
          <span className="mt-1 block type-meta text-ink-muted">
            {t('queue.columns.decision')}: {t(`actions.${theCase.decision}`)}
          </span>
        )}
      </td>
      <td className={`${cellClasses} whitespace-nowrap`}>
        <DeadlineLabel theCase={theCase} />
      </td>
      <td className={`${cellClasses} type-body whitespace-nowrap text-ink`}>
        {claimedText(theCase, t)}
      </td>
    </tr>
  );
}
