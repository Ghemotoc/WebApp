/**
 * FinishAccountParts: the two numbered parts of the Finish account card (DOB-1b, board H17):
 * 1 Confirm the email, 2 Date of birth. A part already done shows the green tick and drops its
 * control.
 *
 * Who uses it: FinishAccountCard. What it calls: FinishStep, FinishEmailStep and the sign-up's
 * DateOfBirthField.
 */
import { DateOfBirthField } from '@/features/auth/components/DateOfBirthField';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

import type { FinishAccount } from '../api/finishAccount';
import type { useFinishBirthDateForm } from '../hooks/useFinishBirthDateForm';

import { FinishEmailStep } from './FinishEmailStep';
import { FinishStep } from './FinishStep';

/** What the parts need. */
interface FinishAccountPartsProps {
  finish: FinishAccount;
  /** The date part's state and changes. */
  dateForm: ReturnType<typeof useFinishBirthDateForm>;
  resend: (email: string) => Promise<unknown>;
  /** Keeps the date boxes' ids unique on the page. */
  idPrefix: string;
}

/**
 * Renders the numbered list.
 *
 * @returns the ordered list of the two parts
 */
export function FinishAccountParts({
  finish,
  dateForm,
  resend,
  idPrefix,
}: FinishAccountPartsProps) {
  const { t } = useAuthTranslation();
  return (
    <ol className="m-0 flex list-none flex-col gap-6 p-0">
      <FinishStep number={1} isDone={!finish.needsEmail} doneLabel={t('finishAccount.done')}>
        {finish.needsEmail ? (
          <FinishEmailStep
            email={finish.email}
            emailSentAt={finish.emailSentAt}
            onResend={async () => {
              await resend(finish.email);
            }}
          />
        ) : (
          <p className="m-0 type-body font-semibold text-ink">{t('finishAccount.email.done')}</p>
        )}
      </FinishStep>
      <FinishStep number={2} isDone={!finish.needsBirthDate} doneLabel={t('finishAccount.done')}>
        {finish.needsBirthDate ? (
          <DateOfBirthField
            idPrefix={idPrefix}
            value={dateForm.parts}
            problem={dateForm.problem}
            onChange={dateForm.change}
          />
        ) : (
          <p className="m-0 type-body font-semibold text-ink">{t('finishAccount.birthDateDone')}</p>
        )}
      </FinishStep>
    </ol>
  );
}
