/**
 * QueueCasePanel: the side panel of the Report queue (board S02-StaffQueue, NEWLOOK-14): a click
 * on a case's row shows its summary beside the table, so a moderator can read what it is before
 * opening the case page.
 *
 * It holds the tier and deadline, then the reported item, the account, how many reports, the
 * reporter (only "under 18" or not: never an age or a year, architecture 1.8.3) and who holds the
 * case, then the link to the full case page. Deciding happens only on the case page.
 * Who shows it: ModerationQueuePage, beside CaseList. What it calls: StaffRowPanel for the frame,
 * claimedText and reasonText from CaseRow for the shared wording.
 */
import type { TFunction } from 'i18next';
import { useTranslation } from 'react-i18next';

import { LabelRows } from '@/components/ui/LabelRows';
import { StaffRowPanel } from '@/features/staff/components/list/StaffRowPanel';

import type { QueueCase } from '../api/moderationQueue';

import { claimedText, reasonText } from './caseWords';
import { DeadlineLabel } from './DeadlineLabel';

/** What the panel needs. */
interface QueueCasePanelProps {
  theCase: QueueCase;
  onClose: () => void;
}

/**
 * Who reported it, in a few words: the source for an order or a picture check, otherwise only
 * whether a reporter is under 18 (the queue never shows a reporter's age, architecture 1.8.3).
 *
 * @param theCase - the case
 * @param t - the moderation translator
 * @returns the Reporter value
 */
function reporterText(theCase: QueueCase, t: TFunction<'moderation'>): string {
  if (theCase.source !== 'report') return t(`sources.${theCase.source}`);
  return theCase.reporterUnder18 ? t('panel.reporterUnder18') : t('panel.reporterNotUnder18');
}

/**
 * Renders the panel.
 *
 * @param props.theCase - the open case
 * @param props.onClose - closes the panel (Close or Escape)
 * @returns the side panel
 */
export function QueueCasePanel({ theCase, onClose }: QueueCasePanelProps) {
  const { t } = useTranslation('moderation');
  // Step 1: the panel's title is the case code and what was reported, as on the board.
  const title = `${theCase.reference} · ${reasonText(theCase, t)}`;
  const account =
    theCase.reportedHandle === null ? t('case.noHandle') : `@${theCase.reportedHandle}`;
  return (
    <StaffRowPanel
      title={title}
      fullPageHref={`/staff/moderation/cases/${theCase.id}`}
      onClose={onClose}
    >
      {/* Step 2: the tier and the time left (or the decision), in one meta line. */}
      <p className="m-0 flex flex-wrap items-center gap-x-2 type-meta text-ink-muted">
        <span>{t(`tiers.${theCase.tier}`)} ·</span>
        <DeadlineLabel theCase={theCase} />
      </p>
      {/* Step 3: the facts a moderator reads before opening the case. */}
      <LabelRows
        rows={[
          { label: t('panel.reportedItem'), value: theCase.itemSummary },
          { label: t('panel.account'), value: account },
          {
            label: t('panel.reports'),
            value: t('panel.reportCount', { count: theCase.reportCount }),
          },
          { label: t('panel.reporter'), value: reporterText(theCase, t) },
          { label: t('panel.claimedBy'), value: claimedText(theCase, t) },
        ]}
      />
    </StaffRowPanel>
  );
}
