/**
 * ProofNeededPanel: what the age check pages show while proof of age is needed (DIDIT-1b; boards
 * H10b "Age not confirmed" and H22 "Proof received").
 *
 * Who shows it: ManualCheckPanel, whenever my_age_check() says proof may be sent (a manual check
 * is open, or the last one was refused after a failed check).
 * What it shows, from check.proof and check.manualCheck:
 * - proof sent and still kept: "Proof received" and the latest day the file is deleted, with
 *   "Send another document" (a second one replaces the first);
 * - a refused manual check: the reason staff gave and "Send another document";
 * - otherwise: "Next: one document" and Send proof (the one raspberry button).
 * Under the button, a line says that the account only reads until then. After a refusal it adds that
 * a refused document alone doesn't close the account (Terms section 2; S1-E14-13); before any proof
 * it names the 14 days (Terms section 2; S1-E2-29), but only where the account is deleted without it
 * (S1-E2-31).
 * Send proof goes to /age-check/proof (AgeProofPage).
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { JoinState } from '@/components/ui/JoinState';
import { Notice } from '@/components/ui/Notice';
import { formatCalendarDate } from '@/lib/local-time';

import type { AgeProofState, MyAgeCheck } from '../api/ageCheck';
import { isProofWaiting } from '../lib/proofState';
import { useAgeProofTranslation } from '../registerAgeProofTranslations';

/** Where Send proof leads. */
export const ageProofPath = '/age-check/proof';

/**
 * "Proof received" with the latest deletion day.
 *
 * @returns the two state boxes and the way to send another
 */
function ProofReceived({ proof }: { proof: AgeProofState }) {
  const { t, i18n } = useAgeProofTranslation();
  const date = proof.deleteBy === null ? '' : formatCalendarDate(proof.deleteBy, i18n.language);
  return (
    <>
      <JoinState
        icon="check"
        title={t('sent.receivedTitle')}
        text={t('sent.receivedText')}
        isDone
      />
      <JoinState icon="lock" title={t('sent.fileTitle')} text={t('sent.fileText', { date })} />
      <Link to={ageProofPath} className={buttonClassName({ variant: 'text' }, 'self-start')}>
        {t('sent.sendAnother')}
      </Link>
    </>
  );
}

/**
 * The line under the button: what happens until proof arrives.
 *
 * @returns the locale key
 */
function waitingLine(isRefused: boolean, isDeletedWithout: boolean) {
  if (isRefused) return 'needed.readOnly' as const;
  return isDeletedWithout ? ('needed.readOnlySend' as const) : ('needed.readOnlyUntil' as const);
}

/**
 * Renders the panel.
 *
 * @param props.check - the person's check (its proof may be sent)
 * @returns the panel
 */
export function ProofNeededPanel({ check }: { check: MyAgeCheck }) {
  const { t } = useAgeProofTranslation();
  const proof = check.proof;
  if (proof !== null && isProofWaiting(proof)) return <ProofReceived proof={proof} />;
  const refused = check.manualCheck?.status === 'refused' ? check.manualCheck : null;
  return (
    <>
      {refused === null ? (
        <JoinState icon="document" title={t('needed.nextTitle')} text={t('needed.nextText')} />
      ) : (
        <Notice tone="warning" title={t('needed.refusedTitle')}>
          {refused.reason ?? ''}
        </Notice>
      )}
      <Link to={ageProofPath} className={buttonClassName({ size: 'hero' }, 'w-full')}>
        {refused === null ? t('needed.send') : t('needed.sendAnother')}
      </Link>
      <p className="m-0 type-meta text-ink-muted">
        {t(waitingLine(refused !== null, proof?.isDeletedWithout ?? true))}
      </p>
    </>
  );
}
