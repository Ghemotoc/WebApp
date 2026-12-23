/**
 * AbuseImageDoneNotice: what "Sexual image of a minor" did, once it is done (story S1-E10-18,
 * REPORT-1; Nora, SAFETY, 23 Dec 2026).
 *
 * A staff account can't be closed by this step, so for a staff uploader the notice says in the
 * warning tone that the account is still open and what to do. Otherwise it is closed, by this press
 * or before it.
 * Who shows it: CasePage and PicturesToCheckPage. What it calls: nothing.
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import type { AbuseImageOutcome } from '@/schemas/abuseImage';

/**
 * Renders the notice.
 *
 * @param props.outcome - what happened to the account, or null while the step isn't done
 * @returns the notice, or null before the step is done
 */
export function AbuseImageDoneNotice({ outcome }: { outcome: AbuseImageOutcome | null }) {
  const { t } = useTranslation('moderation');
  if (outcome === null) return null;
  if (outcome.uploaderIsStaff && !outcome.accountClosed)
    return <Notice tone="warning">{t('abuseStep.doneStaff')}</Notice>;
  return <Notice tone="success">{t('abuseStep.done')}</Notice>;
}
