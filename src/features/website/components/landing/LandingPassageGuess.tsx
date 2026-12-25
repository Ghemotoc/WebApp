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
 * One order at every step (Robert, 24 Dec 2026, 18:12 UTC): the full-width words, then one button,
 * then "Another passage" as a text button on its own, centered under it. Every line starts and ends
 * at the card's own margin, so no button reaches the card's edge in any language.
 * On a wide card the two buttons of the first step share one line; once the choices are open,
 * "Another passage" goes underneath again (Robert, 25 Dec 2026, 10:56 UTC). A phone keeps them one
 * under the other.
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
      {/* The author always sits under the title, so the three choices look alike. */}
      <span className="flex min-w-0 flex-1 flex-col wrap-anywhere">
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

/** What the list of choices needs: pickedIndex is null until a guess is made. */
interface ChoicesProps {
  passage: LandingPassage;
  pickedIndex: number | null;
  onPick: (index: number) => void;
}

/**
 * The three choices, A, B and C, each marked once a guess is made.
 *
 * @returns the three buttons
 */
function Choices({ passage, pickedIndex, onPick }: ChoicesProps) {
  return passage.choices.map((choice, index) => (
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
      onPick={() => onPick(index)}
    />
  ));
}

/**
 * The answer after a guess, over the card's full width and centered over the buttons: right, or not
 * with the story's title. The author stands beside the marked choice above, so it is not repeated.
 *
 * @returns the sentence
 */
function GuessResult({ passage, wasRight }: { passage: LandingPassage; wasRight: boolean }) {
  const { t } = useTranslation();
  return (
    <p className="m-0 mt-2 text-center font-semibold text-ink-heading wrap-anywhere">
      <Trans
        t={t}
        i18nKey={wasRight ? 'website.landing.guessRight' : 'website.landing.guessWrong'}
        values={{ title: passage.storyTitle }}
        components={{ b: <b className="font-semibold" /> }}
      />
    </p>
  );
}

/**
 * The one button of a step: as wide as the card's margins allow on a phone, as wide as its words on
 * a wider card (a container query: the card, not the screen, decides).
 */
const stepButtonClass = buttonClassName(
  { variant: 'secondary' },
  'h-auto min-h-11 w-full py-2 @min-[420px]:w-auto',
);

/**
 * "Read from here": opens the chapter the passage comes from, shown once the answer is known.
 *
 * @returns the link, drawn as the step's one button
 */
function ReadFromHere({ passage }: { passage: LandingPassage }) {
  const { t } = useTranslation();
  return (
    <Link
      to={`/s/${encodeURIComponent(passage.storySlug)}/${encodeURIComponent(passage.chapterCode)}`}
      aria-label={t('website.landing.readFromHereLabel', { title: passage.storyTitle })}
      className={stepButtonClass}
    >
      {t('website.landing.readFromHere')}
    </Link>
  );
}

/**
 * The end of every step: its one button, if it has one, then "Another passage", which asks for a
 * passage from another story and starts a new guess.
 *
 * @param props.children - the step's one button
 * @param props.isOneLine - on a wide card, "Another passage" stands beside the button (the first
 *   step); without it, it stands underneath at every width
 * @param props.onAnother - asks for a passage from another story
 * @returns the two actions, centered
 */
function StepActions({
  children,
  isOneLine = false,
  onAnother,
}: {
  children?: ReactNode;
  isOneLine?: boolean;
  onAnother: () => void;
}) {
  const { t } = useTranslation();
  return (
    <div
      className={cn(
        'relative flex flex-col items-center gap-2',
        isOneLine && '@min-[420px]:flex-row @min-[420px]:justify-center @min-[420px]:gap-4',
      )}
    >
      {children}
      <button type="button" onClick={onAnother} className={buttonClassName({ variant: 'text' })}>
        <ActionIcon name="shuffle" size={20} className="shrink-0" />
        {t('website.landing.anotherPassage')}
      </button>
    </div>
  );
}

/**
 * Renders the guess: the question's button first, then the choices once asked.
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
  // Step 1: before the guess, the question's button (the source stays hidden). The button goes
  // away on a press, so the focus moves to the first choice, without scrolling the page (the top
  // bar's scroll padding would otherwise pull it up).
  if (!isOpen) {
    const open = () => {
      setIsOpen(true);
      requestAnimationFrame(() =>
        choicesRef.current?.querySelector('button')?.focus({ preventScroll: true }),
      );
    };
    return (
      <StepActions isOneLine onAnother={onAnother}>
        <button type="button" aria-expanded={false} onClick={open} className={stepButtonClass}>
          <ActionIcon name="eye" size={20} className="shrink-0" />
          {t('website.landing.guessButton')}
        </button>
      </StepActions>
    );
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
        <Choices passage={passage} pickedIndex={pickedIndex} onPick={setPickedIndex} />
      </div>
      {/* Always on the page, so a screen reader reads the answer the moment it appears. */}
      <div aria-live="polite">
        {pickedChoice !== undefined && (
          <GuessResult passage={passage} wasRight={isRightChoice(pickedChoice, passage)} />
        )}
      </div>
      <StepActions onAnother={onAnother}>
        {pickedChoice !== undefined && <ReadFromHere passage={passage} />}
      </StepActions>
    </div>
  );
}
