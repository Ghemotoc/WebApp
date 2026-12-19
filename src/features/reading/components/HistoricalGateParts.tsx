/**
 * HistoricalGateParts: what the frosted gate says and asks in front of a classic published as a
 * historical document (story HISTDOC-1, board B25; Robert, 18 Dec 2026, 07:02 UTC "we blur it out
 * and we say that you understand", 07:07 UTC "more descriptive", worded as a waiver; LEGAL checked
 * the copy at 07:11 UTC).
 *
 * MatureGate draws the dialog, the frosted page behind it and "Go back"; these parts replace its
 * sentence and its "I'm 18 or over" answer when the work is a historical document:
 *   - HistoricalGateSentence: the work with its year, the staff-written line on what it argues
 *     for (in the interface language, else English), why we publish it and that we don't endorse
 *     it, then the acceptance line with its link to Terms of use section 16. The copy says "we",
 *     never the product's name (LEGAL: the operator is the legal party).
 *   - HistoricalAnswerActions: "I understand and accept, open it". A member's acceptance is kept
 *     once per account per wording version, with no work named (confirm_historical_document();
 *     GDPR art. 9); a visitor's lasts for this visit only (visitorHistorical.ts) and also answers
 *     the 18+ question every Adult work asks of visitors (visitorAdult.ts).
 * Who calls it: MatureGate, when it is given `historical`.
 * What it calls next: confirmHistoricalDocument() or the visitor helpers, then TanStack Query asks
 * every read again, and the work opens.
 */
import { useMutation, useQueryClient } from '@tanstack/react-query';
import type { ReactNode } from 'react';
import { Trans } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';
import { rememberVisitorSaidAdult } from '@/lib/visitorAdult';
import { rememberVisitorSaidHistorical } from '@/lib/visitorHistorical';

import {
  confirmHistoricalDocument,
  historicalViewLine,
  type HistoricalDocument,
} from '../api/historicalDocument';
import { useHistoricalTranslation } from '../registerHistoricalTranslations';
import { useMatureGateTranslation } from '../registerMatureGateTranslations';

/** Where the acceptance line points: Terms of use, section 16 (the waiver; LEGAL, 18 Dec 2026). */
export const HISTORICAL_TERMS_ADDRESS = '/legal/terms#section-16';

/** What the gate needs to name the work it stands in front of. */
export interface HistoricalGateWork {
  title: string;
  author: string;
  historical: HistoricalDocument;
}

/**
 * The acceptance line, with its link to the Terms.
 *
 * @returns the paragraph
 */
function AcceptanceLine() {
  const { t } = useHistoricalTranslation();
  return (
    <p className="m-0 type-body text-ink">
      <Trans
        t={t}
        i18nKey="historicalGate.acceptance"
        components={{
          terms: <Link to={HISTORICAL_TERMS_ADDRESS} className="text-link underline" />,
        }}
      />
    </p>
  );
}

/**
 * B25: the work, its year and what it argues for, why we publish it, then the acceptance line.
 *
 * @param props - the work's title, author and historical-document facts
 * @returns the two paragraphs
 */
export function HistoricalGateSentence({ title, author, historical }: HistoricalGateWork) {
  const { t, i18n } = useHistoricalTranslation();
  // Board B25: the page follows the interface language, whatever the work's own language.
  const viewLine = historicalViewLine(historical, i18n.language);
  const workKey = historical.year === null ? 'historicalGate.workNoYear' : 'historicalGate.work';
  return (
    <>
      <p className="m-0 type-body text-ink">
        <Trans
          t={t}
          i18nKey={workKey}
          values={{ title, author, year: historical.year }}
          components={{ work: <b className="font-semibold text-ink-heading" /> }}
        />{' '}
        {[viewLine, t('historicalGate.why')].filter((part) => part !== '').join(' ')}
      </p>
      <AcceptanceLine />
    </>
  );
}

/**
 * The acceptance as the record keeps it: the line and the button's words as shown, with no
 * work named (GDPR art. 9: which works a person opens can reveal political opinions).
 *
 * @param t - the reading namespace's translate function
 * @returns the words
 */
function shownWords(t: (key: string) => string): string {
  // The line's link markup is dropped, so the record holds the words the member read.
  const line = t('historicalGate.acceptance').replace(/<\/?terms>/g, '');
  return `${line}\n${t('historicalGate.confirm')}`;
}

/**
 * "I understand and accept, open it": kept for the account (per wording version) or for this
 * visit, then every read is asked again so the work arrives.
 *
 * @param historical - the work's facts, for the wording's version
 * @param isMember - true when someone is signed in
 * @returns the mutation the button runs
 */
function useAcceptAndOpen(historical: HistoricalDocument, isMember: boolean) {
  const queryClient = useQueryClient();
  const { t, i18n } = useHistoricalTranslation();
  return useMutation({
    mutationFn: async () => {
      if (isMember) {
        await confirmHistoricalDocument(await requireClient(), {
          textVersion: historical.textVersion,
          locale: i18n.language,
          shownText: shownWords(t),
        });
        return;
      }
      // A visitor accepts for this visit; every historical document is Adult, so one click also
      // answers the 18+ question and the work opens at once.
      rememberVisitorSaidHistorical();
      rememberVisitorSaidAdult();
    },
    onSuccess: () => queryClient.invalidateQueries(),
  });
}

/**
 * B25: "I understand and accept, open it", "Go back", and how long the acceptance lasts.
 *
 * @param props.historical - the work's facts
 * @param props.goBackButton - MatureGate's "Go back" button
 * @returns the buttons, a plain error when the acceptance couldn't be saved, and the meta line
 */
export function HistoricalAnswerActions(props: {
  historical: HistoricalDocument;
  goBackButton: ReactNode;
}) {
  const { t } = useMatureGateTranslation();
  const { t: historicalT } = useHistoricalTranslation();
  const { userId } = useSession();
  const acceptAndOpen = useAcceptAndOpen(props.historical, userId !== null);
  return (
    <>
      <div className="flex flex-wrap items-start justify-center gap-3">
        <button
          type="button"
          data-main-action
          disabled={acceptAndOpen.isPending}
          onClick={() => acceptAndOpen.mutate()}
          className={buttonClassName({ variant: 'primary', size: 'lg' })}
        >
          {historicalT('historicalGate.confirm')}
        </button>
        {props.goBackButton}
      </div>
      {acceptAndOpen.isError ? (
        <Notice tone="error">{historicalT('historicalGate.saveFailed')}</Notice>
      ) : null}
      <p className="m-0 type-meta text-ink-muted">
        {userId !== null ? t('matureGate.askedOnce') : t('matureGate.askedEachVisit')}
      </p>
    </>
  );
}
