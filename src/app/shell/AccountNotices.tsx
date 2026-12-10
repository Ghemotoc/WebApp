/**
 * AccountNotices: the notices at the top of every page that ask a signed-in person to finish
 * something about their account, in the order they matter (split out of AppLayout in MARKETS-1
 * to keep AppLayout short). Members are not asked where they live: the country comes from the
 * connection at sign-up and can be changed in Settings › Account (Robert, 8 Nov 2026).
 *
 * Who uses it: AppLayout, at the top of <main>, inside the maintenance and closing-account gates.
 * What it shows: each notice decides for itself whether it applies, and shows nothing otherwise.
 */
import { lazy, Suspense } from 'react';

import { SanctionNotice } from '@/features/account/components/SanctionNotice';
import { SetupProfileNotice } from '@/features/account/components/SetupProfileNotice';
import { AgeCheckNotice } from '@/features/age-check/components/AgeCheckNotice';
import { LegalUpdateNotice } from '@/features/legal/components/LegalUpdateNotice';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';
import { ParentConsentNotice } from '@/features/parent-consent/components/ParentConsentNotice';

/**
 * The Finish account notice loads in its own file, only once the date-of-birth rules are on
 * (DOB-1b), so every page's first download stays inside its budget until the switch-over.
 */
const FinishAccountNotice = lazy(async () => ({
  default: (await import('@/features/finish-account/components/FinishAccountNotice'))
    .FinishAccountNotice,
}));

/**
 * Renders the account notices that apply, one under the other.
 *
 * @returns the notices
 */
export function AccountNotices() {
  const areDateRulesOn = useFeatureFlags().isOn('date_of_birth_rules', false);
  return (
    <>
      {/* "We've updated our Terms", for a signed-in person who must accept before posting (S1-E14-01). */}
      <LegalUpdateNotice />
      {/* "Finish the account to post", once the date-of-birth rules are on: the date of birth or
          the email confirmation still owed, with a trip to the page once per log-in (DOB-1b). */}
      {areDateRulesOn && (
        <Suspense fallback={null}>
          <FinishAccountNotice />
        </Suspense>
      )}
      {/* "Choose a username", for a signed-in person who hasn't chosen one yet (S1-E2-04). */}
      <SetupProfileNotice />
      {/* "Confirm your age", for an account that waits for an age check (S1-E2-08). */}
      <AgeCheckNotice />
      {/* "Ask a parent or guardian", for an under-16 who waits for consent (S1-E2-03). */}
      <ParentConsentNotice />
      {/* A live suspension or reporting pause, said plainly on every page (S1-E10-06). */}
      <SanctionNotice />
    </>
  );
}
