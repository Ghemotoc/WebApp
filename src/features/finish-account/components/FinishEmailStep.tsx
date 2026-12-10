/**
 * FinishEmailStep: part 1 of the Finish account card, "Confirm the email" (DOB-1b, board H17):
 * where the link went and when, and a quiet "Send again" that sends at most once a minute.
 *
 * Who uses it: FinishAccountPage. What it calls: the resend mutation it is given.
 */
import { useState } from 'react';

import { buttonStyles } from '@/components/ui/buttonStyles';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

import { sentAgo } from '../lib/sentAgo';

/** Once a minute at most (the board's rule, and Supabase's own limit). */
const resendGapMilliseconds = 60_000;

/** What the part needs. */
interface FinishEmailStepProps {
  email: string;
  emailSentAt: string | null;
  /** Sends the email again; resolves when sent, rejects when refused. */
  onResend: () => Promise<void>;
}

/**
 * Renders the email part.
 *
 * @returns the heading, the sent line, the button and its answer
 */
export function FinishEmailStep({ email, emailSentAt, onResend }: FinishEmailStepProps) {
  const { t, i18n } = useAuthTranslation();
  const [lastSentAt, setLastSentAt] = useState<number | null>(null);
  const [answer, setAnswer] = useState<'sent' | 'wait' | 'failed' | null>(null);

  /** Sends again, unless the last send was under a minute ago (said in words, never greyed out). */
  async function sendAgain() {
    const now = Date.now();
    if (lastSentAt !== null && now - lastSentAt < resendGapMilliseconds) {
      setAnswer('wait');
      return;
    }
    try {
      await onResend();
      setLastSentAt(now);
      setAnswer('sent');
    } catch {
      setAnswer('failed');
    }
  }

  const sentLine =
    emailSentAt === null
      ? t('finishAccount.email.sentTo', { email })
      : t('finishAccount.email.sentToWhen', {
          email,
          when: sentAgo(emailSentAt, new Date(), i18n.language),
        });
  return (
    <>
      <h2 className="m-0 type-body font-semibold text-ink">{t('finishAccount.email.heading')}</h2>
      <p className="m-0 type-meta text-ink-muted">{sentLine}</p>
      <div>
        <button
          type="button"
          onClick={() => void sendAgain()}
          className={buttonStyles({ variant: 'secondary', size: 'small' })}
        >
          {t('finishAccount.email.sendAgain')}
        </button>
      </div>
      <p role="status" className="m-0 type-meta text-ink-muted">
        {answer === null ? null : t(`finishAccount.email.${answer}`)}
      </p>
    </>
  );
}
