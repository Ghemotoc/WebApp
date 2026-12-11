/**
 * FinishAccountCard: the card of the Finish account page (DOB-1b, board H17): the heading (two
 * things, or one once a part is done), "New terms today. Reading stays open.", the numbered parts,
 * then Save (the one raspberry button, only while the date is owed) and the quiet Keep reading.
 *
 * Who uses it: FinishAccountPage, once it knows what is owed.
 * What it calls: FinishAccountParts (the numbered parts) and useFinishBirthDateForm.
 */
import { useNavigate } from 'react-router';

import { ButtonRow } from '@/components/ui/ButtonRow';
import { buttonStyles } from '@/components/ui/buttonStyles';
import { AuthCard } from '@/features/auth/components/AuthCard';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

import type { FinishAccount } from '../api/finishAccount';
import { useFinishBirthDateForm } from '../hooks/useFinishBirthDateForm';

import { FinishAccountParts } from './FinishAccountParts';

/** The prefix that keeps this page's box ids unique. */
const idPrefix = 'finish-account';

/** What the card needs. */
interface FinishAccountCardProps {
  finish: FinishAccount;
  /** Where Keep reading (and a finished card) goes. */
  nextPath: string;
  saveDate: (isoDate: string) => Promise<unknown>;
  resend: (email: string) => Promise<unknown>;
}

/**
 * Renders the card.
 *
 * @returns the page with its card
 */
export function FinishAccountCard({ finish, nextPath, saveDate, resend }: FinishAccountCardProps) {
  const { t } = useAuthTranslation();
  const navigate = useNavigate();
  const form = useFinishBirthDateForm(saveDate, `${idPrefix}-birth-day`);
  // "Two things", or "One thing" once a part is done (the board's rule).
  const owedCount = Number(finish.needsEmail) + Number(finish.needsBirthDate);
  const heading = t(owedCount === 2 ? 'finishAccount.headingTwo' : 'finishAccount.headingOne');

  /** Saves the date; with nothing else owed, goes on to where the member was heading. */
  async function save(event: React.FormEvent) {
    event.preventDefault();
    const isSaved = await form.submit();
    if (isSaved && !finish.needsEmail) void navigate(nextPath, { replace: true });
  }

  return (
    <AuthCard
      documentTitle={t('finishAccount.documentTitle')}
      band={{
        titleLines: [t('finishAccount.band.title1'), t('finishAccount.band.title2')],
        lead: t('finishAccount.band.lead'),
      }}
      heading={heading}
      intro={t('finishAccount.intro')}
    >
      <meta name="robots" content="noindex" />
      <form noValidate onSubmit={(event) => void save(event)} className="flex flex-col gap-6">
        <FinishAccountParts finish={finish} dateForm={form} resend={resend} idPrefix={idPrefix} />
        <ButtonRow className="flex-col items-start">
          {finish.needsBirthDate && (
            <button type="submit" className={buttonStyles({ variant: 'primary' })}>
              {t('finishAccount.save')}
            </button>
          )}
          <button
            type="button"
            onClick={() => void navigate(nextPath)}
            className={buttonStyles({ variant: 'text' })}
          >
            {t('finishAccount.keepReading')}
          </button>
        </ButtonRow>
      </form>
    </AuthCard>
  );
}
