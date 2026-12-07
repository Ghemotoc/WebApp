/**
 * ParagraphThread: the comments on one paragraph, opened from its count in the margin (story
 * S1-E6-06; the simplified design, bundle CALM-5, design handover Step 4, "Comments on a
 * paragraph"; boards New-Reader and New-PhoneReader; design system ParagraphComments).
 *
 * Board B03-ReaderComments (the kit's `.notes`, NEWLOOK-5b; it replaces the 20 Nov 2026 head with
 * no title): a box with "12 notes" and a square Close (×), the paragraph's opening words in a yellow
 * box, then the notes as chat bubbles (the writer's raspberry on the right, each with "Reply · 31
 * likes · Report" inside), and "Add a note · up to 500 characters" with the box and the main Post
 * note. The thread for an earlier version lists the comments left on paragraphs the writer
 * has since changed: its head says so in words, and it has no box, as there is no paragraph left
 * to comment on. Escape and Close shut it and hand focus back to what opened it.
 * Where it sits: from 1024 px in the reader's panel column, as a box that takes focus when the
 * reader opened it (it sits away from its button); below that in the reader's bottom sheet, which
 * is the box itself. LazyParagraphThread decides which.
 * data-paragraph-thread tells the copy protection and the "Share quote" bar that these are
 * readers' words, not the writer's.
 * While the writer has paused new comments, the box at the foot gives way to the same line as
 * under the chapter ("New comments are paused until …") and Reply is hidden (bundle CALM-8; the
 * design handover's Step 4, points 6 and 7); the comments already there can still be read.
 * READER-SELECT (boards B12 to B14): the panel is one per stanza, grouped (ParagraphThreadGroups),
 * and can open at chosen words: new words show in the yellow box with only the field under them
 * (B14), underlined words open their group with "Add a note on “…” · Whole stanza instead" above
 * the field (B13; PassageTarget). "Choose lines" ("Choose sentences" in
 * prose) turns the stanza into tick boxes for keyboard and screen reader users (LinePicker).
 * Who uses it: ParagraphCommentMarker and EarlierVersionComments (src/features/reading/), through
 * LazyParagraphThread, which fetches this file only when a reader opens a thread.
 * What it calls: useParagraphComments → paragraph_comments(); CommentItem (each comment, with its
 * replies, reactions and Report button); CommentComposer (posting on the paragraph);
 * CommentsPausedLine (during a pause).
 */
import { useContext, useEffect, useRef, useState, type RefObject } from 'react';

import { Notice } from '@/components/ui/Notice';
import { PlaceholderComments } from '@/components/ui/PlaceholderComments';
import type { ChapterAddress } from '@/features/reading/api/likes';
import type { CommentPart, ParagraphPlace } from '@/features/reading/api/paragraphComments';
import { ParagraphCommentsContext } from '@/features/reading/lib/paragraphCommentsContext';
import { runningPauseEnd } from '@/lib/comment-pause';

import type { CommentQuote } from '../api/comments';
import type { ParagraphThread as ParagraphThreadData } from '../api/paragraphComments';
import { composerKey, partKey, quoteForReading, quoteOfPart } from '../lib/commentParts';

import { useParagraphComments } from '../hooks/useParagraphComments';
import { useCommentLimit } from '../hooks/useCommentLimit';
import { useCommentsTranslation } from '../registerCommentsTranslations';

import { CommentComposer } from './CommentComposer';
import { CommentItem } from './CommentItem';
import { CommentsPausedLine } from './CommentsPausedLine';
import { LinePicker } from './LinePicker';
import { ParagraphThreadGroups } from './ParagraphThreadGroups';
import { PassageTarget, WholeInsteadButton } from './PassageTarget';

/** What the thread needs. */
export interface ParagraphThreadProps {
  /** The element's ID, which the marker's aria-controls names. */
  id: string;
  address: ChapterAddress;
  place: ParagraphPlace;
  /** Shuts the thread; the opener puts focus back on itself. */
  onClose: () => void;
  /** True in the panel column beside the paper (from 1024 px); false under the paragraph. */
  isInSidePanel?: boolean;
  /** True when the thread should take focus as it opens (the panel column, opened by the reader). */
  takesFocus?: boolean;
  /** The paragraph's opening words, ending in an ellipsis, for the head (not for 'earlier'). */
  openingWords?: string;
  /** The words the panel is open at (READER-SELECT), or null for the whole stanza. */
  quote?: CommentQuote | null;
}

/**
 * The box in the panel column (board B03, the kit's `.notes`): the box colour, the 16 px corner,
 * 20 px inside, 12 px between its parts; no glass anywhere in the new look.
 */
const sidePanelCard = 'flex flex-col gap-3 rounded-card bg-surface p-5 outline-none';

/** In the bottom sheet the sheet is the box, so the thread adds only its gaps and the focus rule. */
const sheetCard = 'flex flex-col gap-3 outline-none';

/** The head's Close (board B03, the kit's `.xb`): a 36 px quiet square button with the ×. */
const closeButton =
  'inline-flex size-9 shrink-0 cursor-pointer items-center justify-center rounded-field border border-control-border bg-field text-ink-heading hover:bg-tint';

/** The × in Close, 18 px. */
function CloseMark() {
  return (
    <svg aria-hidden="true" viewBox="0 0 18 18" width="18" height="18" fill="none">
      <path
        d="M4.5 4.5l9 9M13.5 4.5l-9 9"
        stroke="currentColor"
        strokeWidth="1.6"
        strokeLinecap="round"
      />
    </svg>
  );
}

/** What the head needs. */
interface ThreadHeadProps {
  place: ParagraphPlace;
  /** The paragraph's opening words, or undefined for the earlier version. */
  openingWords: string | undefined;
  /** The earlier version's comment count, once loaded. */
  total: number | null;
  /** How the stanza's head reads when it has chosen words (boards B13 and B14), or null. */
  partsHead: PartsHead | null;
  onClose: () => void;
}

/** The head of a stanza with chosen words (boards B13 and B14). */
interface PartsHead {
  /** True when one of the notes here is the writer's: "The writer answered here." */
  isAnswered: boolean;
  /** New words the reader just chose (B14), shown in the yellow box; null otherwise. */
  newWords: string | null;
}

/**
 * The head: "12 notes" with Close at the far end, then the paragraph's opening words in a yellow
 * box (board B03). A stanza with chosen words reads "Stanza 2 · 5 notes" with "The writer answered
 * here." under it, and the yellow box holds only new words (boards B13 and B14). The earlier
 * version's thread says so in words instead of a quote.
 *
 * @returns the head
 */
function ThreadHead({ place, openingWords, total, partsHead, onClose }: ThreadHeadProps) {
  const { t } = useCommentsTranslation();
  const isPoem = useContext(ParagraphCommentsContext)?.isPoem ?? false;
  const quoteWords = partsHead === null ? openingWords : partsHead.newWords;
  return (
    <>
      <div className="flex items-center justify-between gap-3">
        <p className="m-0 min-w-0 font-heading type-subheading font-semibold text-ink-heading">
          {threadTitle({ place, total, isNumbered: partsHead !== null, isPoem }, t)}
        </p>
        <button
          type="button"
          aria-label={t('paragraph.close')}
          onClick={onClose}
          className={closeButton}
        >
          <CloseMark />
        </button>
      </div>
      {partsHead?.isAnswered === true && (
        <p className="m-0 type-meta text-ink-muted">{t('paragraph.writerAnswered')}</p>
      )}
      {place !== 'earlier' && quoteWords !== undefined && quoteWords !== null && (
        <blockquote className="m-0 rounded-field bg-card-yellow px-3 py-2 font-story type-body text-ink">
          {/* The two-line clamp sits on the words, not the padded box, so no third line peeks out. */}
          {/* The quote marks come from the locale: „…” in Romanian, “…” in English (CLAUDE.md rule 4). */}
          <span className="tmc-thread-quote">
            {t('paragraph.quotedWords', { words: quoteWords })}
          </span>
        </blockquote>
      )}
    </>
  );
}

/** What the title needs. */
interface TitleFacts {
  place: ParagraphPlace;
  /** How many, once loaded. */
  total: number | null;
  /** True to put the stanza's number first (boards B13 and B14). */
  isNumbered: boolean;
  isPoem: boolean;
}

/**
 * The head's title: "12 notes" (board B03), "Stanza 2 · 5 notes" (B13), "Notes" until the count
 * is in, or the earlier version's "3 comments on an earlier version".
 *
 * @param facts - the place, the count and how to name it
 * @param t - the comments texts
 * @returns the title
 */
function threadTitle(
  facts: TitleFacts,
  t: (key: string, values?: Record<string, unknown>) => string,
): string {
  const { place, total } = facts;
  if (place === 'earlier') {
    return total === null
      ? t('paragraph.earlierLabel')
      : t('paragraph.earlierTitle', { count: total });
  }
  const notes =
    total === null ? t('paragraph.notesTitleLoading') : t('paragraph.notesTitle', { count: total });
  if (!facts.isNumbered) return notes;
  const name = t(facts.isPoem ? 'paragraph.stanzaNumber' : 'paragraph.paragraphNumber', {
    number: place,
  });
  return `${name} · ${notes}`;
}

/**
 * Closes the thread on Escape anywhere inside it, as Close does (the opener takes focus back), and
 * gives it focus as it opens when asked to.
 *
 * @param sectionRef - the thread's section
 * @param onClose - shuts the thread
 * @param takesFocus - true to move focus into the thread once, as it opens
 */
function useThreadKeyboard(
  sectionRef: RefObject<HTMLElement | null>,
  onClose: () => void,
  takesFocus: boolean,
) {
  // Step 1: Escape closes. A native listener, as the section itself isn't a control.
  useEffect(() => {
    const section = sectionRef.current;
    if (section === null) return;
    function closeOnEscape(event: KeyboardEvent) {
      if (event.key !== 'Escape') return;
      event.stopPropagation();
      onClose();
    }
    section.addEventListener('keydown', closeOnEscape);
    return () => section.removeEventListener('keydown', closeOnEscape);
  }, [sectionRef, onClose]);
  // Step 2: in the panel column the thread sits away from its button, so a reader who opened it
  // is taken into it (WCAG 2.4.3, focus order); preventScroll keeps the text where it is. The
  // flag is read once, as the thread opens: a later change must not pull focus back in.
  const takesFocusAtOpen = useRef(takesFocus);
  useEffect(() => {
    if (takesFocusAtOpen.current) sectionRef.current?.focus({ preventScroll: true });
  }, [sectionRef]);
}

/**
 * When the writer's pause of new comments ends, while it runs (CALM-8). The thread was read a
 * little while ago, so a pause that has ended since counts as none.
 *
 * @param thread - the thread, or null while it loads
 * @returns the end, or null when no pause runs (or the thread hasn't loaded)
 */
function pauseEndOf(thread: ParagraphThreadData | null): Date | null {
  if (thread === null) return null;
  return runningPauseEnd(thread.pause.pausedUntil, new Date());
}

/** What the foot of the thread needs. */
interface ThreadFootProps extends Pick<ParagraphThreadProps, 'address' | 'place'> {
  thread: ParagraphThreadData | null;
  /** When the writer's pause of new comments ends, while it runs (CALM-8); otherwise null. */
  pauseEnd: Date | null;
  /** What the field posts on: chosen words, or null for the whole stanza (READER-SELECT). */
  quote: CommentQuote | null;
  /** True while Choose lines is on: the field says "Comment on these lines". */
  isPicking: boolean;
  /** True when the words are a new selection, so the field takes the focus as it appears. */
  isNewSelection: boolean;
  /** Turns Choose lines on, or off again with "Whole stanza instead". */
  onPicking: (isPicking: boolean) => void;
  /** After a comment on ticked lines posts: the tick boxes give way to the comments again. */
  onPosted: () => void;
}

/**
 * What closes the thread: the box to comment on the paragraph, or a note saying why there is
 * none (an earlier version: the paragraph has changed since; a pause of new comments, CALM-8; or
 * a followers-only story, MUST-1a).
 *
 * @returns the composer, the paused line or the note
 */
function ThreadFoot(props: ThreadFootProps) {
  const { address, place, thread, pauseEnd } = props;
  const { t } = useCommentsTranslation();
  // CALM-8: true once the writer's "Resume now" has worked; the box that comes back in place of
  // the line then takes the focus, so the writer isn't left on a button that has gone.
  const [hasResumed, setHasResumed] = useState(false);
  if (place === 'earlier') {
    return <p className="m-0 type-body text-ink-muted">{t('paragraph.earlierNote')}</p>;
  }
  // CALM-8: the same line as under the chapter, where the box was; nobody can post during a pause.
  if (thread !== null && pauseEnd !== null) {
    return (
      <CommentsPausedLine
        address={address}
        end={pauseEnd}
        canResume={thread.pause.canResume}
        onResumed={() => setHasResumed(true)}
      />
    );
  }
  // MUST-1a: on a followers-only story, someone who doesn't follow the writer sees why. Until the
  // thread loads, the box shows; the database refuses a comment it mustn't take.
  if (thread !== null && !thread.audienceAllowsMe) {
    return <p className="m-0 type-body text-ink-muted">{t('section.followersOnly')}</p>;
  }
  return <ThreadComposer {...props} place={place} hasResumed={hasResumed} />;
}

/**
 * What the box says about its words: new words carry their own label and "Whole stanza instead"
 * beside Post note (board B14); underlined words keep the label for screen readers only, as the
 * line above says it (B13); otherwise the label of fieldLabel().
 *
 * @param props - the foot's props
 * @param limit - the note's limit, formatted
 * @returns the label, whether it is hidden and what sits beside Post note
 */
function useComposerWords(props: ThreadFootProps, limit: string) {
  const { t } = useCommentsTranslation();
  const isPoem = useContext(ParagraphCommentsContext)?.isPoem ?? false;
  const { quote, isPicking } = props;
  const isNewWords = quote !== null && props.isNewSelection && !isPicking;
  if (isNewWords) {
    return {
      isNewWords,
      label: t('part.addNoteOnWords', { limit }),
      isLabelHidden: false,
      footAside: <WholeInsteadButton onPress={() => props.onPicking(false)} />,
    };
  }
  const label = fieldLabel(quote, isPicking, isPoem, t);
  return { isNewWords, label, isLabelHidden: quote !== null && !isPicking, footAside: undefined };
}

/**
 * The box at the foot: the line saying what the comment will be on, then the field (boards B13
 * and B14).
 *
 * @returns the line and the composer
 */
function ThreadComposer(props: ThreadFootProps & { place: number; hasResumed: boolean }) {
  const { address, place, quote, isPicking } = props;
  const { i18n } = useCommentsTranslation();
  const limit = new Intl.NumberFormat(i18n.language).format(useCommentLimit(true));
  const words = useComposerWords(props, limit);
  return (
    <div className="flex flex-col gap-3">
      {!words.isNewWords && (
        <PassageTarget
          block={place}
          quote={quote}
          isPicking={isPicking}
          onPicking={props.onPicking}
        />
      )}
      <CommentComposer
        // A new set of words is a new comment: the box starts empty for it. While lines are being
        // ticked the box stays, so ticking another line keeps what was typed.
        key={composerKey(quote, isPicking)}
        address={address}
        paragraph={place}
        quote={quote ?? undefined}
        label={words.label}
        isLabelHidden={words.isLabelHidden}
        footAside={words.footAside}
        focusOnMount={props.hasResumed || (props.isNewSelection && !isPicking)}
        onDone={isPicking ? props.onPosted : undefined}
      />
    </div>
  );
}

/**
 * The field's label for chosen words (boards B13 and B14), or undefined for the usual one.
 *
 * @param quote - the words, or null for the whole stanza
 * @param isPicking - true while Choose lines is on
 * @param isPoem - lines in a poem, sentences in prose
 * @param t - the comments texts
 * @returns "Comment on these lines", "Comment on this part" or undefined
 */
function fieldLabel(
  quote: CommentQuote | null,
  isPicking: boolean,
  isPoem: boolean,
  t: (key: string) => string,
): string | undefined {
  if (isPicking) return t(isPoem ? 'part.linesLabel' : 'part.sentencesLabel');
  if (quote !== null) return t('part.composerLabel');
  return undefined;
}

/** What the list of comments needs. */
interface ThreadBodyProps extends Pick<ParagraphThreadProps, 'address' | 'place'> {
  thread: ParagraphThreadData | null;
  loadFailed: boolean;
  /** True while the writer's pause of new comments runs (CALM-8): Reply is hidden. */
  isPaused: boolean;
  /** The underlined parts that start in this stanza (READER-SELECT). */
  parts: CommentPart[];
  /** The key of the part the panel is open at, or null. */
  activeKey: string | null;
}

/**
 * The comments, or why there are none to show yet: a short wait, a plain error or "none yet".
 *
 * @returns the list or a line saying why it is empty
 */
function ThreadBody(props: ThreadBodyProps) {
  const { address, place, thread, loadFailed, isPaused } = props;
  const { t } = useCommentsTranslation();
  if (loadFailed) return <Notice tone="error">{t('section.loadFailed')}</Notice>;
  // Grey comment shapes after 300 ms, never a spinner (design books item 15).
  if (thread === null)
    return <PlaceholderComments label={t('paragraph.loading')} isBoxed={false} />;
  if (thread.comments.length === 0) {
    if (place === 'earlier') return null;
    return <p className="m-0 type-body text-ink-muted">{t('paragraph.emptyTitle')}</p>;
  }
  // The earlier version's list has no parts: its paragraphs are gone.
  if (place === 'earlier') {
    return (
      <div className="flex flex-col gap-3">
        {thread.comments.map((comment) => (
          <CommentItem
            key={comment.id}
            address={address}
            comment={comment}
            isInParagraphThread
            isPaused={isPaused}
          />
        ))}
      </div>
    );
  }
  return (
    <ParagraphThreadGroups
      address={address}
      comments={thread.comments}
      parts={props.parts}
      activeKey={props.activeKey}
      isPaused={isPaused}
    />
  );
}

/**
 * The panel's state for chosen words (READER-SELECT): the stanza's parts, the active one, Choose
 * lines, and whether the words are a new selection (not an underlined part's).
 *
 * @param place - the stanza, or 'earlier'
 * @param quote - the words the panel is open at, or null
 * @returns what the body and the foot need
 */
function usePanelWords(place: ParagraphPlace, quote: CommentQuote | null) {
  const comments = useContext(ParagraphCommentsContext);
  const [isPicking, setIsPicking] = useState(false);
  const parts = (comments?.counts.parts ?? []).filter((part) => part.block === place);
  const activeKey = quote === null ? null : partKey(quote);
  // A new selection's words aren't underlined yet; the field then takes the focus (board B12).
  const isNewSelection =
    quote !== null && !parts.some((part) => partKey(quoteOfPart(part)) === activeKey);
  return { comments, isPicking, setIsPicking, parts, activeKey, isNewSelection };
}

/**
 * The middle of the panel: the tick boxes while Choose lines is on, otherwise the comments.
 *
 * @returns the line picker or the comments
 */
function ThreadMiddle(
  props: Omit<ThreadBodyProps, 'parts' | 'activeKey'> & {
    isPicking: boolean;
    words: ReturnType<typeof usePanelWords>;
  },
) {
  const { place, words } = props;
  // Board B14: new words open a panel with only the box; the notes come back with the whole stanza.
  if (words.isNewSelection && !props.isPicking) return null;
  if (props.isPicking && typeof place === 'number') {
    return (
      <LinePicker
        block={place}
        isPoem={words.comments?.isPoem ?? false}
        language={words.comments?.language ?? 'ro'}
        onChange={(chosen) => words.comments?.openPanel(place, chosen)}
      />
    );
  }
  return (
    <ThreadBody
      address={props.address}
      place={place}
      thread={props.thread}
      loadFailed={props.loadFailed}
      isPaused={props.isPaused}
      parts={words.parts}
      activeKey={words.activeKey}
    />
  );
}

/**
 * The stanza's head when it has chosen words, underlined or new (boards B13 and B14), or null for
 * the plain head of board B03.
 *
 * @param place - the stanza, or 'earlier'
 * @param quote - the words the panel is open at, or null
 * @param words - the panel's state for chosen words
 * @returns the head's facts, or null
 */
function partsHeadOf(
  place: ParagraphPlace,
  quote: CommentQuote | null,
  words: ReturnType<typeof usePanelWords>,
): PartsHead | null {
  if (place === 'earlier' || (words.parts.length === 0 && quote === null)) return null;
  const answered = words.comments?.counts.answeredBlocks ?? [];
  return {
    isAnswered: answered.includes(place),
    newWords: words.isNewSelection && quote !== null ? quoteForReading(quote.text) : null,
  };
}

/**
 * Renders the thread.
 *
 * @returns the thread card, a plain message when it can't be read, or a short wait while it loads
 */
export function ParagraphThread(props: ParagraphThreadProps) {
  const { id, address, place, onClose } = props;
  const isInSidePanel = props.isInSidePanel === true;
  const takesFocus = props.takesFocus === true;
  const { t } = useCommentsTranslation();
  const { thread, loadFailed } = useParagraphComments(address, place);
  const pauseEnd = pauseEndOf(thread);
  const sectionRef = useRef<HTMLElement>(null);
  const quote = props.quote ?? null;
  const words = usePanelWords(place, quote);
  // For a new selection the field takes the focus instead of the panel (board B12).
  useThreadKeyboard(sectionRef, onClose, takesFocus && !words.isNewSelection);
  const label =
    place === 'earlier' ? t('paragraph.earlierLabel') : t('paragraph.label', { number: place });
  const isPicking = words.isPicking && place !== 'earlier';

  /** Choose lines on or off; off goes back to the whole stanza ("Whole stanza instead"). */
  function setPicking(isOn: boolean) {
    words.setIsPicking(isOn);
    if (!isOn && place !== 'earlier') words.comments?.openPanel(place, null);
  }

  return (
    <section
      id={id}
      aria-label={label}
      ref={sectionRef}
      tabIndex={takesFocus ? -1 : undefined}
      data-paragraph-thread=""
      className={isInSidePanel ? sidePanelCard : sheetCard}
    >
      <ThreadHead
        place={place}
        openingWords={props.openingWords}
        total={thread?.total ?? null}
        partsHead={partsHeadOf(place, quote, words)}
        onClose={onClose}
      />
      <ThreadMiddle
        {...props}
        place={place}
        thread={thread}
        loadFailed={loadFailed}
        isPaused={pauseEnd !== null}
        isPicking={isPicking}
        words={words}
      />
      <ThreadFoot
        address={address}
        place={place}
        thread={thread}
        pauseEnd={pauseEnd}
        quote={quote}
        isPicking={isPicking}
        isNewSelection={words.isNewSelection}
        onPicking={setPicking}
        onPosted={() => words.setIsPicking(false)}
      />
    </section>
  );
}
