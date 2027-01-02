/**
 * SignInPage: log in, screen 2.2 (story S1-E2-05; design/boards/SignIn.dc.html).
 *
 * Who shows it: the router, at /sign-in; the top bar's "Log in" and sign-up's "Already have an
 * account? Log in" link here.
 * Layout (board H05, NEWLOOK-11; join layout brief, 12 Dec 2026): the lilac joining band
 * (JoinBand, centred), with "Welcome back." and a lead line at the left and the 480 px card beside
 * it, 64 px apart.
 * What the card shows: the "Log in" heading, email and password (with Show / Hide), "Forgot the
 * password?", "Log in", "Email me a link" and "Email me a code" (SOCIAL-2), then "or log in with"
 * and the provider and passkey tiles (OtherWaysToLogIn, S1-E2-09, each only while its switch is
 * on), and "New here? Join for free". After "Email me a link" the card becomes "Check your email"
 * (LogInLinkSent, board H05b); after "Email me a code", "Type the code" (LogInCodeStep, H05c).
 * What it calls: useSignInForm → api/signIn.ts. After a successful log-in it goes to the page named
 * by `?next=` when that is a page on this site (lib/nextPath.ts; the admin site's "Sign in again",
 * DASH-1), otherwise to the home page.
 */
import { useCallback, useEffect } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router';

import { JoinBand } from '@/components/ui/JoinBand';
import {
  joinHeroBlockClasses,
  joinHeroLeadClasses,
  joinHeroLongTitleClasses,
  joinHeroTitleClasses,
} from '@/components/ui/joinBandStyles';

import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';
import { hasWordOf } from '@/lib/long-words';

import { useSignInForm } from '../hooks/useSignInForm';
import { pathAfterSignIn } from '../lib/nextPath';

import { LogInCodeStep } from './LogInCodeStep';
import { LogInLinkSent } from './LogInLinkSent';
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
  const firstLine = t('signIn.band.title1');
  const size = hasWordOf(firstLine, 9) ? joinHeroLongTitleClasses : joinHeroTitleClasses;
  return (
    <div className={joinHeroBlockClasses}>
      <h1 className={`${size} headline-with-accent`}>
        {firstLine}
        <br />
        {/* The last line is raspberry and italic (S1-E20-29). */}
        <span className="headline-accent">{t('signIn.band.title2')}</span>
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

  // "Email me a code" shows only while its switch is on (SOCIAL-2; off means the old one button).
  const isCodeLoginOn = useFeatureFlags().isOn('email_code_login', false);
  const goOn = useCallback(() => void navigate(nextPath), [navigate, nextPath]);

  // Logged in: go to that page, where the database decides what the person may do.
  useEffect(() => {
    if (form.message?.kind === 'signed_in') goOn();
  }, [form.message, goOn]);

  const formCard = (
    <>
      <h2 className="m-0 type-title">{t('signIn.heading')}</h2>
      <SignInForm form={form} isCodeLoginOn={isCodeLoginOn} />
      <OtherWaysToLogIn onSignedIn={goOn} />
      <p className="m-0 type-body text-ink-muted">
        {t('signIn.newHere')}{' '}
        <Link to="/sign-up" className="text-link underline">
          {t('signIn.join')}
        </Link>
      </p>
    </>
  );
  // The card for the step the person is on: the form, "Check your email" or "Type the code".
  let card = formCard;
  if (form.step === 'link_sent') card = <LogInLinkSent form={form} isCodeLoginOn={isCodeLoginOn} />;
  if (form.step === 'code') card = <LogInCodeStep form={form} onSignedIn={goOn} />;
  return (
    <>
      <title>{t('signIn.documentTitle')}</title>
      <JoinBand intro={<SignInIntro />} card={card} cardLabel={t('signIn.heading')} isCentred />
    </>
  );
}
