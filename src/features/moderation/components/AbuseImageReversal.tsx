/**
 * AbuseImageReversal: "Reverse the decision" on a case about a suspected sexual image of a child (story
 * S1-E10-29; Laura, LEGAL, and Nora, SAFETY, 23 Dec 2026; GDPR art. 5(1)(d) and (e), 17(1) and 19).
 *
 * It is the one place where such a decision is undone, so the picture, the ban, the record and an open
 * appeal always change together. Whoever decided first asks, and another person with the safeguarding
 * permission confirms; alone, one person decides and the log says so. After a reversal the section says
 * what happened, also when the record itself is gone, and asks for the day the police were told.
 * Who shows it: SafeguardingPanel. What it calls: useAbuseImageReversal, ReversalForm, PoliceFirstNotice,
 * PoliceToldForm.
 */
import { useEffect, useRef, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useLocation } from 'react-router';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { errorShownByHook } from '@/lib/errorShownByHook';

import type { AbuseImageReversal as Reversal } from '../api/abuseImageReversal';
import { useAbuseImageReversal } from '../hooks/useAbuseImageReversal';
import { reversalDateTexts } from '../lib/reversalDateTexts';
import { REVERSAL_SECTION_ID } from '../lib/reversalPath';

import { PoliceFirstNotice } from './PoliceFirstNotice';
import { PoliceToldForm } from './PoliceToldForm';
import { ReversalForm } from './ReversalForm';

/** What each part of the section needs. */
interface PartProps {
  reversal: Reversal;
  state: ReturnType<typeof useAbuseImageReversal>;
}

/**
 * While the decision stands: the button, then the form.
 *
 * @returns the button or the form
 */
function StandingDecision({ reversal, state }: PartProps) {
  const { t } = useTranslation('moderation');
  const [isAsking, setIsAsking] = useState(false);
  if (isAsking) {
    return (
      <ReversalForm
        reversal={reversal}
        isBusy={state.isChanging}
        onConfirm={async (outcome, reason) => {
          await state.change({ kind: 'ask', outcome, reason });
          setIsAsking(false);
        }}
        onCancel={() => setIsAsking(false)}
      />
    );
  }
  return (
    <div>
      <Button variant="secondary" onClick={() => setIsAsking(true)}>
        {t('reversal.start')}
      </Button>
    </div>
  );
}

/**
 * While a request waits: who asked and why, with Confirm for another person and Withdraw.
 *
 * @returns the request
 */
function WaitingRequest({ reversal, state }: PartProps) {
  const { t, i18n } = useTranslation('moderation');
  const send = (kind: 'confirm' | 'withdraw') =>
    void state.change({ kind }).catch(errorShownByHook);
  return (
    <div className="flex flex-col gap-3">
      <Notice tone="info">
        {t('reversal.waiting', {
          name: reversal.askedBy ?? t('case.noHandle'),
          when: reversalDateTexts(i18n.language).momentText(reversal.askedAt),
        })}
      </Notice>
      {reversal.outcome !== null && (
        <p className="m-0 text-ink">
          <strong className="font-semibold">{t(`reversal.outcomes.${reversal.outcome}`)}</strong>
          {'. '}
          {t(`reversal.results.${reversal.outcome}`)}
        </p>
      )}
      <p className="m-0 text-ink-muted">{t('reversal.reasonGiven', { reason: reversal.reason })}</p>
      <PoliceFirstNotice reversal={reversal} outcome={reversal.outcome} />
      <ButtonRow>
        {reversal.mayConfirm && (
          <Button disabled={state.isChanging} onClick={() => send('confirm')}>
            {t('reversal.confirm')}
          </Button>
        )}
        <Button variant="secondary" disabled={state.isChanging} onClick={() => send('withdraw')}>
          {t('reversal.withdraw')}
        </Button>
      </ButtonRow>
    </div>
  );
}

/**
 * What the reversal changed, one line each.
 *
 * @returns the list
 */
function WhatChanged({ reversal }: { reversal: Reversal }) {
  const { t } = useTranslation('moderation');
  const { accountOpened, confirmedAlone, keptForPolice, outcome, pictureReturned } = reversal;
  return (
    <ul className="m-0 flex flex-col gap-1 pl-4 text-ink-muted">
      {outcome !== null && <li>{t(`reversal.outcomes.${outcome}`)}.</li>}
      <li>{t(pictureReturned ? 'reversal.picture.returned' : 'reversal.picture.gone')}</li>
      {accountOpened !== null && (
        <li>{t(accountOpened ? 'reversal.account.opened' : 'reversal.account.closed')}</li>
      )}
      {keptForPolice && <li>{t('reversal.keptForPolice')}</li>}
      {confirmedAlone && <li>{t('reversal.doneAlone')}</li>}
    </ul>
  );
}

/**
 * After the reversal: what happened, and the police.
 *
 * @returns the result
 */
function DoneReversal({ reversal, state }: PartProps) {
  const { t, i18n } = useTranslation('moderation');
  const { momentText, dayText } = reversalDateTexts(i18n.language);
  const { policeToTell, policeToldOn, policeWaited } = reversal;
  return (
    <div className="flex flex-col gap-3">
      <p className="m-0 text-ink">
        {t('reversal.done', {
          name: reversal.confirmedBy ?? t('case.noHandle'),
          when: momentText(reversal.confirmedAt),
        })}
      </p>
      <WhatChanged reversal={reversal} />
      <p className="m-0 text-ink-muted">{t('reversal.reasonGiven', { reason: reversal.reason })}</p>
      {policeWaited !== null && (
        <p className="m-0 text-ink-muted">
          {t('reversal.police.waited', { ...policeWaited, date: dayText(policeWaited.until) })}
        </p>
      )}
      {policeToldOn !== null && (
        <p className="m-0 text-ink-muted">
          {t('reversal.police.told', { when: dayText(policeToldOn) })}
        </p>
      )}
      {policeToTell && policeToldOn === null && (
        <PoliceToldForm
          isBusy={state.isChanging}
          onConfirm={(toldOn) => state.change({ kind: 'told_police', toldOn })}
        />
      )}
    </div>
  );
}

/** The part for each state. */
const partFor = { standing: StandingDecision, waiting: WaitingRequest, done: DoneReversal };

/**
 * Renders the section, or nothing for a case that never had a record.
 *
 * @param props.caseId - the case
 * @returns the section, or null
 */
export function AbuseImageReversal({ caseId }: { caseId: string }) {
  const { t } = useTranslation('moderation');
  const { hash } = useLocation();
  const headingRef = useRef<HTMLHeadingElement>(null);
  const state = useAbuseImageReversal(caseId);
  const { reversal } = state;
  const isLinkedHere = hash === `#${REVERSAL_SECTION_ID}` && reversal !== null;

  // A link from Today or a refused change ends here, but the section arrives after the page has loaded, so
  // the browser can't jump to it by itself.
  useEffect(() => {
    if (!isLinkedHere) return;
    headingRef.current?.focus();
    headingRef.current?.scrollIntoView();
  }, [isLinkedHere]);

  if (state.failure !== null) {
    return <Notice tone="error">{t(`failures.${state.failure}`)}</Notice>;
  }
  if (reversal === null) return null;
  const Part = partFor[reversal.state];
  return (
    <section aria-labelledby={REVERSAL_SECTION_ID} className="flex flex-col gap-3">
      <h3
        id={REVERSAL_SECTION_ID}
        ref={headingRef}
        tabIndex={-1}
        className="m-0 type-body font-bold text-ink-heading"
      >
        {t('reversal.heading')}
      </h3>
      {reversal.state !== 'done' && (
        <p className="m-0 type-body text-ink-muted">{t('reversal.intro')}</p>
      )}
      {state.changeFailure !== null && (
        <Notice tone="error">{t(`failures.${state.changeFailure}`)}</Notice>
      )}
      <Part reversal={reversal} state={state} />
    </section>
  );
}
