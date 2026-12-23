/**
 * AbuseImageDoneNotice: what "Sexual image of a minor" did, once it is done (story S1-E10-18,
 * REPORT-1; Nora, SAFETY, 23 Dec 2026).
 *
 * A staff account can't be closed by this step, and a person without the right to close accounts
 * can't close any, so then the notice says in the warning tone that the account is still open and
 * what to do (S1-E10-28). Otherwise it is closed, by this press or before it. When the file couldn't be deleted, AbuseImageFileKept says so first (S1-E10-27).
 * Who shows it: CasePage and PicturesToCheckPage. What it shows: Notice or
 * AbuseImageFileKept.
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import type { AbuseImageOutcome } from '@/schemas/abuseImage';

import { AbuseImageFileKept } from './AbuseImageFileKept';

/** The account after the step: closed, or still open and why. */
export type AccountAfterStep = 'closed' | 'openStaff' | 'openNoRight';

/** The done text for each. */
const doneTexts = {
  closed: 'abuseStep.done',
  openStaff: 'abuseStep.doneStaff',
  openNoRight: 'abuseStep.doneOpen',
} as const;

/**
 * Reads what happened to the account.
 *
 * @param outcome - the server's answer
 * @returns whether it is closed, or why it is still open
 */
function accountAfter(outcome: AbuseImageOutcome): AccountAfterStep {
  if (outcome.accountClosed) return 'closed';
  return outcome.uploaderIsStaff ? 'openStaff' : 'openNoRight';
}

/**
 * Renders the notice.
 *
 * @param props.outcome - what happened to the account and the file, or null while the step isn't done
 * @returns the notice, or null before the step is done
 */
export function AbuseImageDoneNotice({ outcome }: { outcome: AbuseImageOutcome | null }) {
  const { t } = useTranslation('moderation');
  if (outcome === null) return null;
  const account = accountAfter(outcome);
  const done = (
    <Notice tone={account === 'closed' ? 'success' : 'warning'}>{t(doneTexts[account])}</Notice>
  );
  const file = outcome.undeletedFile;
  if (file === null) return done;
  // The key starts the retry afresh when the next picture's file couldn't be deleted either.
  return (
    <AbuseImageFileKept key={file.path} file={file} account={account}>
      {done}
    </AbuseImageFileKept>
  );
}
