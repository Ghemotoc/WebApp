/**
 * PassageTarget: the line above a stanza panel's field that says what a new comment will be on
 * (READER-SELECT; boards B13 and B14).
 *
 * Three states:
 * - the whole stanza: a "Choose lines" text button ("Choose sentences" in prose), the keyboard
 *   and screen reader way to comment on part of it (board B14, frame 9);
 * - words already underlined: "Add a note on “the knife coming towards…” · Whole stanza instead"
 *   in the muted 13 px of the board's `.flab`, the way back a raspberry link (board B13; NEWLOOK-5b);
 * - a new selection: nothing here, as the box's own label says "Add a note on these words" and
 *   "Whole stanza instead" sits beside Post note (board B14; WholeInsteadButton);
 * - while lines are being ticked: the hint "Tab to a stanza's count, Enter, then Choose lines.
 *   Space ticks a line." and "Whole stanza instead".
 * Who uses it: ParagraphThread's foot. What it reads: ParagraphCommentsContext (poem or prose).
 * What it calls: onPicking, which turns Choose lines on, or off and back to the whole stanza.
 */
import { useContext } from 'react';

import { ParagraphCommentsContext } from '@/features/reading/lib/paragraphCommentsContext';

import type { CommentQuote } from '../api/comments';
import { shortQuote } from '../lib/commentParts';
import { useCommentsTranslation } from '../registerCommentsTranslations';

/** What the line needs. */
interface PassageTargetProps {
  block: number;
  quote: CommentQuote | null;
  isPicking: boolean;
  onPicking: (isPicking: boolean) => void;
}

/** The underlined text button the boards use (gh-btn--text). */
const textButton =
  'hit-target min-h-11 cursor-pointer border-0 bg-transparent p-0 type-body font-semibold text-ink underline underline-offset-4';

/** The kit's `.lk`: a raspberry link in 13 px semibold (boards B13 and B14). */
const linkButton =
  'hit-target cursor-pointer border-0 bg-transparent p-0 type-meta font-semibold whitespace-nowrap text-link underline underline-offset-2';

/**
 * "Whole stanza instead" ("Whole paragraph instead" in prose) as the boards' raspberry link.
 *
 * @param props.onPress - goes back to the whole stanza
 * @returns the button
 */
export function WholeInsteadButton(props: { onPress: () => void }) {
  const { t } = useCommentsTranslation();
  const isPoem = useContext(ParagraphCommentsContext)?.isPoem ?? false;
  return (
    <button type="button" className={linkButton} onClick={props.onPress}>
      {t(isPoem ? 'part.wholeStanza' : 'part.wholeParagraph')}
    </button>
  );
}

/**
 * Renders the line.
 *
 * @returns the button, or the words and the way back to the whole stanza
 */
export function PassageTarget({ quote, isPicking, onPicking }: PassageTargetProps) {
  const { t } = useCommentsTranslation();
  const isPoem = useContext(ParagraphCommentsContext)?.isPoem ?? false;
  const whole = t(isPoem ? 'part.wholeStanza' : 'part.wholeParagraph');
  if (!isPicking && quote === null) {
    return (
      <p className="m-0 mb-2">
        <button type="button" className={textButton} onClick={() => onPicking(true)}>
          {t(isPoem ? 'part.chooseLines' : 'part.chooseSentences')}
        </button>
      </p>
    );
  }
  if (!isPicking && quote !== null) {
    return (
      <p className="m-0 type-meta text-ink-muted">
        {t('part.addNoteOn', { words: shortQuote(quote.text) })}
        {' · '}
        <WholeInsteadButton onPress={() => onPicking(false)} />
      </p>
    );
  }
  return (
    <div className="mb-2 flex flex-wrap items-center gap-x-2 gap-y-1">
      <p className="m-0 type-meta text-ink-muted">
        {t(isPoem ? 'part.pickHint' : 'part.pickHintProse')}
      </p>
      <button type="button" className={textButton} onClick={() => onPicking(false)}>
        {whole}
      </button>
    </div>
  );
}
