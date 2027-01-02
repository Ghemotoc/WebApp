/**
 * SignUpPage: sign-up, screen 2.1 (story S1-E2-01).
 *
 * Who shows it: the router, at /sign-up and at /join/<code> (an invite link, S1-E11-17); the top
 * bar's "Join for free" links here.
 * Layout (board H01, NEWLOOK-11): the lilac joining band (JoinBand): at the left the big title
 * "Say hi. Stay up. Read on." (its own heading, so it differs from the home page; Robert, 17 Dec 2026), the lead line and two speech bubbles;
 * beside it the 480 px card. One
 * column under 1024 px, the card after the words.
 * What the card shows, in order of priority:
 * 1. while invite_only is on and there is no working invitation: InviteGate (off since
 *    OPEN-SIGNUP, Robert, 2 Dec 2026: anyone may join, and a code from a link is optional);
 *    while the waiting list is on (WAITLIST-1), no code is needed: the heading says "Join the
 *    waiting list" and the form asks "write, read or both";
 * 2. once the link has been sent: CheckYourEmail;
 * 3. otherwise: the steps, the heading and SignUpForm.
 * What it reads: the public flags (useFeatureFlags), the invite (useInviteCheck), the current terms
 * and privacy notice (useLegalVersions, so the sign-up records the versions shown) and the
 * country of the connection with its market (useSignUpMarket, S1-E2-10), which starts the
 * country picker, and the age rules by country (useAgeRules, MARKETS-1). Every country may sign
 * up (Robert, 30 Nov 2026), so there is no "not open in your country" page and no waiting for a
 * country to open any more (MARKETS-3; they were MARKETS-2b, S1-E11-32 and INVITE-MARKET).
 */
import { useTranslation } from 'react-i18next';
import { useEffect } from 'react';
import { Link, useParams, useSearchParams } from 'react-router';

import { JoinBand } from '@/components/ui/JoinBand';
import { JoinBandTitle } from '@/components/ui/JoinBandTitle';
import { JoinHeroWithBubbles } from '@/components/ui/JoinHeroWithBubbles';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';
import { useLegalVersions } from '@/features/legal/hooks/useLegalVersions';
import { chooseLegalVersion } from '@/features/legal/lib/chooseLegalVersion';

import { useAgeCheckCountries } from '../hooks/useAgeCheckCountries';
import { useAgeRules } from '../hooks/useAgeRules';
import { useInviteAndMarket } from '../hooks/useInviteAndMarket';
import { useInviteRule } from '../hooks/useInviteRule';
import type { useInviteCheck } from '../hooks/useInviteCheck';
import { useSignUpForm, type LoadedSignUp } from '../hooks/useSignUpForm';
import { isEarlyMemberOfferOpen } from '../lib/earlyMemberOffer';
import type { SignUpMarket } from '../hooks/useSignUpMarket';
import { rememberPathAfterSignUp } from '../lib/pathAfterSignUp';

import type { InviteGateReason } from './InviteGate';
import { SignUpCardFlow } from './SignUpCardFlow';
import { SignUpCardPlaceholder } from './SignUpCardPlaceholder';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

/**
 * Works out what sign-up sends besides the answers, once everything it needs has loaded.
 *
 * @param inviteCode - the working code from the address, or null
 * @param market - the country of the connection and its tokens
 * @param isWaitlistOn - whether the waiting list is on
 * @returns the context (null while the legal versions are loading or can't be read), whether they
 *   failed and a way to load them again
 */
function useSignUpContext(
  inviteCode: string | null,
  market: SignUpMarket,
  isWaitlistOn: boolean,
): LoadedSignUp {
  const { i18n } = useTranslation();
  // The age rules by country (MARKETS-1); if they can't be read, the database still applies them.
  const ageRules = useAgeRules();
  // The age-check countries (DOB-1): closed until the check runs, then told it follows.
  const ageCheck = useAgeCheckCountries();
  const terms = useLegalVersions('terms');
  const privacy = useLegalVersions('privacy');
  const termsVersion = chooseLegalVersion(terms.data ?? [], i18n.language).current;
  const privacyVersion = chooseLegalVersion(privacy.data ?? [], i18n.language).current;
  // A press on "Join free" after a failure loads both again (S1-E2-35).
  const retryLegal = () => Promise.all([terms.refetch(), privacy.refetch()]);
  if (termsVersion === null || privacyVersion === null) {
    return { context: null, legalFailed: terms.isError || privacy.isError, retryLegal };
  }
  return {
    context: {
      inviteCode,
      termsVersionId: termsVersion.id,
      privacyVersionId: privacyVersion.id,
      locale: i18n.language,
      signupToken: market.token,
      signupRegionToken: market.regionToken,
      signupIpToken: market.ipToken,
      country: market.country,
      region: market.region,
      ageRules: ageRules.data ?? [],
      isWaitlistOn,
      ...ageCheck,
    },
    legalFailed: false,
    retryLegal,
  };
}

/**
 * Says why the invite gate shows, or null when the form can show.
 *
 * While the waiting list is on (WAITLIST-1) a code is optional: without one the form shows and
 * the person joins the list; a code in the address is still checked, so a broken one can be fixed.
 *
 * @param needsCode - whether a code is needed: invite_only on and the waiting list off
 * @param inviteCode - the code from the address
 * @param invite - the invite check's result
 * @returns the gate's reason, or null
 */
function inviteGateReason(
  needsCode: boolean,
  inviteCode: string | null,
  invite: ReturnType<typeof useInviteCheck>,
): InviteGateReason | 'checking' | null {
  if (inviteCode === null) return needsCode ? 'no_code' : null;
  if (invite.isPending) return 'checking';
  if (invite.isError) return 'unreachable';
  return invite.data === 'valid' ? null : invite.data;
}

/**
 * The card's heading and the line under it (no eyebrow since CALM-9e, board H01): sign-up, or the
 * waiting list (WAITLIST-1). Boards H01 and H01d put only the offer line (13 px meta) under
 * "Join free", 16 px down, with no "It takes a minute" line; on /join/<code> (board H02) the
 * invitation's own note takes its place (SignUpCardFlow), because an invitation brings its own
 * months of Pro.
 *
 * @param props.joinsWaitlist - whether this sign-up joins the waiting list
 * @param props.hasInvite - whether a working invitation came with the address (board H02)
 * @returns the heading, then the offer line (board H01d) or the waiting list's line
 */
function SignUpHeading(props: { joinsWaitlist: boolean; hasInvite: boolean }) {
  const { t } = useAuthTranslation();
  // Board H01 (Robert, 2 Dec 2026): one line says what joining by 31 January 2027 brings, until then (OFFER-1).
  const showsEarlyOffer = !props.joinsWaitlist && isEarlyMemberOfferOpen(new Date());
  return (
    <div className="flex flex-col gap-4">
      <h2 id="sign-up-heading" className="m-0 type-title text-ink-heading">
        {t(props.joinsWaitlist ? 'signUp.waitlist.heading' : 'signUp.heading')}
      </h2>
      {showsEarlyOffer && !props.hasInvite && (
        <p className="m-0 type-meta text-ink-muted">{t('signUp.earlyMemberOffer')}</p>
      )}
      {props.joinsWaitlist && (
        <p className="m-0 text-ink-muted">{t('signUp.waitlist.subheading')}</p>
      )}
    </div>
  );
}

/**
 * The band's left column (board H01d): the three-line title, the lead line and the two speech
 * bubbles floating over the title's right side, never on its words (JoinHeroWithBubbles; join
 * layout brief and join page fixes, 12 Dec 2026). The bubbles say what is true today in words
 * (free to read and write, a person reads every report), not the board's sample member and live
 * count, which the site doesn't have (docs/board-fixes.md).
 *
 * @returns the words beside the card
 */
function SignUpIntro({ isSent }: { isSent: boolean }) {
  const { t } = useAuthTranslation();
  // Board H08 (NEWLOOK-11): once the link is sent, the band says what happens next.
  if (isSent) {
    return (
      <JoinBandTitle
        lines={[t('signUp.sent.band.title1'), t('signUp.sent.band.title2')]}
        lead={t('signUp.sent.band.lead')}
      />
    );
  }
  return (
    <JoinHeroWithBubbles
      titleLines={[t('signUp.band.title1'), t('signUp.band.title2'), t('signUp.band.title3')]}
      lead={t('signUp.band.lead')}
      bubbles={[
        { title: t('signUp.band.freeTitle'), text: t('signUp.band.free') },
        { title: t('signUp.band.personTitle'), text: t('signUp.band.person') },
      ]}
    />
  );
}

/**
 * "Have an account? Log in" under the form (S1-E2-05; join layout brief, 12 Dec 2026).
 *
 * @returns the line
 */
function HaveAccountLine() {
  const { t } = useAuthTranslation();
  return (
    <p className="m-0 type-body text-ink-muted">
      {t('signIn.haveAccount')}{' '}
      <Link to="/sign-in" className="text-link underline">
        {t('signIn.logInLink')}
      </Link>
    </p>
  );
}

/**
 * Remembers the page named by `?next=` (a landing page's "Join for free" sends /sign-up?next=/hub),
 * so the new member lands there once setup is done (BOOKS-A10, user story 1.10).
 */
function useRememberNextPath() {
  const [searchParams] = useSearchParams();
  const next = searchParams.get('next');
  useEffect(() => rememberPathAfterSignUp(next), [next]);
}

/**
 * Renders the page.
 *
 * @returns the sign-up screen
 */
export function SignUpPage() {
  const { t } = useAuthTranslation();
  const { code } = useParams();
  useRememberNextPath();
  const flags = useFeatureFlags();
  // S1-E2-37: until the switches load, grey shapes; never the invitation words by guess.
  const { isKnown, isInviteOnly } = useInviteRule(flags);
  // The waiting list (WAITLIST-1): while on, a code skips the queue and nobody needs one.
  const isWaitlistOn = flags.isOn('waitlist', false);
  const isAdultsOnly = flags.isOn('adults_only', true);
  // The country of the connection (S1-E2-10) and the invite from the address.
  const place = useInviteAndMarket(code, { isInviteOnly, isWaitlistOn, isAdultsOnly });
  const { market, invite, inviteCode, isCodeIgnored } = place;
  const codeUsed = inviteCode;
  // While the waiting list is on, a sign-up without a code joins it (WAITLIST-1).
  const joinsWaitlist = isWaitlistOn && codeUsed === null;
  const loaded = useSignUpContext(codeUsed, market, isWaitlistOn);
  const form = useSignUpForm(loaded, isAdultsOnly);
  const gateReason = inviteGateReason(isInviteOnly && !isWaitlistOn, codeUsed, invite);

  const isSent = form.sentTo !== null;
  const card = isKnown ? (
    <>
      {isSent ? null : (
        <SignUpHeading
          joinsWaitlist={joinsWaitlist}
          hasInvite={codeUsed !== null && gateReason === null}
        />
      )}
      <SignUpCardFlow
        gateReason={gateReason}
        inviteCode={codeUsed}
        isCodeIgnored={isCodeIgnored}
        form={form}
        context={loaded.context}
        legalFailed={loaded.legalFailed}
      />
      {isSent ? null : <HaveAccountLine />}
    </>
  ) : (
    <SignUpCardPlaceholder />
  );
  return (
    <>
      <title>{t('signUp.documentTitle')}</title>
      <JoinBand
        intro={<SignUpIntro isSent={isSent} />}
        card={card}
        cardLabel={t(joinsWaitlist ? 'signUp.waitlist.heading' : 'signUp.heading')}
        isCentred
      />
    </>
  );
}
