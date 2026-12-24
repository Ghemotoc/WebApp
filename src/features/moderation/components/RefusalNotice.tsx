/**
 * RefusalNotice: why the database refused a change, with a link to "Reverse the decision" when the change
 * would undo a part of a decision about a suspected sexual image of a child (story S1-E10-29).
 *
 * Who shows it: AccountSanctions, ModeratedItemNotice and AppealsPage. The case is known only to staff
 * with the safeguarding permission; others read that another staff member handles it, without a link.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { Notice } from '@/components/ui/Notice';

import type { ModerationFailure } from '../api/moderationQueue';
import { reversalPathOf } from '../lib/reversalPath';

/** What the notice needs. */
export interface RefusalNoticeProps {
  /** Why it was refused; null shows nothing. */
  failure: ModerationFailure | null;
  /** The case to open, when the refusal names one. */
  caseId: string | null;
}

/**
 * Renders the notice.
 *
 * @param props - see RefusalNoticeProps
 * @returns the notice, or null without a refusal
 */
export function RefusalNotice({ failure, caseId }: RefusalNoticeProps) {
  const { t } = useTranslation('moderation');
  if (failure === null) return null;
  return (
    <Notice tone="error">
      {t(`failures.${failure}`)}
      {caseId !== null && (
        <>
          {' '}
          <Link to={reversalPathOf(caseId)} className="font-semibold text-link underline">
            {t('reversal.open')}
          </Link>
        </>
      )}
    </Notice>
  );
}
