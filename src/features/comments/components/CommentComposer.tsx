/**
 * CommentComposer: "Add a comment" under the chapter, and the smaller reply box under a comment
 * (story S1-E6-01; board 3.5).
 *
 * Board values (B03-ReaderComments, the kit's `.cmp`; NEWLOOK-5b): the label "Add a comment", a
 * 3-row text box with the 12 px field corner, then one line: "Hide as a spoiler", "Be kind. A person
 * reads every report." in meta type, and the small quiet "Post comment" at its far end (the
 * chapter's one main button is in the end row). The board shows the empty box with no counter, so
 * the chapter's box shows "12 / 3,000" only once something is typed; a reply and a paragraph's
 * note (board B03's notes panel, "25 / 500") always show theirs. The counter is linked to the box
 * with aria-describedby while it shows, so a screen reader hears it with the field. A refusal is said in plain words,
 * the limit with the minutes to wait (criterion 4), a pause of new comments with its end in
 * the viewer's own local time (bundles CALM-8 and CALM-8b: the writer paused them after the box
 * was drawn). When the box comes
 * back after the writer's "Resume now", it takes the focus (focusOnMount; CALM-8).
 * The same box, without the card, posts a comment on one paragraph in its thread (S1-E6-06).
 * Lengths (Robert, 2 Nov 2026): 3,000 characters on the whole chapter and its replies, 500 on a
 * paragraph and every reply in its thread, from the public settings (useCommentLimit).
 * Before sending, a comment with a word from the nudge lists shows KindWordsNudge ("Still want to
 * send this?"), which never blocks it (bundle ADMIN-2, part d3; CLAUDE.md rule 19).
 * The Post button stays pressable; pressed with an empty box, it says so under the box and puts
 * the focus there (design books item 9).
 * Who uses it: CommentsSection (a new comment), CommentItem (a reply) and ParagraphThread (a
 * comment on a paragraph).
 * What it calls: useCommentComposer → post_comment(); useCommentLimit; KindWordsNudge; and
 * PersonalDetailsNote, which asks before words that look like contact details go out (MUST-1b);
 * and RulesWalkthrough, before an under-18's first comment (MUST-1c).
 */
import { useEffect, useId, useRef, useState, type ReactNode, type RefObject } from 'react';

import { Button } from '@/components/ui/Button';
import { FieldProblem } from '@/components/ui/FieldProblem';
import { PersonalDetailsNote } from '@/features/privacy/components/PersonalDetailsNote';
import { RulesWalkthrough } from '@/features/safety/components/RulesWalkthrough';
import { HintSlot } from '@/features/tips/components/HintSlot';
import type { ChapterAddress } from '@/features/reading/api/likes';
import { useMissingField } from '@/lib/forms/useMissingField';
import { formatLocalDayAndTime } from '@/lib/local-time';

import type { CommentError, CommentQuote } from '../api/comments';
import { useCommentComposer, type CommentComposerState } from '../hooks/useCommentComposer';
import { useCommentLimit } from '../hooks/useCommentLimit';
import { useCommentsTranslation } from '../registerCommentsTranslations';

import { KindWordsNudge } from './KindWordsNudge';

/** What the composer needs. */
export interface CommentComposerProps {
  address: ChapterAddress;
  /** For a reply: the comment answered and its author's name. */
  replyTo?: { commentId: string; authorName: string };
  /** Called after a successful post, and on Cancel for a reply. */
  onDone?: () => void;
  /** For a comment on one paragraph (S1-E6-06): its number, from 1. */
  paragraph?: number;
  /** For a reply: true when the comment answered is on a paragraph, so the shorter limit applies. */
  isOnParagraph?: boolean;
  /** For a comment on chosen words (READER-SELECT): the words and where they are. */
  quote?: CommentQuote;
  /**
   * The label above the box when it isn't the usual one: "Comment on this part" or "Comment on
   * these lines" (READER-SELECT, boards B13 and B14).
   */
  label?: string;
  /**
   * True when the line above the box already says what the note is on (board B13's "Add a note on
   * “…” · Whole stanza instead"): the label is kept for screen readers only.
   */
  isLabelHidden?: boolean;
  /** Beside Post note on a paragraph's note: board B14's "Whole stanza instead". */
  footAside?: ReactNode;
  /**
   * True to put the focus in the text box when it appears: after "Resume now" the box comes back
   * where the button was (CALM-8).
   */
  focusOnMount?: boolean;
}

/**
 * Puts the focus in the text box when asked. After "Resume now" (CALM-8) the box comes back in
 * place of the button that was pressed, so a keyboard or screen reader user lands in the box
 * instead of on nothing (WCAG 2.2, 2.4.3 focus order).
 *
 * @param textBoxRef - the text box
 * @param shouldFocus - true to move the focus there
 */
function useFocusWhenAsked(
  textBoxRef: RefObject<HTMLTextAreaElement | null>,
  shouldFocus: boolean,
) {
  useEffect(() => {
    if (shouldFocus) textBoxRef.current?.focus();
  }, [textBoxRef, shouldFocus]);
}

/**
 * The words for a post refused during a pause of new comments (CALM-8): until when, on the
 * viewer's own clock, or only that they are paused when the refusal didn't say.
 *
 * @param pausedUntil - when new comments open again, from the refusal, or null
 * @param language - the interface language
 * @returns the translation key and its values
 */
function pausedText(
  pausedUntil: string | null,
  language: string,
): [string, Record<string, unknown>] {
  if (pausedUntil === null) return ['failures.paused_unknown', {}];
  return ['failures.paused', { when: formatLocalDayAndTime(new Date(pausedUntil), language) }];
}

/**
 * The words for a failed post.
 *
 * @param failure - the error
 * @param limit - the box's character limit, named by the length refusals
 * @param language - the interface language, for the end of a pause
 * @returns the translation key and its values
 */
function failureText(
  failure: CommentError,
  limit: string,
  language: string,
): [string, Record<string, unknown>] {
  if (failure.failure === 'refused' || failure.failure === 'too_long') {
    return [`failures.${failure.failure}`, { limit }];
  }
  if (failure.failure === 'paused') return pausedText(failure.pausedUntil, language);
  if (failure.failure !== 'too_many') return [`failures.${failure.failure}`, {}];
  if (failure.waitMinutes === null) return ['failures.too_many_unknown', {}];
  return ['failures.too_many', { count: failure.waitMinutes }];
}

/** What the line under the text box needs. */
interface ComposerControlsProps {
  composer: CommentComposerState;
  counterId: string;
  limit: string;
  isReply: boolean;
  /** A reply or a paragraph's note: no kind line, and the counter always shows. */
  isCompact: boolean;
  /** A paragraph's note (board B03's notes): the main Post note with the counter beside it. */
  isNote: boolean;
  isCounterShown: boolean;
  onCancel?: () => void;
  /** Beside Post note on a paragraph's note (board B14). */
  footAside?: ReactNode;
}

/**
 * The counter, "12 / 3,000", linked to the box (aria-describedby) while it shows.
 *
 * @returns the counter
 */
function ComposerCounter(props: { id: string; count: number; limit: string }) {
  const { t } = useCommentsTranslation();
  const values = { count: props.count, limit: props.limit };
  return (
    <span id={props.id} className="type-meta text-ink-muted">
      <span aria-hidden="true">{t('composer.counter', values)}</span>
      <span className="sr-only">{t('composer.counterLabel', values)}</span>
    </span>
  );
}

/**
 * The foot of a paragraph's note (board B03's `.nfoot`): "Hide as a spoiler" on its own line, then
 * the main "Post note" with the counter at the far end.
 *
 * @returns the foot
 */
function NoteControls(props: ComposerControlsProps) {
  const { composer } = props;
  const { t } = useCommentsTranslation();
  return (
    <>
      <SpoilerBox composer={composer} />
      <div className="flex flex-wrap items-center justify-between gap-3">
        <span className="flex flex-wrap items-center gap-4">
          <Button type="submit" disabled={composer.posting.isPosting}>
            {t('composer.postNote')}
          </Button>
          {props.footAside}
        </span>
        <ComposerCounter id={props.counterId} count={composer.text.length} limit={props.limit} />
      </div>
    </>
  );
}

/**
 * "Hide as a spoiler" with its tick box.
 *
 * @returns the label and box
 */
function SpoilerBox({ composer }: { composer: CommentComposerState }) {
  const { t } = useCommentsTranslation();
  return (
    <label className="inline-flex min-h-11 cursor-pointer items-center gap-3 type-body text-ink">
      <input
        type="checkbox"
        checked={composer.isSpoiler}
        onChange={(event) => composer.setIsSpoiler(event.target.checked)}
        className="m-0 size-[22px] accent-link"
      />
      {t('composer.spoiler')}
    </label>
  );
}

/**
 * The line under the text box (board B03): "Hide as a spoiler", the kind line (the chapter's box)
 * or the counter (a reply, a paragraph's note, or once something is typed), then Post comment at
 * the far end and Cancel on a reply. Post is quiet: the chapter's one main button is in the end row
 * (one main button a screen, CALM-2).
 *
 * @returns the line under the text box
 */
function ComposerControls(props: ComposerControlsProps) {
  const { composer, isReply } = props;
  const { t } = useCommentsTranslation();
  if (props.isNote) return <NoteControls {...props} />;
  return (
    <div className="flex flex-wrap items-center gap-3">
      <SpoilerBox composer={composer} />
      <span className="flex min-w-0 flex-1 flex-wrap items-center gap-3">
        {!props.isCompact && <span className="type-meta text-ink-muted">{t('composer.kind')}</span>}
        {props.isCounterShown && (
          <ComposerCounter id={props.counterId} count={composer.text.length} limit={props.limit} />
        )}
      </span>
      <Button type="submit" variant="secondary" size="small" disabled={composer.posting.isPosting}>
        {t(isReply ? 'composer.postReply' : 'composer.post')}
      </Button>
      {isReply && (
        <Button variant="text" size="small" onClick={props.onCancel}>
          {t('composer.cancel')}
        </Button>
      )}
    </div>
  );
}

/**
 * Under the form: a refusal in plain words and the "Your comment is up." status for screen
 * readers.
 *
 * @returns the feedback lines
 */
function ComposerFeedback(props: { composer: CommentComposerState; limit: string }) {
  const { t, i18n } = useCommentsTranslation();
  const failure = props.composer.posting.failure;
  return (
    <>
      {failure !== null && (
        <p role="alert" className="m-0 type-body text-destructive">
          {t(...failureText(failure, props.limit, i18n.language))}
        </p>
      )}
      <p role="status" className="sr-only">
        {props.composer.justPosted ? t('composer.posted') : ''}
      </p>
    </>
  );
}

/**
 * The questions the box may ask before sending, one at a time: the rules walkthrough before an
 * under-18's first comment (MUST-1c), "Still want to send this?" for a
 * word from the nudge lists (ADMIN-2 d3), then "Post anyway?" for words that look like contact
 * details (MUST-1b). Neither ever blocks the comment.
 *
 * @returns the open question, or nothing
 */
function ComposerQuestions({ composer }: { composer: CommentComposerState }) {
  if (composer.rules.isShown) {
    return <RulesWalkthrough walkthrough={composer.rules} onClosed={composer.editAgain} />;
  }
  if (composer.isNudgeShown) {
    return (
      <KindWordsNudge
        onEdit={composer.editAgain}
        onSendAnyway={() => void composer.sendAnyway()}
        isSending={composer.posting.isPosting}
      />
    );
  }
  if (!composer.isDetailsNoteShown) return null;
  return (
    <PersonalDetailsNote
      onChange={composer.editAgain}
      onPostAnyway={() => void composer.postWithDetails()}
      isSending={composer.posting.isPosting}
    />
  );
}

/**
 * The label above the text box.
 *
 * @param props - the composer's props
 * @returns the translation key and its values: a reply, a paragraph or the chapter
 */
function labelText(props: CommentComposerProps, limit: string): [string, Record<string, unknown>] {
  if (props.replyTo !== undefined)
    return ['composer.replyLabel', { name: props.replyTo.authorName }];
  if (props.paragraph !== undefined) return ['composer.paragraphLabel', { limit }];
  return ['composer.label', {}];
}

/**
 * The label above the box: "Add a comment" in 15 px semibold, or on a paragraph's note "Add a note
 * · up to 500 characters" in the muted 13 px of board B03's notes.
 *
 * @returns the label
 */
function ComposerLabel(props: {
  composerProps: CommentComposerProps;
  fieldId: string;
  limit: string;
}) {
  const { composerProps } = props;
  const { t } = useCommentsTranslation();
  // Every label over a paragraph's note is the muted 13 px of the boards' `.flab` (B03, B13, B14).
  const isNote = composerProps.paragraph !== undefined;
  const look = isNote ? 'type-meta text-ink-muted' : 'type-label font-semibold text-ink';
  return (
    <label
      htmlFor={props.fieldId}
      className={composerProps.isLabelHidden === true ? 'sr-only' : look}
    >
      {composerProps.label ?? t(...labelText(composerProps, props.limit))}
    </label>
  );
}

/**
 * Whether the counter shows: always on a reply or a paragraph's note, and on the chapter's box once
 * something is typed (board B03 draws the empty box with none).
 *
 * @param isCompact - a reply or a paragraph's note
 * @param text - what is typed
 * @returns true when the counter shows
 */
function counterIsShown(isCompact: boolean, text: string): boolean {
  return isCompact || text !== '';
}

/**
 * The box's aria-describedby: the counter while it shows and the missing-words line while it
 * shows.
 *
 * @param ids - each ID, or false when its part isn't on screen
 * @returns the IDs joined by spaces, or undefined when neither shows
 */
function describedByOf(...ids: (string | false)[]): string | undefined {
  const shown = ids.filter((id): id is string => id !== false);
  return shown.length === 0 ? undefined : shown.join(' ');
}

/**
 * The box's state for what the composer is for: the chapter, a reply or a paragraph.
 *
 * @param props - the composer's props
 * @param textBoxRef - the text box, which the state focuses after a refusal
 * @returns useCommentComposer's state
 */
function useComposerFor(
  props: CommentComposerProps,
  textBoxRef: RefObject<HTMLTextAreaElement | null>,
): CommentComposerState {
  return useCommentComposer({
    textBoxRef,
    address: props.address,
    replyToId: props.replyTo?.commentId,
    paragraph: props.paragraph,
    quote: props.quote,
    onDone: props.onDone,
  });
}

/**
 * The hint for new members under the chapter's own box, once the box has had focus (board A16,
 * H5); posting the first comment ends it.
 *
 * @param props.isShown - true for the chapter's box after its first focus
 * @param props.fieldId - the box's id, which the hint describes
 * @param props.composer - the box's state, for "just posted"
 * @returns the hint's place, or nothing
 */
function CommentBoxHint(props: {
  isShown: boolean;
  fieldId: string;
  composer: CommentComposerState;
}) {
  // The rules cards open under the box: the hint steps aside, so they stand right beneath it and
  // not under a second box at the foot of a phone's screen (S1-E3-19).
  if (!props.isShown || props.composer.rules.isShown) return null;
  return (
    <HintSlot
      hintKey="comment_box"
      controlId={props.fieldId}
      linkTo="/legal/guidelines"
      isDone={props.composer.justPosted}
    />
  );
}

/**
 * Renders the form.
 *
 * @returns the composer
 */
export function CommentComposer(props: CommentComposerProps) {
  const { t, i18n } = useCommentsTranslation();
  const fieldId = useId();
  const counterId = useId();
  const missingId = useId();
  const textBoxRef = useRef<HTMLTextAreaElement>(null);
  const composer = useComposerFor(props, textBoxRef);
  useFocusWhenAsked(textBoxRef, props.focusOnMount === true);
  const isOnParagraph = props.paragraph !== undefined || props.isOnParagraph === true;
  const limitNumber = useCommentLimit(isOnParagraph);
  const limit = new Intl.NumberFormat(i18n.language).format(limitNumber);
  const isReply = props.replyTo !== undefined;
  // Design books item 9: Post stays pressable and says what is missing beside the box.
  const missing = useMissingField(composer.text.trim() === '', fieldId);
  // A reply and a paragraph's comment get the smaller box, with no placeholder or kind line.
  const isCompact = isReply || props.paragraph !== undefined;
  const isCounterShown = counterIsShown(isCompact, composer.text);
  const [hasHadFocus, setHasHadFocus] = useState(false);
  const describedBy = describedByOf(isCounterShown && counterId, missing.isShown && missingId);
  return (
    <form
      onSubmit={missing.submitWhenReady((event) => void composer.send(event))}
      className="flex flex-col gap-3"
    >
      <ComposerLabel composerProps={props} fieldId={fieldId} limit={limit} />
      <textarea
        dir="auto"
        id={fieldId}
        ref={textBoxRef}
        rows={isCompact ? 2 : 3}
        maxLength={limitNumber}
        value={composer.text}
        onChange={(event) => composer.setText(event.target.value)}
        placeholder={isCompact ? undefined : t('composer.placeholder')}
        aria-describedby={describedBy}
        aria-invalid={missing.isShown ? true : undefined}
        onFocus={() => setHasHadFocus(true)}
        className="w-full resize-y rounded-field border border-control-border bg-field px-3 py-2 type-body text-ink"
      />
      <FieldProblem id={missingId} isShown={missing.isShown}>
        {t('composer.missing')}
      </FieldProblem>
      <CommentBoxHint isShown={!isCompact && hasHadFocus} fieldId={fieldId} composer={composer} />
      <ComposerQuestions composer={composer} />
      <ComposerControls
        composer={composer}
        counterId={counterId}
        limit={limit}
        isReply={isReply}
        isCompact={isCompact}
        isNote={props.paragraph !== undefined}
        isCounterShown={isCounterShown}
        onCancel={props.onDone}
        footAside={props.footAside}
      />
      <ComposerFeedback composer={composer} limit={limit} />
    </form>
  );
}
