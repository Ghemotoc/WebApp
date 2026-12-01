/**
 * ContactBugRow: the "Report a bug" row of "Other ways to reach us" on Contact us, shown while the
 * trial_feedback flag is on (bundle ABOUT-2, board J10; Robert, 30 Nov 2026, 20:02 UTC).
 *
 * It opens the same "Report a bug" panel as the plum tab on the page's edge (TRIAL-FEEDBACK,
 * board J31), and goes away with the flag. Like the tab, it shows only to a signed-in member: a
 * bug report needs an account to answer (TrialFeedback.tsx).
 * Who shows it: ContactOtherWays. What it calls: useSession, useFeatureFlags and BugReportPanel,
 * fetched the first time the row is pressed.
 */
import { lazy, Suspense, useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

import { useSession } from '@/features/auth/hooks/useSession';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

/** The panel, in its own file: most visits never open it. */
const BugReportPanel = lazy(async () => {
  const module = await import('@/features/trial/components/BugReportPanel');
  return { default: module.BugReportPanel };
});

/** What the row needs from the list: how a row's words and line are drawn. */
export interface ContactBugRowProps {
  /** The row's look, the same as the other rows' links. */
  rowClassName: string;
  /** Draws the bold title and the short line under it. */
  renderWords: (title: string, line: string) => ReactNode;
}

/**
 * The row while the flag is on and someone is signed in, nothing otherwise.
 *
 * @returns the list item with its button and, after the first press, the panel
 */
export function ContactBugRow({ rowClassName, renderWords }: ContactBugRowProps) {
  const { t } = useTranslation('contact');
  const { userId } = useSession();
  const { isOn } = useFeatureFlags();
  const [isOpen, setIsOpen] = useState(false);
  // The panel stays in the page after its first opening, so a closed report keeps its words.
  const [hasOpened, setHasOpened] = useState(false);

  // Step 1: no row for visitors, or once the trial's feedback is switched off.
  if (userId === null || !isOn('trial_feedback', false)) return null;

  // Step 2: the row is a button that opens the panel, drawn like the other rows.
  return (
    <li className="border-b border-hairline last:border-b-0">
      <button
        type="button"
        aria-haspopup="dialog"
        onClick={() => {
          setHasOpened(true);
          setIsOpen(true);
        }}
        className={`${rowClassName} w-full cursor-pointer border-0 bg-transparent text-left`}
      >
        {renderWords(t('otherWays.bugTitle'), t('otherWays.bugLine'))}
      </button>
      {hasOpened && (
        <Suspense fallback={null}>
          <BugReportPanel isOpen={isOpen} onClose={() => setIsOpen(false)} />
        </Suspense>
      )}
    </li>
  );
}
