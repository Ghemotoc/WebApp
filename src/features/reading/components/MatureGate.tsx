/**
 * MatureGate: the box that shows before an Adult work flagged as mature content opens (story
 * MATURE-1, boards B23 and B23b; Robert asked for it on 16 Dec 2026, 18:07 UTC, and approved it
 * at 18:15 UTC "blur in a frosted way the page").
 *
 * A native modal <dialog> over the page. The page behind it stays, frosted by the dialog's
 * backdrop (`.tmc-mature-gate::backdrop` in index.css, the one blur the new look keeps) so none
 * of it can be read, and the page can't scroll while it is open (showModal makes the rest inert).
 * There is no close cross: "Go back" ("No, go back" under the question) returns to the page the
 * reader came from, and Escape does the same. What the box asks depends on `gate`:
 *   - 'answer' (B23): "I'm 18 or over, open it". A member's answer is kept once for the account
 *     (confirm_mature_content()); a visitor's is kept for this visit only (visitorMature.ts),
 *     together with the 18 or over answer the 18+ rating asks of visitors (visitorAdult.ts).
 *   - 'age_check' (B23b): where the law asks for a real age check, "Check age" opens Didit.
 *   - 'log_in' (B23b, visitor): log in or join first, then the check.
 * A classic published as a historical document (HISTDOC-1, board B25) uses the same gate with its
 * own title, sentence and "I understand and accept, open it" (HistoricalGateParts).
 * The work's text is never loaded while the gate stands: get_chapter() sends none.
 * Who shows it: StoryPage and ChapterReaderPage, when the answer carries `matureGate`.
 * What it calls next: confirmMatureContent() or the visitor helpers, then TanStack Query asks
 * every read again, and the page opens.
 */
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useEffect, useRef } from 'react';
import { Trans } from 'react-i18next';
import { Link, useLocation, useNavigate } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { requireClient } from '@/features/account/hooks/useMyNames';
import { StartAgeCheckButton } from '@/features/age-check/components/StartAgeCheckButton';
import { useSession } from '@/features/auth/hooks/useSession';
import { rememberVisitorSaidAdult } from '@/lib/visitorAdult';
import { rememberVisitorSaidMature } from '@/lib/visitorMature';

import { historicalDocumentOf } from '../api/historicalDocument';
import { confirmMatureContent, type MatureGateAsk } from '../api/matureGate';

import { useHistoricalTranslation } from '../registerHistoricalTranslations';
import { useMatureGateTranslation } from '../registerMatureGateTranslations';
import { HistoricalAnswerActions, HistoricalGateSentence } from './HistoricalGateParts';

/** What the gate needs to say which work it stands in front of. */
export interface MatureGateProps {
  gate: Exclude<MatureGateAsk, null>;
  title: string;
  /** The writer's or the classic author's public name. */
  author: string;
  /** The writer's own content note, or an empty text when there is none. */
  contentNote: string;
  /**
   * HISTDOC-1: the story's historical_document as the database sent it, set when the work is a
   * historical document; the gate then says so (board B25). Read with historicalDocumentOf().
   */
  historical?: unknown;
}

/**
 * Opens the native dialog as soon as it is drawn, and puts the focus on its main button.
 *
 * @returns the ref for the <dialog>
 */
function useOpenOnDraw() {
  const dialogRef = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    const dialog = dialogRef.current;
    if (dialog === null || dialog.open) return;
    // jsdom has no showModal; the tests still read the box through its open attribute.
    if (typeof dialog.showModal === 'function') dialog.showModal();
    else dialog.setAttribute('open', '');
    dialog.querySelector<HTMLElement>('[data-main-action]')?.focus();
  }, []);
  return dialogRef;
}

/**
 * "Go back": the page the reader came from, or the home page when this was the first page.
 *
 * @returns the function the button and Escape call
 */
function useGoBack(): () => void {
  const navigate = useNavigate();
  const location = useLocation();
  return () => {
    // React Router numbers the pages of this visit; key 'default' is the first one opened.
    if (location.key === 'default') void navigate('/');
    else void navigate(-1);
  };
}

/**
 * The answer "I'm 18 or over, open it": kept for the account or for this visit, then every read
 * is asked again so the work arrives.
 *
 * @param isMember - true when someone is signed in
 * @returns the mutation the button runs
 */
function useOpenWork(isMember: boolean) {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async () => {
      if (isMember) {
        await confirmMatureContent(await requireClient());
        return;
      }
      // A visitor answers for this visit; an Adult work also asks the 18+ question, so one click
      // answers both and the work opens at once.
      rememberVisitorSaidMature();
      rememberVisitorSaidAdult();
    },
    onSuccess: () => queryClient.invalidateQueries(),
  });
}

/**
 * The quiet button every ask ends with: "Go back", or the question's own no.
 *
 * @param props.onGoBack - leaves the work
 * @param props.label - the words, when they aren't "Go back"
 * @returns the button
 */
function GoBackButton({ onGoBack, label }: { onGoBack: () => void; label?: string }) {
  const { t } = useMatureGateTranslation();
  return (
    <button
      type="button"
      onClick={onGoBack}
      className={buttonClassName({ variant: 'secondary', size: 'lg' })}
    >
      {label ?? t('matureGate.goBack')}
    </button>
  );
}

/**
 * B23: "I'm 18 or over, open it", "No, go back" (a clear yes and no: Robert, 22 Dec 2026, 23:46
 * UTC; S1-E10-15) and how long the answer lasts.
 *
 * @param props.onGoBack - "Go back"
 * @returns the buttons, a plain error when the answer couldn't be saved, and the meta line
 */
function AnswerActions({ onGoBack }: { onGoBack: () => void }) {
  const { t } = useMatureGateTranslation();
  const { userId } = useSession();
  const openWork = useOpenWork(userId !== null);
  return (
    <>
      <div className="flex flex-wrap items-start justify-center gap-3">
        <button
          type="button"
          data-main-action
          disabled={openWork.isPending}
          onClick={() => openWork.mutate()}
          className={buttonClassName({ variant: 'primary', size: 'lg' })}
        >
          {t('matureGate.confirm')}
        </button>
        <GoBackButton onGoBack={onGoBack} label={t('matureGate.decline')} />
      </div>
      {openWork.isError ? <Notice tone="error">{t('matureGate.saveFailed')}</Notice> : null}
      <p className="m-0 type-meta text-ink-muted">
        {userId !== null ? t('matureGate.askedOnce') : t('matureGate.askedEachVisit')}
      </p>
    </>
  );
}

/**
 * B23b, signed in: "Check age" opens Didit, then "Go back".
 *
 * @param props.onGoBack - "Go back"
 * @returns the buttons and the line on what the check keeps
 */
function AgeCheckActions({ onGoBack }: { onGoBack: () => void }) {
  const { t } = useMatureGateTranslation();
  return (
    <>
      <div className="flex flex-wrap items-start justify-center gap-3">
        <StartAgeCheckButton label={t('matureGate.checkAge')} />
        <GoBackButton onGoBack={onGoBack} />
      </div>
      <p className="m-0 type-meta text-ink-muted">{t('matureGate.checkAgeMeta')}</p>
    </>
  );
}

/**
 * B23b, visitor: log in or join first (the check belongs to an account), then "Go back".
 *
 * @param props.onGoBack - "Go back"
 * @returns the links and the line on what the check keeps
 */
function LogInActions({ onGoBack }: { onGoBack: () => void }) {
  const { t } = useMatureGateTranslation();
  // After logging in or joining, the member comes back to this work.
  const { pathname } = useLocation();
  const next = `?next=${encodeURIComponent(pathname)}`;
  return (
    <>
      <div className="flex flex-wrap items-start justify-center gap-3">
        <Link
          to={`/sign-in${next}`}
          data-main-action
          className={buttonClassName({ variant: 'primary', size: 'lg' })}
        >
          {t('matureGate.logIn')}
        </Link>
        <Link
          to={`/sign-up${next}`}
          className={buttonClassName({ variant: 'secondary', size: 'lg' })}
        >
          {t('matureGate.join')}
        </Link>
        <GoBackButton onGoBack={onGoBack} />
      </div>
      <p className="m-0 type-meta text-ink-muted">{t('matureGate.checkAgeMeta')}</p>
    </>
  );
}

/**
 * The sentence under the title: the work, the writer's note, "adults only" and, where the law
 * asks for a check, why.
 *
 * @param props - the gate's props
 * @returns the paragraph
 */
function GateSentence({ gate, title, author, contentNote }: MatureGateProps) {
  const { t } = useMatureGateTranslation();
  const parts = [contentNote.trim(), t('matureGate.adultsOnly')];
  if (gate !== 'answer') parts.push(t('matureGate.lawAsks'));
  if (gate === 'log_in') parts.push(t('matureGate.logInFirst'));
  return (
    <p className="m-0 type-body text-ink">
      <Trans
        t={t}
        i18nKey="matureGate.work"
        values={{ title, author }}
        components={{ work: <b className="font-semibold text-ink-heading" /> }}
      />{' '}
      {parts.filter((part) => part !== '').join(' ')}
    </p>
  );
}

/**
 * What the gate says under its title: the historical document's sentence (B25) or the mature one.
 *
 * @param props - the gate's props
 * @returns the sentence
 */
function GateWords(props: MatureGateProps) {
  const { t } = useMatureGateTranslation();
  const historical = historicalDocumentOf(props.historical ?? null);
  if (historical === null) return <GateSentence {...props} />;
  // Where the law asks for an age check first (B23b), the reader is told so after the B25 words.
  const ageCheckLines = [t('matureGate.lawAsks')];
  if (props.gate === 'log_in') ageCheckLines.push(t('matureGate.logInFirst'));
  return (
    <>
      <HistoricalGateSentence title={props.title} author={props.author} historical={historical} />
      {props.gate !== 'answer' ? (
        <p className="m-0 type-body text-ink">{ageCheckLines.join(' ')}</p>
      ) : null}
    </>
  );
}

/**
 * Renders the gate.
 *
 * @returns the open modal dialog over the page
 */
export function MatureGate(props: MatureGateProps) {
  const { t } = useMatureGateTranslation();
  const { t: historicalT } = useHistoricalTranslation();
  const dialogRef = useOpenOnDraw();
  const goBack = useGoBack();
  const historical = historicalDocumentOf(props.historical ?? null);
  const asksAcceptance = historical !== null && props.gate === 'answer';

  return (
    <dialog
      ref={dialogRef}
      aria-labelledby="mature-gate-title"
      // Escape fires cancel: it goes back instead of leaving the work open behind a closed box.
      onCancel={(event) => {
        event.preventDefault();
        goBack();
      }}
      className="tmc-mature-gate m-auto w-[min(560px,calc(100vw-32px))] rounded-dialog border border-border bg-page p-10 text-center text-ink shadow-dialog"
    >
      <div className="flex flex-col items-center gap-4">
        <ActionIcon name="shield" size={32} className="text-ink-heading" />
        <h2 id="mature-gate-title" className="m-0 font-heading type-title text-ink-heading">
          {historical !== null ? historicalT('historicalGate.title') : t('matureGate.title')}
        </h2>
        <GateWords {...props} />
        {asksAcceptance ? (
          <HistoricalAnswerActions
            historical={historical}
            goBackButton={<GoBackButton onGoBack={goBack} />}
          />
        ) : null}
        {props.gate === 'answer' && !asksAcceptance ? <AnswerActions onGoBack={goBack} /> : null}
        {props.gate === 'age_check' ? <AgeCheckActions onGoBack={goBack} /> : null}
        {props.gate === 'log_in' ? <LogInActions onGoBack={goBack} /> : null}
      </div>
    </dialog>
  );
}
