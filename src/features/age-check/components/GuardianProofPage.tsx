/**
 * GuardianProofPage: the page a parent or guardian opens from the proof-of-age email,
 * /age-check/guardian#<token> (DIDIT-1b; board H21). The member has no ID of their own, so the
 * parent or guardian sends their own ID and the member's birth certificate, both whole.
 *
 * Who shows it: the router. The token sits after "#", so it never reaches a server log or a
 * Referer header (ADR 0011, as the parent's consent page does).
 * What it calls: fetchGuardianProofRequest() for the member's name and the link's state, then
 * GuardianProofForm, which sends through sendGuardianAgeProof() or declineGuardianAgeProof()
 * (api/ageProof.ts). Works signed out. The member is named by pen name, else @username, never a
 * real name (Robert, 11 Dec 2026, 11:54 UTC). Once the link loads, the page switches to the
 * email's language without saving it anywhere.
 */
import { useEffect, useRef, useState, type ReactNode } from 'react';
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { useLocation } from 'react-router';

import { JoinBand } from '@/components/ui/JoinBand';
import { JoinState } from '@/components/ui/JoinState';
import { Notice } from '@/components/ui/Notice';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { brand } from '@/config/brand';
import { requireClient } from '@/features/account/hooks/useMyNames';

import {
  AgeProofError,
  declineGuardianAgeProof,
  fetchGuardianProofRequest,
  sendGuardianAgeProof,
  type AgeProofFailure,
  type GuardianLinkState,
  type GuardianProofFiles,
  type GuardianProofRequest,
} from '../api/ageProof';
import { useAgeProofTranslation } from '../registerAgeProofTranslations';

import { GuardianProofForm } from './GuardianProofForm';
import { ProofBandIntro } from './ProofBandIntro';

/** Where the page ends: the link's own state, or what this visit did. */
type Ending = GuardianLinkState | 'done';

/**
 * Switches the page to the email's language once, when the link first loads.
 *
 * @param language - the email's language, or null before it loads
 */
function useLinkLanguage(language: 'en' | 'ro' | null | undefined) {
  const { i18n } = useTranslation();
  const hasSwitched = useRef(false);
  useEffect(() => {
    if (hasSwitched.current || language === null || language === undefined) return;
    hasSwitched.current = true;
    if (i18n.language !== language) void i18n.changeLanguage(language);
  }, [language, i18n]);
}

/**
 * The band: the big title and lead at the left, the card at the right.
 *
 * @returns the band
 */
function GuardianBand({
  name,
  heading,
  children,
}: {
  name: string;
  heading: string;
  children: ReactNode;
}) {
  const { t } = useAgeProofTranslation();
  const intro = (
    <ProofBandIntro
      lines={[t('guardian.title1'), t('guardian.title2')]}
      lead={t('guardian.lead', { name, productName: brand.productName })}
      notes={[
        { title: t('guardian.whyTitle'), text: t('guardian.whyText', { name }) },
        { title: t('guardian.deletedTitle'), text: t('guardian.deletedText') },
      ]}
    />
  );
  const card = (
    <>
      {/* A long @username has no break point: let it wrap so a 390 px screen never scrolls sideways. */}
      <h2 className="m-0 type-title text-ink-heading [overflow-wrap:anywhere]">{heading}</h2>
      {children}
    </>
  );
  return <JoinBand intro={intro} card={card} cardLabel={heading} />;
}

/** The heading and words for each way the page can end. */
const endings: Record<Exclude<Ending, 'ok'>, { heading: string; text: string; isDone: boolean }> = {
  done: { heading: 'guardian.doneHeading', text: 'guardian.doneText', isDone: true },
  declined: { heading: 'guardian.declinedHeading', text: 'guardian.declinedText', isDone: true },
  used: { heading: 'guardian.usedHeading', text: 'guardian.usedText', isDone: true },
  expired: { heading: 'guardian.expiredHeading', text: 'guardian.expiredText', isDone: false },
  gone: { heading: 'guardian.goneHeading', text: 'guardian.goneText', isDone: false },
};

/**
 * The card once the link no longer takes files: sent, declined, used, ran out or gone.
 *
 * @returns the band with the state
 */
function EndingCard({ ending, name }: { ending: Exclude<Ending, 'ok'>; name: string }) {
  const { t } = useAgeProofTranslation();
  const words = endings[ending];
  const heading = t(words.heading);
  return (
    <GuardianBand name={name} heading={heading}>
      <JoinState
        icon={words.isDone ? 'check' : 'info'}
        title={heading}
        text={t(words.text, { name })}
        isDone={words.isDone}
      />
    </GuardianBand>
  );
}

/**
 * The working link: the two files, the tick, Send and Not for me.
 *
 * @returns the band with the form, or the ending once the visit finishes
 */
function OpenLink({ token, request }: { token: string; request: GuardianProofRequest }) {
  const { t } = useAgeProofTranslation();
  const name = request.displayName ?? '';
  const [ending, setEnding] = useState<Ending>('ok');
  const [failure, setFailure] = useState<AgeProofFailure | null>(null);
  const [isSending, setIsSending] = useState(false);

  /** Sends both files; a link that ended meanwhile shows its state. */
  async function send(files: GuardianProofFiles) {
    setIsSending(true);
    setFailure(null);
    try {
      const outcome = await sendGuardianAgeProof(await requireClient(), token, files);
      setEnding(outcome.kind === 'sent' ? 'done' : outcome.state);
    } catch (error: unknown) {
      setFailure(error instanceof AgeProofError ? error.failure : 'unavailable');
    } finally {
      setIsSending(false);
    }
  }

  /** "Not for me": ends the link and tells the team. */
  async function decline() {
    setIsSending(true);
    setFailure(null);
    try {
      await declineGuardianAgeProof(await requireClient(), token);
      setEnding('declined');
    } catch {
      setFailure('unavailable');
    } finally {
      setIsSending(false);
    }
  }

  if (ending !== 'ok') return <EndingCard ending={ending} name={name} />;
  return (
    <GuardianBand name={name} heading={t('guardian.heading', { name })}>
      <p className="m-0 type-body text-ink-muted">{t('guardian.intro')}</p>
      <GuardianProofForm
        name={name}
        isSending={isSending}
        failure={failure}
        onSend={(files) => void send(files)}
        onDecline={() => void decline()}
      />
    </GuardianBand>
  );
}

/**
 * Picks what the page shows for the link.
 *
 * @returns a wait, an error, the form or the link's state
 */
function GuardianProofBody({ token }: { token: string }) {
  const { t } = useAgeProofTranslation();
  const request = useQuery({
    queryKey: ['age-proof', 'guardian', token],
    queryFn: async () => fetchGuardianProofRequest(await requireClient(), token),
    enabled: token !== '',
    retry: false,
  });
  useLinkLanguage(request.data?.language);
  if (token === '') return <Notice tone="error">{t('guardian.noToken')}</Notice>;
  if (request.isError) return <Notice tone="error">{t('guardian.loadFailed')}</Notice>;
  if (request.data === undefined) return <PagePlaceholder shape="text" isInsidePage />;
  const { state, displayName } = request.data;
  if (state !== 'ok') return <EndingCard ending={state} name={displayName ?? ''} />;
  return <OpenLink token={token} request={request.data} />;
}

/**
 * Renders the page.
 *
 * @returns the parent's or guardian's proof-of-age screen
 */
export function GuardianProofPage() {
  const { t } = useAgeProofTranslation();
  const token = useLocation().hash.replace(/^#/, '');
  return (
    <>
      <title>{t('guardian.documentTitle')}</title>
      <GuardianProofBody token={token} />
    </>
  );
}
