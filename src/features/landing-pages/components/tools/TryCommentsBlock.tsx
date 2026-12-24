/**
 * TryCommentsBlock: the Together page's try box (S1-E11-95; the drawing of 23 Dec 2026): a few
 * lines of a story on paper. A press on a line shows what readers said about it, beside it from
 * 1024 px and below it on a smaller screen. The conversation is written by staff: nothing is sent
 * or stored, and the pressed line stays when the language changes.
 * Who shows it: ToolHero, through ToolBlockView. What it calls: parseTalkLines and useTriedValue.
 */
import { useId } from 'react';

import { cn } from '@/lib/utils';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { useTriedValue } from '../../hooks/useTriedValue';
import { wordsOf } from '../../lib/blocks';
import {
  firstTalkedLineOf,
  parseTalkLines,
  type LineComment,
  type TalkedLine,
} from '../../lib/talkLines';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

/** A speech bubble's shape, without the tail corner, which says whose it is. */
const bubbleClass = 'm-0 w-fit max-w-[92%] rounded-card px-4 py-3 type-body wrap-anywhere';

/**
 * One line of the story, with how many comments it has.
 *
 * @returns the button, pressed and marked when its comments show
 */
function StoryLine(props: { line: TalkedLine; isPressed: boolean; onPress: () => void }) {
  const { t } = useLandingPageTranslation();
  const count = props.line.comments.length;
  return (
    <button
      type="button"
      aria-pressed={props.isPressed}
      onClick={props.onPress}
      className={cn(
        'w-full cursor-pointer rounded-field px-3 py-2 text-left wrap-anywhere',
        props.isPressed ? 'bg-card-yellow text-on-card' : 'text-ink-heading hover:bg-tint',
      )}
    >
      <span className="font-story type-reading">{props.line.words}</span>{' '}
      {count > 0 && (
        <span
          className={cn(
            'ml-2 type-meta font-semibold whitespace-nowrap',
            props.isPressed ? 'text-on-card' : 'text-ink-muted',
          )}
        >
          {t('tryComments.count', { count })}
        </span>
      )}
    </button>
  );
}

/** One comment: a reader's bubble at the start, the writer's at the end. */
function CommentBubble({ comment }: { comment: LineComment }) {
  return (
    <li
      className={cn(
        bubbleClass,
        comment.isWriter
          ? 'self-end rounded-br-tail bg-chip-on text-chip-on-text'
          : 'rounded-bl-tail bg-card-sky text-on-card',
      )}
    >
      {/* The meta style brings its own quiet colour, so the name takes the bubble's. */}
      <b
        className={cn(
          'block type-meta font-semibold',
          comment.isWriter ? 'text-chip-on-text' : 'text-on-card',
        )}
      >
        {comment.name}{' '}
      </b>
      {comment.words}
    </li>
  );
}

/**
 * Renders the box.
 *
 * @returns the section, named by the story and the chapter
 */
export function TryCommentsBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const headingId = useId();
  const lines = parseTalkLines(wordsOf(block, language, 'talk_lines'));
  const [chosen, setChosen] = useTriedValue(`${block.id}-line`, String(firstTalkedLineOf(lines)));
  const comments = lines[Number(chosen)]?.comments ?? [];
  return (
    <section
      aria-labelledby={headingId}
      className="grid min-w-0 gap-6 rounded-card bg-paper p-4 sm:p-8 lg:min-h-[380px] lg:grid-cols-[minmax(0,1.15fr)_minmax(0,1fr)] lg:gap-10"
    >
      {/* Step 1: the lines. */}
      <div className="flex min-w-0 flex-col items-start gap-1">
        <h2 id={headingId} className="m-0 px-3 pb-2 type-meta font-normal text-ink-muted">
          {wordsOf(block, language, 'heading')}
        </h2>
        {lines.map((line, place) => (
          <StoryLine
            key={`${String(place)}-${line.words}`}
            line={line}
            isPressed={String(place) === chosen}
            onPress={() => setChosen(String(place))}
          />
        ))}
      </div>
      {/* Step 2: the comments of the pressed line, read out when they change. The height stays on a
          phone, so what follows doesn't jump. */}
      <div aria-live="polite" className="flex min-h-[260px] min-w-0 flex-col lg:justify-center">
        {comments.length === 0 ? (
          <p className={cn(bubbleClass, 'rounded-bl-tail bg-card-sky text-on-card')}>
            {wordsOf(block, language, 'note')}
          </p>
        ) : (
          <ul className="m-0 flex list-none flex-col gap-3 p-0">
            {comments.map((comment) => (
              <CommentBubble key={`${comment.name}-${comment.words}`} comment={comment} />
            ))}
          </ul>
        )}
      </div>
    </section>
  );
}
