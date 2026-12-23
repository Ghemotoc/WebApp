/**
 * AskBirthDateProof: the part of the date of birth form where staff ask the member for one document
 * (S1-E2-28; Laura, LEGAL, 23 Dec 2026). A date that makes a member under 18 older needs it; staff then
 * correct the date on Users › Manual age checks, in the same step as the decision.
 *
 * Who shows it: MemberDetails, under the open date of birth form. What it calls: onAsk(reason),
 * which useMemberDetails sends to admin_ask_birth_date_proof().
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { ReasonForm } from '@/features/moderation/components/ReasonForm';

import type { MemberDetailFailure } from '../../api/memberDetails';

/** What the block needs. */
export interface AskBirthDateProofProps {
  failure: MemberDetailFailure | null;
  hasAsked: boolean;
  isBusy: boolean;
  onAsk: (reason: string) => Promise<unknown>;
}

/**
 * Renders the line, then the button or the reason form, or that it was asked.
 *
 * @returns the block
 */
export function AskBirthDateProof({ failure, hasAsked, isBusy, onAsk }: AskBirthDateProofProps) {
  const { t } = useTranslation('staff');
  const [isOpen, setIsOpen] = useState(false);
  if (hasAsked) return <Notice tone="success">{t('users.details.proof.asked')}</Notice>;
  return (
    <div className="flex flex-col gap-3 rounded-card border border-border bg-surface p-4">
      <p className="m-0 text-ink-muted">{t('users.details.proof.explain')}</p>
      {failure !== null && <Notice tone="error">{t(`users.details.failures.${failure}`)}</Notice>}
      {isOpen ? (
        <ReasonForm
          id="birth-date-proof-reason"
          label={t('users.details.proof.reason')}
          confirmLabel={t('users.details.proof.confirm')}
          isBusy={isBusy}
          onConfirm={onAsk}
          onCancel={() => setIsOpen(false)}
        />
      ) : (
        <Button variant="secondary" className="self-start" onClick={() => setIsOpen(true)}>
          {t('users.details.proof.ask')}
        </Button>
      )}
    </div>
  );
}
