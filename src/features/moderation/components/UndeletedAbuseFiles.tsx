/**
 * UndeletedAbuseFiles: says that a suspected abuse image's file is not deleted yet, with "Try again",
 * until the file is gone (story S1-E10-28; Nora, SAFETY, 23 Dec 2026).
 *
 * It names only the case, never the picture, the file or a person. A picture reviewer without the
 * safeguarding permission sees the case's number without a link, and can still delete the file.
 * Who shows it: StaffHomePage (every case) and CasePage (its own case). What it calls:
 * useUndeletedAbuseFiles. It shows nothing to other staff, or while no file is waiting.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';

import type { UndeletedAbuseFile } from '../api/abuseImage';
import { useUndeletedAbuseFiles } from '../hooks/useUndeletedAbuseFiles';
import { registerModerationTranslations } from '../registerModerationTranslations';

/** What one row needs. */
interface FileRowProps {
  file: UndeletedAbuseFile;
  /** False on the case page, which already names its case. */
  hasCaseName: boolean;
  state: ReturnType<typeof useUndeletedAbuseFiles>;
}

/**
 * The case's number, as a link for those who may open it.
 *
 * @param props.file - the record
 * @returns the link or the plain words
 */
function CaseName({ file }: { file: UndeletedAbuseFile }) {
  const { t } = useTranslation('moderation');
  const words = t('undeletedFiles.case', { reference: file.caseReference });
  if (!file.mayOpenCase) return <span className="type-body text-ink">{words}</span>;
  return (
    <Link
      to={`/staff/moderation/cases/${file.caseId}`}
      className="type-body font-semibold text-link underline"
    >
      {words}
    </Link>
  );
}

/**
 * One file: its case, "Try again" and why the last try failed.
 *
 * @param props - see FileRowProps
 * @returns the row
 */
function FileRow({ file, hasCaseName, state }: FileRowProps) {
  const { t } = useTranslation('moderation');
  return (
    <li className="flex flex-col items-start gap-3">
      <div className="flex flex-wrap items-center gap-4">
        {hasCaseName && <CaseName file={file} />}
        <Button
          variant="secondary"
          aria-label={t('undeletedFiles.tryAgainFor', { reference: file.caseReference })}
          isLoading={state.retryingId === file.evidenceId}
          onClick={() => state.retry(file.evidenceId)}
        >
          {t('abuseStep.tryAgain')}
        </Button>
      </div>
      {state.failure !== null && state.failedId === file.evidenceId && (
        <Notice tone="error">{t(`failures.${state.failure}`)}</Notice>
      )}
    </li>
  );
}

/**
 * Renders the warning and its rows.
 *
 * @param props.caseId - one case, or null for every one
 * @returns the warning, "The file is deleted." after the last one, or null
 */
export function UndeletedAbuseFiles({ caseId }: { caseId: string | null }) {
  const { t, i18n } = useTranslation('moderation');
  registerModerationTranslations(i18n);
  const state = useUndeletedAbuseFiles(caseId);
  const { files, hasDeleted } = state;
  if (files.length === 0) {
    return hasDeleted ? <Notice tone="success">{t('undeletedFiles.deleted')}</Notice> : null;
  }
  return (
    <div className="flex flex-col gap-3">
      <Notice tone="warning">{t('undeletedFiles.waiting', { count: files.length })}</Notice>
      <ul className="m-0 flex list-none flex-col gap-3 p-0">
        {files.map((file) => (
          <FileRow key={file.evidenceId} file={file} hasCaseName={caseId === null} state={state} />
        ))}
      </ul>
    </div>
  );
}
