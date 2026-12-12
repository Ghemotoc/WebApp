/**
 * StaffSignInHelp: the "Stuck?" fold under the Google button on the staff sign-in page (board
 * S13-StaffSignIn, NEWLOOK-14).
 *
 * Who uses it: StaffSignInPage.
 * What it calls: FoldingSection (the staff record pages' fold, board S03) and the staff locale.
 * Three short answers: a new or lost phone (Google's backup codes, or an owner resets the two-step
 * check after a video call), the first sign-in (an owner or admin makes the account; access starts
 * once the confidentiality terms are signed, architecture 1.10, Q47) and "Wasn't you?". The fold
 * starts closed, as on the board.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { FoldingSection } from '../record/FoldingSection';

/** The three answers, in the board's order: the bold lead and the sentence after it. */
const answers = [
  { lead: 'signIn.lostPhoneLead', text: 'signIn.lostPhoneText' },
  { lead: 'signIn.firstSignInLead', text: 'signIn.firstSignInText' },
  { lead: 'signIn.notYouLead', text: 'signIn.notYouText' },
] as const;

/**
 * Renders the fold.
 *
 * @returns the "Stuck?" section with its list
 */
export function StaffSignInHelp() {
  const { t } = useTranslation('staff');
  const [isOpen, setIsOpen] = useState(false);
  return (
    <FoldingSection
      title={t('signIn.stuckTitle')}
      summary={t('signIn.stuckSummary')}
      isOpen={isOpen}
      onToggle={() => setIsOpen((current) => !current)}
    >
      <ul className="m-0 flex list-disc flex-col gap-2 pl-5">
        {answers.map((answer) => (
          <li key={answer.lead}>
            <strong className="font-semibold">{t(answer.lead)}</strong> {t(answer.text)}
          </li>
        ))}
      </ul>
    </FoldingSection>
  );
}
