/**
 * StaffSignInPage: /staff/sign-in, where staff sign in with the company's Google account (board
 * S13-StaffSignIn, canvas Version 60, NEWLOOK-14; Robert, 5 Dec 2026: its own page, landing on
 * /staff).
 *
 * Who shows it: the router (src/app/router.tsx), beside the staff frame; StaffLayout sends every
 * signed-out visit to a /staff address here and remembers the address (rememberStaffReturn).
 * What it calls: startSocialLogIn(…, 'staff') to leave for Google; the return page
 * (socialReturn.ts) then sends a staff account to the remembered address, or Today, and sends any
 * other account back here with ?account=not-staff, signed out and with nothing created (S13,
 * "Wrong account"). The database decides who is staff on its own (finish_staff_sign_in(),
 * S1-E2-07c); this page only explains.
 * Not built: the board's "Signing in is paused until 16:47" state. Google Workspace locks an
 * account after failed tries and the app counts none, so there is nothing to show
 * (docs/board-fixes.md).
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Navigate, useSearchParams } from 'react-router';

import { Eyebrow } from '@/components/ui/Eyebrow';
import { InfoTooltip } from '@/components/ui/InfoTooltip';
import { brand } from '@/config/brand';
import { startSocialLogIn } from '@/features/auth/api/socialSignIn';
import { staffHomePath } from '@/features/auth/api/staffSignIn';
import { useAccountLanguage } from '@/features/language/hooks/useAccountLanguage';
import { useAccountAppearance } from '@/features/theme/hooks/useAccountAppearance';
import { useRemoveBootPlaceholder } from '@/lib/loading/bootPlaceholder';
import { getSupabaseClient } from '@/lib/supabase';

import { useMyStaffAccess } from '../../hooks/useMyStaffAccess';
import { registerStaffTranslations } from '../../registerStaffTranslations';

import { StaffGoogleButton } from './StaffGoogleButton';
import { StaffSignInBar } from './StaffSignInBar';
import { StaffSignInHelp } from './StaffSignInHelp';
import { StaffWrongAccountAlert } from './StaffWrongAccountAlert';

/**
 * Leaves for Google with the staff mode, and says so plainly when Google can't be reached.
 *
 * @returns whether the page is leaving, whether starting failed, and the press handler
 */
function useGoToGoogle() {
  const [isBusy, setIsBusy] = useState(false);
  const [hasFailed, setHasFailed] = useState(false);

  /** Step 1: start Google's sign-in; the return page decides where the person lands. */
  async function goToGoogle() {
    setIsBusy(true);
    setHasFailed(false);
    try {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('No database settings.');
      await startSocialLogIn(client, 'google', 'staff');
    } catch {
      // Step 2: Google or Supabase Auth refused to start; say so and let the person try again.
      setHasFailed(true);
      setIsBusy(false);
    }
  }

  return { isBusy, hasFailed, goToGoogle };
}

/**
 * Renders the staff sign-in page.
 *
 * @returns the slim staff bar and the centred sign-in box, or Today for someone already staff
 */
export function StaffSignInPage() {
  const { i18n } = useTranslation();
  registerStaffTranslations(i18n);
  const { t } = useTranslation('staff');
  const [searchParams] = useSearchParams();
  const { access, isKnown } = useMyStaffAccess();
  const google = useGoToGoogle();
  // The language and the day or night look, as in the staff frame.
  useAccountLanguage();
  useAccountAppearance();
  useRemoveBootPlaceholder();

  // Step 1: someone already signed in as staff has nothing to do here: on to Today.
  const isStaff = access.roles.length > 0 || access.holdsCustomRole;
  if (isKnown && isStaff) return <Navigate to={staffHomePath} replace />;

  // Step 2: the work domain comes from the brand settings, never written into the code. The
  // database's own STAFF_EMAIL_DOMAIN is a Vault secret a visitor can't read; today both are the
  // site's domain (Robert, 1 Dec 2026), and the database decides who gets in either way.
  const domain = brand.siteDomain;
  const isWrongAccount = searchParams.get('account') === 'not-staff';

  return (
    <div data-area="staff" className="flex min-h-dvh flex-col bg-paper text-ink">
      <title>{t('signIn.documentTitle')}</title>
      <StaffSignInBar />
      {/* S13 .stsiwrap: the box centred on the page, 48 px above and below, 32 px at the sides. */}
      <main
        id="main"
        tabIndex={-1}
        className="flex flex-1 flex-col items-center justify-center px-4 py-12 focus:outline-none sm:px-8"
      >
        {/* S13 .stsi: a 440 px Isabelline box with the line, 16 px corners and 40 px inside. */}
        <section
          aria-label={t('signIn.regionLabel')}
          className="flex w-full max-w-[440px] flex-col gap-4 rounded-card border border-border bg-surface p-6 sm:p-10"
        >
          <Eyebrow>{t('signIn.eyebrow')}</Eyebrow>
          <h1 className="m-0 type-display text-ink-heading">{t('signIn.heading')}</h1>
          <p className="relative m-0 flex items-center gap-2 type-meta text-ink-muted">
            {t('signIn.withAccount', { domain })}
            <InfoTooltip
              tooltipId="staff-sign-in-why-google"
              buttonLabel={t('signIn.whyOnlyGoogle')}
              text={t('signIn.whyOnlyGoogleText', { domain })}
              isFact
            />
          </p>
          {isWrongAccount ? <StaffWrongAccountAlert domain={domain} /> : null}
          <StaffGoogleButton
            label={t('signIn.continueWithGoogle')}
            isBusy={google.isBusy}
            onPress={() => void google.goToGoogle()}
          />
          {google.hasFailed ? (
            <p role="alert" className="m-0 text-ink-muted">
              {t('signIn.googleFailed')}
            </p>
          ) : null}
          <p className="m-0 type-meta text-ink-muted">{t('signIn.sessionLength')}</p>
          <StaffSignInHelp />
        </section>
      </main>
    </div>
  );
}
