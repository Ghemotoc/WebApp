/**
 * SignInPage: log in, screen 2.2 (story S1-E2-05; design/boards/SignIn.dc.html).
 *
 * Who shows it: the router, at /sign-in; the top bar's "Log in" and sign-up's "Already have an
 * account? Log in" link here.
 * Layout (board H05, NEWLOOK-11; join layout brief, 12 Dec 2026): the lilac joining band
 * (JoinBand, centred), with "Welcome back." and a lead line at the left and the 480 px card beside
 * it, 64 px apart.
 * What the card shows: the "Log in" heading, email and password (with Show / Hide), "Forgot the
 * password?", "Log in", "Email me a log-in link", then "or log in with" and the Google, Apple,
 * Microsoft and passkey tiles (OtherWaysToLogIn, S1-E2-09, only while their flags are on), and
 * "New here? Join for free".
 * What it calls: useSignInForm → api/signIn.ts. After a successful log-in it goes to the page named
 * by `?next=` when that is a page on this site (lib/nextPath.ts; the admin site's "Sign in again",
 * DASH-1), otherwise to the home page.
 */
import { useEffect } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router';

import { JoinBand } from '@/components/ui/JoinBand';
import {
  joinHeroBlockClasses,
  joinHeroLeadClasses,
  joinHeroTitleClasses,
} from '@/components/ui/joinBandStyles';

import { useSignInForm } from '../hooks/useSignInForm';
import { pathAfterSignIn } from '../lib/nextPath';

import { OtherWaysToLogIn } from './OtherWaysToLogIn';
import { SignInForm } from './SignInForm';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

/**
 * The band's words at the left (board H05): "Welcome back." and the lead line, in the Join page's
 * left block (join layout brief, 12 Dec 2026). The board's two speech bubbles wait for real copy:
 * its samples name a member and a live count we don't have yet (board-fixes row).
 */
function SignInIntro() {
  const { t } = useAuthTranslation();
  return (
    <div className={joinHeroBlockClasses}>
      <h1 className={joinHeroTitleClasses}>
        {t('signIn.band.title1')}
        <br />
        {t('signIn.band.title2')}
      </h1>
      <p className={joinHeroLeadClasses}>{t('signIn.band.lead')}</p>
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the log-in screen
 */
export function SignInPage() {
  const { t } = useAuthTranslation();
  const navigate = useNavigate();
  const form = useSignInForm();
  const [searchParams] = useSearchParams();
  // Only a page on this site; anything else goes home (lib/nextPath.ts).
  const nextPath = pathAfterSignIn(searchParams.get('next'));

  // Logged in: go to that page, where the database decides what the person may do.
  useEffect(() => {
    if (form.message?.kind === 'signed_in') void navigate(nextPath);
  }, [form.message, navigate, nextPath]);

  const card = (
    <>
      <h2 className="m-0 type-title">{t('signIn.heading')}</h2>
      <SignInForm form={form} />
      <OtherWaysToLogIn onSignedIn={() => void navigate(nextPath)} />
      <p className="m-0 type-body text-ink-muted">
        {t('signIn.newHere')}{' '}
        <Link to="/sign-up" className="text-link underline">
          {t('signIn.join')}
        </Link>
      </p>
    </>
  );
  return (
    <>
      <title>{t('signIn.documentTitle')}</title>
      <JoinBand intro={<SignInIntro />} card={card} cardLabel={t('signIn.heading')} isCentred />
    </>
  );
}
