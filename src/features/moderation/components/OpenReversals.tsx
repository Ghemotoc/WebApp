/**
 * OpenReversals: on Today, the reversed decisions about suspected sexual images of a child that wait for a
 * second person, and those the police still have to hear about (story S1-E10-29; GDPR art. 19).
 *
 * It names only the case. The database refuses staff without the safeguarding permission,
 * and then nothing shows.
 * Who shows it: StaffHomePage. What it calls: useOpenReversals. The links open the case at
 * "Reverse the decision" (AbuseImageReversal).
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { Notice } from '@/components/ui/Notice';

import { useOpenReversals } from '../hooks/useOpenReversals';
import { reversalPathOf } from '../lib/reversalPath';
import { registerModerationTranslations } from '../registerModerationTranslations';

/**
 * Renders one line for each reversal.
 *
 * @returns the lines, or null when nothing waits
 */
export function OpenReversals() {
  const { t, i18n } = useTranslation('moderation');
  registerModerationTranslations(i18n);
  const { reversals, failure } = useOpenReversals();
  // Today asks for every staff member; a refusal means that this one has no such permission.
  if (failure !== null && failure !== 'not_allowed') {
    return <Notice tone="error">{t('reversal.openFailed')}</Notice>;
  }
  if (reversals.length === 0) return null;
  return (
    <Notice tone="warning">
      <ul className="m-0 flex list-none flex-col gap-2 p-0">
        {reversals.map((reversal) => (
          <li key={reversal.caseId}>
            <Link
              to={reversalPathOf(reversal.caseId)}
              className="type-body font-semibold text-link underline"
            >
              {t(`reversal.today.${reversal.task}`, { reference: reversal.caseReference })}
            </Link>
          </li>
        ))}
      </ul>
    </Notice>
  );
}
