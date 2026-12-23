/**
 * AdultQuestionNotice: what the reader shows a visitor who isn't logged in instead of a 16+ or
 * 18+ chapter's text (bundle CALM-9m, Robert, 23 Nov 2026, 09:04 UTC; rebuilt in story S1-E10-15).
 *
 * The rule (Robert, 22 Dec 2026, 23:46 UTC): a visitor can only read an Adult work when it is a
 * public-domain classic, after a clear yes or no to "18 or over?"; a member's Adult work is for
 * signed-in members of 18 and over. get_chapter() decides and says it in `adultGate`:
 *   - 'answer': the question with a yes and a no (an Adult classic, and any 16+ work: a visitor
 *     counts as under 16, INDEX-16, Robert, 16 Dec 2026, 18:10 UTC). Yes is kept in this browser
 *     (src/lib/visitorAdult.ts) and sent with the app's requests, so the text then arrives. No
 *     keeps the text closed;
 *   - 'log_in': log in or join free (a member's Adult work);
 *   - 'check_log_in': the same, because the law there asks for an age check, which needs an account.
 * The notice says "For mature readers" and never names the rating. The story's page stays open.
 * Signed-in members never see it: their own age decides.
 * Who uses it: ChapterReaderPage, when get_chapter() answered with an `adultGate`.
 * What it calls next: rememberVisitorSaidAdult(), then TanStack Query refetches every read.
 */
import { useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { Link, useLocation } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { languageAttributes } from '@/lib/text-direction';
import { rememberVisitorSaidAdult } from '@/lib/visitorAdult';

import type { AdultGateAsk, ReaderChapter } from '../api/chapter';
import { useAdultGateTranslation } from '../registerAdultGateTranslations';
import { useMatureGateTranslation } from '../registerMatureGateTranslations';

/** The look of the quiet links under or beside the buttons. */
const QUIET_LINK = buttonClassName({ variant: 'text', size: 'lg' });

/**
 * The end of the log in and join addresses, so the reader comes back to this chapter.
 *
 * @returns "?next=" with this page's address
 */
function useComeBackHere(): string {
  const { pathname } = useLocation();
  return `?next=${encodeURIComponent(pathname)}`;
}

/**
 * The question "18 or over?" with its yes and its no.
 *
 * @param props.writer - the public name of the writer or the classic author
 * @param props.storyAddress - the story's page
 * @returns the question, or the line that the text stays closed once the visitor said no
 */
function AgeQuestion({ writer, storyAddress }: { writer: string; storyAddress: string }) {
  const { t } = useAdultGateTranslation();
  const queryClient = useQueryClient();
  const next = useComeBackHere();
  const [saidNo, setSaidNo] = useState(false);

  /** Keeps the yes, then asks every read again so the chapter arrives with its text. */
  function showChapter() {
    rememberVisitorSaidAdult();
    void queryClient.invalidateQueries();
  }

  if (saidNo) {
    return (
      <>
        {/* role="status": the button that was pressed is gone, so the new line is read out. */}
        <p role="status" className="m-0 type-body text-ink">
          {t('adultGate.declined')}
        </p>
        <Link to={storyAddress} className={buttonClassName({ variant: 'primary', size: 'lg' })}>
          {t('adultGate.backToStory')}
        </Link>
      </>
    );
  }
  return (
    <>
      <p className="m-0 type-body text-ink">{t('adultGate.body', { writer })}</p>
      <div className="flex flex-wrap items-center gap-3">
        <button
          type="button"
          onClick={showChapter}
          className={buttonClassName({ variant: 'primary', size: 'lg' })}
        >
          {t('adultGate.confirm')}
        </button>
        <button
          type="button"
          onClick={() => setSaidNo(true)}
          className={buttonClassName({ variant: 'secondary', size: 'lg' })}
        >
          {t('adultGate.decline')}
        </button>
      </div>
      <Link to={`/sign-in${next}`} className={QUIET_LINK}>
        {t('adultGate.logInInstead')}
      </Link>
    </>
  );
}

/**
 * "Log in or join free": a member's Adult work, or an Adult classic where an age check is due.
 *
 * @param props.needsAgeCheck - true where the law asks for an age check before the work opens
 * @param props.storyAddress - the story's page
 * @returns the sentence with why, and the ways on
 */
function MembersOnly(props: { needsAgeCheck: boolean; storyAddress: string }) {
  const { t } = useAdultGateTranslation();
  const { t: matureT } = useMatureGateTranslation();
  const next = useComeBackHere();
  return (
    <>
      <p className="m-0 type-body text-ink">
        {props.needsAgeCheck
          ? `${matureT('matureGate.lawAsks')} ${matureT('matureGate.logInFirst')}`
          : t('adultGate.membersOnly')}
      </p>
      <div className="flex flex-wrap items-center gap-3">
        <Link
          to={`/sign-in${next}`}
          className={buttonClassName({ variant: 'primary', size: 'lg' })}
        >
          {t('adultGate.logIn')}
        </Link>
        <Link
          to={`/sign-up${next}`}
          className={buttonClassName({ variant: 'secondary', size: 'lg' })}
        >
          {t('adultGate.join')}
        </Link>
      </div>
      {props.needsAgeCheck ? (
        <p className="m-0 type-meta text-ink-muted">{matureT('matureGate.checkAgeMeta')}</p>
      ) : null}
      <Link to={props.storyAddress} className={QUIET_LINK}>
        {t('adultGate.backToStory')}
      </Link>
    </>
  );
}

/**
 * Renders the notice.
 *
 * @param props.chapter - the chapter answer, for the story's title, language, writer and address
 * @param props.gate - what get_chapter() asks before the text opens
 * @returns the story's title as the page's H1, then the question or the ways to log in
 */
export function AdultQuestionNotice(props: { chapter: ReaderChapter; gate: AdultGateAsk }) {
  const { t } = useAdultGateTranslation();
  const { story } = props.chapter;
  const storyAddress = `/s/${story.slug}`;
  return (
    <div className="flex flex-col gap-6">
      <title>{story.title}</title>
      <h1
        {...languageAttributes(story.languageCode)}
        className="m-0 font-heading type-title font-bold break-words text-ink-heading lg:type-display"
      >
        {story.title}
      </h1>
      <section
        aria-labelledby="adult-question-title"
        className="flex max-w-[640px] flex-col items-start gap-4 rounded-card bg-surface p-6"
      >
        <h2 id="adult-question-title" className="m-0 font-heading type-subheading text-ink-heading">
          {t('adultGate.title')}
        </h2>
        {props.gate === 'answer' ? (
          <AgeQuestion writer={story.writer.displayName} storyAddress={storyAddress} />
        ) : (
          <MembersOnly needsAgeCheck={props.gate === 'check_log_in'} storyAddress={storyAddress} />
        )}
      </section>
    </div>
  );
}
