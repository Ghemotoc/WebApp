/**
 * LandingPassageGuess: "Which story is this?" under the landing's passage (HERO-1; board A02,
 * approved by Robert 4 Dec 2026, 19:39 UTC; his canvas comment 4 Dec 2026, 12:53 UTC: the passage
 * becomes a guess, A, B or C, with no score).
 *
 * Before the guess the footer holds two quiet buttons, "Which story is this?" and "Another
 * passage", so the source stays hidden. The first opens three choices (the passage's story and two
 * other classics, from landing_passage()); a press on one marks it, shows the right one and says
 * whether the guess was right, with "Read from here" to the chapter. Nothing is kept or counted:
 * the guess lives only in this component's state.
 * Since S1-E11-85 the two buttons share one line at every width: on a narrow card they lose their
 * icons first, then some of their size.
 * Who shows it: LandingPassagePanel's PassageCard, only when the passage came with three choices.
 * What it calls: nothing outside React and the locale files.
 */
import { type ReactNode, useRef, useState } from 'react';
import { Trans, useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { CheckIcon } from '@/components/icons/CheckIcon';
import { CrossIcon } from '@/components/icons/CrossIcon';
import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { cn } from '@/lib/utils';

import type { LandingPassage, LandingPassageChoice } from '../../api/landingPassage';

/** The letters the board puts beside the choices. */
const choiceLetters = ['A', 'B', 'C'];

/** Whether a choice is the passage's own story. */
function isRightChoice(choice: LandingPassageChoice, passage: LandingPassage): boolean {
  return choice.title === passage.storyTitle && choice.author === passage.author;
}

/** How a choice looks: before a guess, the right one after it, or a wrong pick. */
type ChoiceLook = 'plain' | 'right' | 'wrong';

/** The button's colours for each look (the board's sky for right, pink for a wrong pick). */
const choiceLookClasses: Record<ChoiceLook, string> = {
  plain: 'border-control-border bg-page text-ink-heading',
  right: 'border-transparent bg-card-sky text-on-card',
  wrong: 'border-transparent bg-card-pink text-on-card',
};

/**
 * Which look a choice has: the right one shows once any guess is made, a wrong one only if picked.
 *
 * @returns the look
 */
function choiceLookOf(isRight: boolean, isPicked: boolean, isAnswered: boolean): ChoiceLook {
  if (isAnswered && isRight) return 'right';
  if (isPicked && !isRight) return 'wrong';
  return 'plain';
}

/** What one choice button needs. */
interface ChoiceButtonProps {
  choice: LandingPassageChoice;
  letter: string;
  look: ChoiceLook;
  isPicked: boolean;
  onPick: () => void;
}

/**
 * One choice: its letter, the title and author, and after a guess a tick on the right one (sky)
 * and a cross on a wrong pick (pink), so the answer is never told by colour alone.
 *
 * @returns the button
 */
function ChoiceButton({ choice, letter, look, isPicked, onPick }: ChoiceButtonProps) {
  const isMarked = look !== 'plain';
  return (
    <button
      type="button"
      aria-pressed={isPicked}
      onClick={onPick}
      className={cn(
        'flex min-h-12 w-full items-center gap-3 rounded-field border p-2 pr-4 text-left type-body',
        choiceLookClasses[look],
      )}
    >
      <span
        aria-hidden="true"
        className={cn(
          'inline-flex size-8 flex-none items-center justify-center rounded-field font-semibold text-ink-heading',
          isMarked ? 'bg-page' : 'bg-tint',
        )}
      >
        {letter}
      </span>
      <span className="flex min-w-0 flex-1 flex-wrap items-baseline gap-x-2 wrap-anywhere">
        <b className="font-semibold">{choice.title}</b>
        <span className={cn('type-meta', isMarked ? 'text-on-card' : 'text-ink-muted')}>
          {choice.author}
        </span>
      </span>
      {look === 'right' && <CheckIcon size={18} aria-hidden="true" />}
      {look === 'wrong' && <CrossIcon size={18} aria-hidden="true" />}
    </button>
  );
}

/**
 * The line after a guess: right or not, the story's title and author, and Read from here.
 *
 * @returns the line, or nothing before a guess
 */
function GuessResult({ passage, wasRight }: { passage: LandingPassage; wasRight: boolean }) {
  const { t } = useTranslation();
  return (
    <div className="flex min-w-0 flex-1 flex-col gap-1">
      <p className="m-0 text-ink wrap-anywhere">
        <Trans
          t={t}
          i18nKey={wasRight ? 'website.landing.guessRight' : 'website.landing.guessWrong'}
          values={{ title: passage.storyTitle, author: passage.author }}
          components={{ b: <b className="font-semibold text-ink-heading" /> }}
        />
      </p>
      <Link
        to={`/s/${encodeURIComponent(passage.storySlug)}/${encodeURIComponent(passage.chapterCode)}`}
        aria-label={t('website.landing.readFromHereLabel', { title: passage.storyTitle })}
        className="self-start font-semibold text-link"
      >
        {t('website.landing.readFromHere')}
      </Link>
    </div>
  );
}

/**
 * The two buttons' look: side by side, stepping down with the card, and one under the other on a
 * card too narrow for both, so neither is cut off (container queries:
 * the card, not the screen, decides).
 */
const passageButtonClass = buttonClassName(
  { variant: 'secondary' },
  'whitespace-nowrap px-4 @max-[420px]:px-2 @max-[420px]:gap-1 @max-[350px]:flex-auto @max-[350px]:type-meta @max-[350px]:font-semibold @max-[350px]:text-ink-heading @max-[290px]:px-1',
);

/**
 * "Another passage": asks for a passage from another story, which starts a new guess.
 *
 * @returns the button
 */
function AnotherPassageButton({ onAnother }: { onAnother: () => void }) {
  const { t } = useTranslation();
  return (
    <button type="button" onClick={onAnother} className={passageButtonClass}>
      <ActionIcon name="shuffle" size={20} className="shrink-0 @max-[350px]:hidden" />
      {t('website.landing.anotherPassage')}
    </button>
  );
}

/**
 * The footer before the guess: "Which story is this?" and "Another passage".
 *
 * @returns the two buttons
 */
function GuessStart({ onOpen, anotherButton }: { onOpen: () => void; anotherButton: ReactNode }) {
  const { t } = useTranslation();
  return (
    <div className="relative flex justify-center gap-2 @max-[290px]:gap-1 @max-[260px]:flex-col @max-[260px]:gap-2">
      <button type="button" aria-expanded={false} onClick={onOpen} className={passageButtonClass}>
        <ActionIcon name="eye" size={20} className="shrink-0 @max-[350px]:hidden" />
        {t('website.landing.guessButton')}
      </button>
      {anotherButton}
    </div>
  );
}

/**
 * Renders the guess: the two buttons first, then the choices once asked.
 *
 * @param props.passage - the passage, its source and its three choices
 * @param props.onAnother - asks for a passage from another story
 * @returns the footer of the passage card
 */
export function LandingPassageGuess({
  passage,
  onAnother,
}: {
  passage: LandingPassage;
  onAnother: () => void;
}) {
  const { t } = useTranslation();
  const [isOpen, setIsOpen] = useState(false);
  const [pickedIndex, setPickedIndex] = useState<number | null>(null);
  const choicesRef = useRef<HTMLDivElement>(null);
  const headingId = `landing-guess-${passage.storySlug}`;
  const anotherButton = <AnotherPassageButton onAnother={onAnother} />;
  // Step 1: before the guess, the two quiet buttons (the source stays hidden). The button goes
  // away on a press, so the focus moves to the first choice, without scrolling the page (the top
  // bar's scroll padding would otherwise pull it up).
  if (!isOpen) {
    const open = () => {
      setIsOpen(true);
      requestAnimationFrame(() =>
        choicesRef.current?.querySelector('button')?.focus({ preventScroll: true }),
      );
    };
    return <GuessStart onOpen={open} anotherButton={anotherButton} />;
  }
  // Step 2: the three choices, then the answer once one is picked.
  const pickedChoice = pickedIndex === null ? undefined : passage.choices[pickedIndex];
  return (
    <div className="relative flex flex-col gap-3">
      <p id={headingId} className="m-0 font-semibold text-ink-heading">
        {t('website.landing.guessHeading')}
      </p>
      <div
        ref={choicesRef}
        role="group"
        aria-labelledby={headingId}
        className="flex flex-col gap-2"
      >
        {passage.choices.map((choice, index) => (
          <ChoiceButton
            key={`${choice.title}-${choice.author}`}
            choice={choice}
            letter={choiceLetters[index] ?? ''}
            look={choiceLookOf(
              isRightChoice(choice, passage),
              pickedIndex === index,
              pickedIndex !== null,
            )}
            isPicked={pickedIndex === index}
            onPick={() => setPickedIndex(index)}
          />
        ))}
      </div>
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div aria-live="polite" className="min-w-0 flex-1">
          {pickedChoice !== undefined && (
            <GuessResult passage={passage} wasRight={isRightChoice(pickedChoice, passage)} />
          )}
        </div>
        {anotherButton}
      </div>
    </div>
  );
}
