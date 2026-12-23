/**
 * AbuseImageDoneNotice: what "Sexual image of a minor" did, once it is done (story S1-E10-18,
 * REPORT-1; Nora, SAFETY, 23 Dec 2026).
 *
 * A staff account can't be closed by this step, so for a staff uploader the notice says in the
 * warning tone that the account is still open and what to do. Otherwise it is closed, by this press
 * or before it. When the file couldn't be deleted, AbuseImageFileKept says so first (S1-E10-27).
 * Who shows it: CasePage and PicturesToCheckPage. What it shows: Notice or
 * AbuseImageFileKept.
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import type { AbuseImageOutcome } from '@/schemas/abuseImage';

import { AbuseImageFileKept } from './AbuseImageFileKept';

/**
 * Renders the notice.
 *
 * @param props.outcome - what happened to the account and the file, or null while the step isn't done
 * @returns the notice, or null before the step is done
 */
export function AbuseImageDoneNotice({ outcome }: { outcome: AbuseImageOutcome | null }) {
  const { t } = useTranslation('moderation');
  if (outcome === null) return null;
  const isStaffAccountOpen = outcome.uploaderIsStaff && !outcome.accountClosed;
  const done = isStaffAccountOpen ? (
    <Notice tone="warning">{t('abuseStep.doneStaff')}</Notice>
  ) : (
    <Notice tone="success">{t('abuseStep.done')}</Notice>
  );
  const file = outcome.undeletedFile;
  if (file === null) return done;
  // The key starts the retry afresh when the next picture's file couldn't be deleted either.
  return (
    <AbuseImageFileKept key={file.path} file={file} isStaffAccountOpen={isStaffAccountOpen}>
      {done}
    </AbuseImageFileKept>
  );
}
