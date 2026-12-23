/**
 * AgeCheckNotice: "Confirm your age", shown to a signed-in person whose account waits for an age
 * check (story S1-E2-08, part 08a).
 *
 * Why: until a check passes, the database keeps the account read-only (account_state() answers
 * age_check_pending or age_check_failed), so the person needs a way to the check from any page.
 * While the March test is for invited adults only (`adults_only` on), no account waits for one,
 * so the notice stays hidden.
 * Someone staff asked for a document, to correct a wrong date of birth, sees it too, with the way to
 * the proof page; that account isn't read-only (S1-E2-28).
 * Who shows it: AppLayout, at the top of every page except the age check pages themselves.
 * What it calls: useMyAgeCheck. Signed out, or with nothing to check, it shows nothing.
 */
import { useTranslation } from 'react-i18next';
import { Link, useLocation } from 'react-router';

import { PageContainer } from '@/components/ui/PageContainer';

import type { MyAgeCheck } from '../api/ageCheck';
import { useMyAgeCheck } from '../hooks/useMyAgeCheck';
import { ageProofPath } from '../lib/proofState';

/**
 * Which notice the account needs.
 *
 * @returns 'check' while the account waits for an age check, 'birthDate' while staff wait for a
 *   document to correct the date of birth, or null for none
 */
function noticeFor(check: MyAgeCheck | null | undefined): 'check' | 'birthDate' | null {
  if (check === null || check === undefined) return null;
  if (check.needsCheck) return 'check';
  const isDocumentWanted = check.proof?.canSend === true && check.proof.sentAt === null;
  return isDocumentWanted ? 'birthDate' : null;
}

/**
 * Renders the notice, or nothing.
 *
 * @returns the panel when the account waits for an age check
 */
export function AgeCheckNotice() {
  const { t } = useTranslation('account');
  const { pathname } = useLocation();
  const { check } = useMyAgeCheck();
  const kind = noticeFor(check);
  if (kind === null || pathname.startsWith('/age-check')) return null;
  const words = kind === 'check' ? 'ageCheck.notice' : 'ageCheck.birthDateNotice';

  return (
    <PageContainer className="pt-6">
      <section
        aria-labelledby="age-check-notice-title"
        className="flex flex-col gap-3 rounded-card border border-border bg-tint p-6"
      >
        <h2
          id="age-check-notice-title"
          className="m-0 font-heading type-heading font-bold text-ink-heading"
        >
          {t(`${words}.heading`)}
        </h2>
        <p className="m-0 text-ink-muted">{t(`${words}.body`)}</p>
        <Link
          to={kind === 'check' ? '/age-check' : ageProofPath}
          className="inline-flex h-11 items-center self-start rounded-full button-main px-4 type-body font-semibold no-underline"
        >
          {t(`${words}.action`)}
        </Link>
      </section>
    </PageContainer>
  );
}
