/**
 * AbuseImageFileKept: says that a suspected abuse image is hidden and recorded but its file is not
 * deleted yet, with "Try again" (story S1-E10-27; Nora, SAFETY, 23 Dec 2026).
 *
 * Who shows it: AbuseImageDoneNotice. What it calls: useAbuseImageFileRetry, which deletes only the
 * file. Once the file is gone it shows the usual notice instead. After a reload, Today and the case page
 * still say it (UndeletedAbuseFiles, S1-E10-28).
 */
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import type { AbuseImageFile } from '@/schemas/abuseImage';

import { useAbuseImageFileRetry } from '../hooks/useAbuseImageFileRetry';

import type { AccountAfterStep } from './AbuseImageDoneNotice';

/** The warning for each. */
const keptTexts = {
  closed: 'abuseStep.fileKept',
  openStaff: 'abuseStep.fileKeptStaff',
  openNoRight: 'abuseStep.fileKeptOpen',
} as const;

/** What the notice needs. */
interface AbuseImageFileKeptProps {
  /** The file that is still there. */
  file: AbuseImageFile;
  /** What happened to the account, which the words say too. */
  account: AccountAfterStep;
  /** The usual notice, shown once the file is gone. */
  children: ReactNode;
}

/**
 * Renders the warning and its button.
 *
 * @param props - see AbuseImageFileKeptProps
 * @returns the warning, or the usual notice once the file is gone
 */
export function AbuseImageFileKept({ file, account, children }: AbuseImageFileKeptProps) {
  const { t } = useTranslation('moderation');
  const { retry, isRetrying, isGone, failure } = useAbuseImageFileRetry(file);
  if (isGone) return children;
  return (
    <div className="flex flex-col items-start gap-3">
      <Notice tone="warning">{t(keptTexts[account])}</Notice>
      {failure !== null && <Notice tone="error">{t(`failures.${failure}`)}</Notice>}
      <Button variant="secondary" isLoading={isRetrying} onClick={retry}>
        {t('abuseStep.tryAgain')}
      </Button>
    </div>
  );
}
