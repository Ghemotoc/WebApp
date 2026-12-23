/**
 * ParentAnswerPage: the page a parent or guardian opens from the email, screen 2.4, right side
 * (story S1-E2-03, criteria 2, 3 and 5; board ParentConsent.dc.html).
 *
 * Who shows it: the router, at /parent-consent/answer. The link is /parent-consent/answer#<token>:
 * the token sits after "#", so it never reaches a server log or a Referer header (ADR 0011).
 * What it shows, from useConsentRequest(token):
 * - a waiting request: who asked, ParentAnswerDetails, then ParentAnswerForm;
 * - an answered one: ParentAnswerOutcome (with "Withdraw my consent" after a yes);
 * - a link that no longer works: "This link no longer works".
 * Works signed out. Once the request loads, the page switches to the email's language (without
 * saving it anywhere), so the parent reads what the child chose for them; the language menu
 * still changes it. Plain page: no doodles.
 */
import { useEffect, useRef, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { useLocation } from 'react-router';

import { JoinBand } from '@/components/ui/JoinBand';
import { JoinBandTitle } from '@/components/ui/JoinBandTitle';
import { Notice } from '@/components/ui/Notice';
import { brand } from '@/config/brand';

import type { ConsentRequestDetails } from '../api/parentConsent';
import { useConsentRequest } from '../hooks/useConsentRequest';

import { ContactLine } from './ContactLine';
import { ParentAnswerDetails } from './ParentAnswerDetails';
import { ParentAnswerForm } from './ParentAnswerForm';
import { ParentAnswerOutcome } from './ParentAnswerOutcome';
import { errorShownByHook } from '@/lib/errorShownByHook';
import { interfaceLanguageOf } from '@/schemas/interfaceLanguages';
import { useParentConsentTranslation } from '../registerParentConsentTranslations';

/** useConsentRequest's result, passed down once. */
type ConsentState = ReturnType<typeof useConsentRequest>;

/**
 * Switches the page to the email's language once, when the request first loads.
 *
 * @param request - the loaded request, or null and undefined before that
 */
function useRequestLanguage(request: ConsentRequestDetails | null | undefined) {
  const { i18n } = useTranslation();
  const hasSwitched = useRef(false);
  useEffect(() => {
    if (hasSwitched.current || request === null || request === undefined) return;
    hasSwitched.current = true;
    if (i18n.language !== request.language) void i18n.changeLanguage(request.language);
  }, [request, i18n]);
}

/**
 * The page's card, with the heading the state needs.
 *
 * @returns the card
 */
function AnswerCard({ heading, children }: { heading: string; children: ReactNode }) {
  const { t } = useParentConsentTranslation();
  // Board H12 (NEWLOOK-11): the lilac band, "A yes from a parent." at the left and the card at
  // the right. Only one state's card shows at a time, so each draws the whole band.
  const card = (
    <>
      <h2 className="m-0 type-title text-ink-heading">{heading}</h2>
      {children}
      <ContactLine />
    </>
  );
  return (
    <JoinBand
      intro={
        <JoinBandTitle
          lines={[t('parent.band.title1'), t('parent.band.title2')]}
          lead={t('parent.band.lead', { productName: brand.productName })}
        />
      }
      card={card}
      cardLabel={heading}
    />
  );
}

/**
 * A waiting request: who asked, the details, then the answer.
 *
 * @returns the card
 */
function WaitingCard({ state, request }: { state: ConsentState; request: ConsentRequestDetails }) {
  const { t } = useParentConsentTranslation();
  const intro = t('parent.intro', {
    email: request.writerEmail,
    handle: request.handle,
    year: request.birthYear ?? '',
  });
  return (
    <AnswerCard heading={t('parent.heading')}>
      <p className="m-0 text-ink-muted">{intro}</p>
      <ParentAnswerDetails request={request} />
      <ParentAnswerForm
        deadline={request.deadline}
        isAnswering={state.isAnswering}
        failure={state.answerFailure}
        onAnswer={(decision, isGuardian, allowSpotlight) => {
          void state
            .answer({
              token: state.token,
              decision,
              language: request.language,
              isGuardian,
              allowSpotlight,
            })
            .catch(errorShownByHook);
        }}
      />
    </AnswerCard>
  );
}

/**
 * The card for a link that no longer works.
 *
 * @returns the card
 */
function GoneCard() {
  const { t } = useParentConsentTranslation();
  return (
    <AnswerCard heading={t('parent.goneHeading')}>
      <p className="m-0 text-ink-muted">{t('parent.goneBody')}</p>
    </AnswerCard>
  );
}

/**
 * The card for an answered request.
 *
 * @returns the card
 */
function AnsweredCard({ state, request }: { state: ConsentState; request: ConsentRequestDetails }) {
  const { t, i18n } = useParentConsentTranslation();
  return (
    <AnswerCard heading={t('parent.documentTitle')}>
      <ParentAnswerOutcome
        request={request}
        isAnswering={state.isAnswering}
        failure={state.answerFailure}
        onWithdraw={() => {
          const language = interfaceLanguageOf(i18n.language);
          void state
            .answer({
              token: state.token,
              decision: 'withdraw',
              language,
              isGuardian: false,
              allowSpotlight: false,
            })
            .catch(errorShownByHook);
        }}
      />
    </AnswerCard>
  );
}

/**
 * Picks the card for where the request stands.
 *
 * @returns the card, a wait or an error
 */
function ParentAnswerBody({ state }: { state: ConsentState }) {
  const { t } = useParentConsentTranslation();
  if (state.loadFailed) return <Notice tone="error">{t('loadFailed')}</Notice>;
  if (state.request === undefined)
    return <p className="m-0 text-ink-muted">{t('parent.loading')}</p>;
  if (state.request === null) return <GoneCard />;
  if (state.request.status === 'waiting')
    return <WaitingCard state={state} request={state.request} />;
  return <AnsweredCard state={state} request={state.request} />;
}

/**
 * Renders the page.
 *
 * @returns the parent's consent screen
 */
export function ParentAnswerPage() {
  const { t } = useParentConsentTranslation();
  const token = useLocation().hash.replace(/^#/, '');
  const state = useConsentRequest(token);
  useRequestLanguage(state.request);
  return (
    <>
      <title>{t('parent.documentTitle')}</title>
      <ParentAnswerBody state={state} />
    </>
  );
}
