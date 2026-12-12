/**
 * AgeCheckReturnPage: where Yoti sends the person back, /age-check/return (story S1-E2-08, part
 * 08a; board AgeCheck.dc.html, "After the check").
 *
 * Who shows it: the router. Yoti's hosted page (or the stand-in) sends the person here when they
 * finish or cancel; ?cancelled=1 marks a cancel.
 * What it shows: "Checking your age" while the result is on its way (it reads my_age_check()
 * every 2 seconds and stops waiting after a minute), then one of the messages lib/returnOutcome.ts
 * picks, each with its next step, in the card of the lilac joining band (board H10,
 * NEWLOOK-11). The result itself arrives only by Yoti's signed notification,
 * never from this page or its address (criterion 4).
 */
import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useSearchParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { JoinBand } from '@/components/ui/JoinBand';
import { JoinBandTitle } from '@/components/ui/JoinBandTitle';
import { useSession } from '@/features/auth/hooks/useSession';

import type { MyAgeCheck } from '../api/ageCheck';
import { useMyAgeCheck } from '../hooks/useMyAgeCheck';
import { returnOutcome } from '../lib/returnOutcome';
import { useAgeProofTranslation } from '../registerAgeProofTranslations';

import { AgeCheckResultSummary } from './AgeCheckResultSummary';
import { ManualCheckPanel } from './ManualCheckPanel';
import { StartAgeCheckButton } from './StartAgeCheckButton';

/** How often the page reads the check again while waiting. */
const pollEveryMs = 2000;

/** How long the page waits for Yoti's notification before saying the check wasn't finished. */
const giveUpAfterMs = 60_000;

/**
 * A heading with a line under it.
 *
 * @returns the message
 */
function Message({ heading, body }: { heading: string; body: string }) {
  return (
    <div className="flex flex-col gap-2">
      <h2 className="m-0 type-title text-ink-heading">{heading}</h2>
      <p className="m-0 type-body text-ink-muted">{body}</p>
    </div>
  );
}

/**
 * A failed check: "Age not confirmed" with Send proof when proof may be sent (DIDIT-1b, board H10b:
 * the face and the date of birth didn't match, so one document settles it), else try again and
 * the manual check.
 *
 * @returns the message block
 */
function FailedMessage({ check }: { check: MyAgeCheck }) {
  const { t } = useTranslation('account');
  // "Age not confirmed" (board H10b) only after a face that didn't match the date of birth,
  // which opens an age-check ticket by itself; a check that failed for another reason keeps the
  // old message, and the manual check panel below asks for proof once a manual check is open.
  const isFaceMismatch = check.proof?.canSend === true && check.proof.ticketId !== null;
  if (isFaceMismatch) return <NoMatchMessage check={check} />;
  return (
    <>
      <Message
        heading={t('ageCheck.return.failedHeading')}
        body={t('ageCheck.return.failedBody')}
      />
      {check.canStart ? <StartAgeCheckButton label={t('ageCheck.return.tryAgain')} /> : null}
      {/* Still not working: a manual check (part 08b, criterion 7). */}
      <ManualCheckPanel check={check} />
    </>
  );
}

/**
 * The message and next step for one outcome.
 *
 * @param props.check - the person's check
 * @param props.wasCancelled - the person cancelled on Yoti's page
 * @param props.hasWaited - the page stopped waiting
 * @returns the message block
 */
function ReturnMessage(props: { check: MyAgeCheck; wasCancelled: boolean; hasWaited: boolean }) {
  const { t } = useTranslation('account');
  const outcome = returnOutcome(props.check, props.wasCancelled, props.hasWaited);
  if (outcome === 'checking') {
    return (
      <div role="status">
        <Message
          heading={t('ageCheck.return.checkingHeading')}
          body={t('ageCheck.return.checkingBody')}
        />
      </div>
    );
  }
  if (outcome === 'adult' || outcome === 'teen' || outcome === 'teen_with_adult_year') {
    return <PassedMessage check={props.check} offerDocument={outcome === 'teen_with_adult_year'} />;
  }
  if (outcome === 'failed') return <FailedMessage check={props.check} />;
  const stopped = outcome === 'cancelled' ? 'cancelled' : 'notFinished';
  return (
    <>
      <Message
        heading={t(`ageCheck.return.${stopped}Heading`)}
        body={t(`ageCheck.return.${stopped}Body`)}
      />
      <StartAgeCheckButton label={t('ageCheck.return.startAgain')} />
    </>
  );
}

/**
 * "Age not confirmed" (board H10b): what happened in one line, without the estimate, then the
 * proof panel (Send proof, or "Proof received" once sent).
 *
 * @returns the block
 */
function NoMatchMessage({ check }: { check: MyAgeCheck }) {
  const { t } = useAgeProofTranslation();
  return (
    <>
      <div className="flex flex-col gap-2">
        <h2 className="m-0 type-title text-ink-heading">{t('needed.heading')}</h2>
        {check.method === 'facial_estimation' ? (
          <p className="m-0 type-body text-ink-muted">{t('needed.result')}</p>
        ) : null}
      </div>
      <ManualCheckPanel check={check} />
    </>
  );
}

/**
 * A pass: the result, "Continue" home and, for an adult year with only "13 or over", the ID
 * document route to an "18 or over" result (criterion 6).
 *
 * @returns the block
 */
function PassedMessage({ check, offerDocument }: { check: MyAgeCheck; offerDocument: boolean }) {
  const { t } = useTranslation('account');
  return (
    <>
      <AgeCheckResultSummary check={check} />
      {offerDocument ? (
        <div className="flex flex-col gap-3">
          <p className="m-0 text-ink-muted">{t('ageCheck.return.adultYearBody')}</p>
          <StartAgeCheckButton label={t('ageCheck.return.useDocument')} variant="secondary" />
        </div>
      ) : null}
      <Link
        to="/"
        className="inline-flex h-12 items-center self-start rounded-full button-main px-6 type-body font-semibold no-underline"
      >
        {t('ageCheck.continue')}
      </Link>
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the return screen
 */
export function AgeCheckReturnPage() {
  const { t } = useTranslation('account');
  const { userId, isKnown } = useSession();
  const { check, loadFailed } = useMyAgeCheck(pollEveryMs);
  const [searchParams] = useSearchParams();
  const [hasWaited, setHasWaited] = useState(false);
  // Stop waiting after a minute: a closed or expired session never sends a result.
  useEffect(() => {
    const timer = window.setTimeout(() => setHasWaited(true), giveUpAfterMs);
    return () => window.clearTimeout(timer);
  }, []);

  // Board H10 (NEWLOOK-11): the lilac band with "Back from the check." at the left and the
  // card with the outcome at the right.
  const card = (
    <>
      {isKnown && userId === null ? (
        <p className="m-0 type-body text-ink-muted">{t('ageCheck.signedOut')}</p>
      ) : null}
      {loadFailed ? <Notice tone="error">{t('ageCheck.loadFailed')}</Notice> : null}
      {check != null ? (
        <ReturnMessage
          check={check}
          wasCancelled={searchParams.get('cancelled') === '1'}
          hasWaited={hasWaited}
        />
      ) : null}
    </>
  );
  return (
    <>
      <title>{t('ageCheck.return.documentTitle')}</title>
      <JoinBand
        intro={
          <JoinBandTitle
            lines={[t('ageCheck.return.band.title1'), t('ageCheck.return.band.title2')]}
            lead={t('ageCheck.return.band.lead')}
          />
        }
        card={card}
        cardLabel={t('ageCheck.return.documentTitle')}
      />
    </>
  );
}
