/**
 * ManualCheckProofPanel: the proof of age a manual age check holds (DIDIT-1b; board S12, "Proof of
 * age"): who sent it, each file with "Open full size (logged)", the latest deletion day, and the
 * line that deciding deletes the file.
 *
 * Who shows it: ManualAgeCheckCard, when the check holds a proof or the proof ran out.
 * What it calls: api/ageProofs.ts. The proof loads only when staff press "Show the proof", because
 * reading it is a sensitive read in the audit log; each file view is logged again and opens a
 * signed address that works for one minute. Plain staff component.
 */
import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { requireClient } from '@/features/account/hooks/useMyNames';
import { formatCalendarDate } from '@/lib/local-time';

import {
  fetchManualCheckProof,
  openAgeProofFile,
  type AgeProofFile,
  type ManualCheckProof,
} from '../../api/ageProofs';

/** What the panel needs. */
export interface ManualCheckProofPanelProps {
  requestId: string;
  /** The nightly job deleted the proof after 30 days before anyone decided. */
  isProofExpired: boolean;
}

/**
 * The words for one file: the kind of the member's own document, or the parent's or guardian's.
 *
 * @returns the file's name in words
 */
function useFileWords() {
  const { t } = useTranslation('staff');
  return (file: AgeProofFile) =>
    file.role === 'own_document'
      ? t(`manualChecks.proof.kinds.${file.documentKind ?? 'passport'}`)
      : t(`manualChecks.proof.roles.${file.role}`);
}

/**
 * One file with its view button.
 *
 * @returns the row
 */
function ProofFileRow({ file, onOpen }: { file: AgeProofFile; onOpen: () => void }) {
  const wordsFor = useFileWords();
  const { t } = useTranslation('staff');
  return (
    <li className="flex flex-wrap items-center gap-3">
      <span className="type-body font-semibold text-ink-heading">{wordsFor(file)}</span>
      <Button variant="secondary" size="small" onClick={onOpen}>
        {t('manualChecks.proof.open')}
      </Button>
    </li>
  );
}

/**
 * The loaded proof: who sent it, the files and the deletion day.
 *
 * @returns the block
 */
function ProofDetails({ proof }: { proof: ManualCheckProof }) {
  const { t, i18n } = useTranslation('staff');
  const [hasOpenFailed, setHasOpenFailed] = useState(false);

  /** Opens one file in a new tab through a one-minute address; the database logs it. */
  async function open(fileId: string) {
    setHasOpenFailed(false);
    try {
      const address = await openAgeProofFile(await requireClient(), fileId);
      window.open(address, '_blank', 'noopener,noreferrer');
    } catch {
      setHasOpenFailed(true);
    }
  }

  if (proof.files.length === 0)
    return <p className="m-0 text-ink-muted">{t('manualChecks.proof.none')}</p>;
  const route = proof.route === 'guardian' ? 'routeGuardian' : 'routeOwn';
  return (
    <div className="flex flex-col gap-3">
      <p className="m-0 type-meta text-ink-muted">{t(`manualChecks.proof.${route}`)}</p>
      <ul className="m-0 flex list-none flex-col gap-2 p-0">
        {proof.files.map((file) => (
          <ProofFileRow key={file.fileId} file={file} onOpen={() => void open(file.fileId)} />
        ))}
      </ul>
      <p className="m-0 type-meta text-ink-muted">{t('manualChecks.proof.logged')}</p>
      {proof.deleteBy === null ? null : (
        <p className="m-0 type-meta text-ink-muted">
          {t('manualChecks.proof.deleteBy', {
            date: formatCalendarDate(proof.deleteBy, i18n.language),
          })}
        </p>
      )}
      {hasOpenFailed ? <Notice tone="error">{t('manualChecks.proof.openFailed')}</Notice> : null}
    </div>
  );
}

/**
 * Renders the panel.
 *
 * @returns the proof section of the card
 */
export function ManualCheckProofPanel({ requestId, isProofExpired }: ManualCheckProofPanelProps) {
  const { t } = useTranslation('staff');
  const [isShown, setIsShown] = useState(false);
  const proof = useQuery({
    queryKey: ['manual-age-checks', requestId, 'proof'],
    queryFn: async () => fetchManualCheckProof(await requireClient(), requestId),
    enabled: isShown,
    retry: false,
  });
  return (
    <section
      className="flex flex-col gap-3 rounded-card border border-border p-4"
      aria-label={t('manualChecks.proof.heading')}
    >
      <h3 className="m-0 type-label font-semibold text-ink-heading">
        {t('manualChecks.proof.heading')}
      </h3>
      {isProofExpired ? (
        <p className="m-0 text-ink-muted">{t('manualChecks.proof.expired')}</p>
      ) : null}
      {!isProofExpired && !isShown ? (
        <Button
          variant="secondary"
          size="small"
          className="self-start"
          onClick={() => setIsShown(true)}
        >
          {t('manualChecks.proof.show')}
        </Button>
      ) : null}
      {proof.isError ? <Notice tone="error">{t('manualChecks.proof.loadFailed')}</Notice> : null}
      {proof.data === undefined ? null : <ProofDetails proof={proof.data} />}
      <p className="m-0 type-meta text-ink-muted">{t('manualChecks.proof.deciding')}</p>
    </section>
  );
}
