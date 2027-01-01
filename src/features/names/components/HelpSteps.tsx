/**
 * HelpSteps: the questions of "Help me pick" about the language and the letter, and then the name
 * (S1-E3-28; in a file of its own since S1-E3-34).
 *
 * It asks for names of the kind around it (NamesKindContext). A language with one list has no letter
 * step. Nothing is kept: the answers live in this component only.
 * Who shows it: HelpMePick. What it calls: LanguageFinder and random_character_names().
 */
import { useEffect, useRef, useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { LoadFailedLine } from '@/components/ui/LoadFailedLine';
import { letterOfSlug } from '@/lib/characterNames';

import type { ListedLanguage } from '../api/characterNames';
import { useRandomNames } from '../hooks/useCharacterNames';
import { spokenLanguageOf, useLanguagesLine } from '../hooks/useNameOrigin';
import { letterClass, letterGridClass, letterLines } from '../lib/letterGrid';
import { useNamesTranslation } from '../registerNamesTranslations';

import { HelpQuestion } from './HelpQuestion';
import { LanguageFinder } from './LanguageFinder';
import { NameMeaning } from './NameMeaning';
import { UseNameLink } from './UseNameLink';

/** The letters for "Any language". */
const plainLetters = Array.from('abcdefghijklmnopqrstuvwxyz');

/** The step on show. */
type Step = 'language' | 'letter' | 'result';

/** What somebody answered; null is "any". */
interface Answers {
  languageSlug: string | null;
  letter: string | null;
}

/** Before the first answer. */
const noAnswers: Answers = { languageSlug: null, letter: null };

/**
 * The letters to choose from after a language was picked.
 *
 * @param languages - the languages with their letters
 * @param slug - the language, or null for any
 * @returns the letters; empty for a language with one list
 */
function lettersOf(languages: ListedLanguage[], slug: string | null): string[] {
  if (slug === null) return plainLetters;
  return languages.find((language) => language.slug === slug)?.letters ?? [];
}

/** What the letter step needs. */
interface LetterStepProps {
  /** How many questions came before "language". */
  before: number;
  letters: string[];
  onPick: (letter: string | null) => void;
  onBack: () => void;
}

/**
 * The last question: any letter first, then the letters.
 *
 * @returns the question with its buttons
 */
function LetterStep({ before, letters, onPick, onBack }: LetterStepProps) {
  const { t } = useNamesTranslation();
  return (
    <HelpQuestion step={before + 2} steps={before + 2} question={t('helper.letter')} takesFocus>
      <button
        type="button"
        onClick={() => onPick(null)}
        className={buttonClassName({ variant: 'secondary' }, 'mt-3 h-12 w-full sm:mt-5')}
      >
        {t('helper.anyLetter')}
      </button>
      <div className={`mt-3 ${letterGridClass}`} style={letterLines(letters)}>
        {letters.map((letter) => (
          <button key={letter} type="button" onClick={() => onPick(letter)} className={letterClass}>
            {letterOfSlug(letter)}
          </button>
        ))}
      </div>
      <button
        type="button"
        onClick={onBack}
        className={buttonClassName({ variant: 'text' }, 'mt-4 self-start')}
      >
        {t('helper.back')}
      </button>
    </HelpQuestion>
  );
}

/**
 * The name picked from the answers.
 *
 * @param props.pick - the mutation that picks names
 * @param props.language - the language somebody picked, or null for any
 * @param props.onAgain - asks for another name with the same answers
 * @param props.onRestart - goes back to the first question
 * @returns the name and its actions; the box takes the focus, so the name is read out
 */
function Result(props: {
  pick: ReturnType<typeof useRandomNames>;
  language: string | null;
  onAgain: () => void;
  onRestart: () => void;
}) {
  const { t } = useNamesTranslation();
  const languagesOf = useLanguagesLine();
  const boxRef = useRef<HTMLDivElement>(null);
  const card = props.pick.data?.[0];
  useEffect(() => boxRef.current?.focus({ preventScroll: true }), []);
  return (
    <div ref={boxRef} tabIndex={-1} className="flex min-w-0 flex-col outline-none">
      <div aria-live="polite" className="flex min-h-16 flex-col">
        {card !== undefined && (
          <>
            <p className="m-0 type-title font-semibold text-on-card wrap-anywhere sm:type-display">
              <bdi lang={spokenLanguageOf(card)}>{card.name}</bdi>
            </p>
            <NameMeaning name={card} className="mt-2 type-lead text-on-card" />
            {/* The language that was picked, also when others use the name too. */}
            <p className="m-0 mt-2 type-meta text-on-card">{props.language ?? languagesOf(card)}</p>
          </>
        )}
      </div>
      {props.pick.isError && <LoadFailedLine />}
      <div className="mt-5 flex flex-wrap items-center gap-x-6 gap-y-2">
        <button
          type="button"
          onClick={props.onAgain}
          className={buttonClassName({ variant: 'secondary' })}
        >
          <ActionIcon name="shuffle" size={20} className="shrink-0" />
          {t('card.surprise')}
        </button>
        {card !== undefined && <UseNameLink name={card.name} />}
        <button
          type="button"
          onClick={props.onRestart}
          className={buttonClassName({ variant: 'text' })}
        >
          {t('helper.again')}
        </button>
      </div>
    </div>
  );
}

/**
 * The step on show, the answers so far and what each press does.
 *
 * @param languages - the languages with their letters
 * @returns the state and the presses
 */
function useSteps(languages: ListedLanguage[]) {
  const [step, setStep] = useState<Step>('language');
  const [answers, setAnswers] = useState(noAnswers);
  // The first question takes the focus only when somebody comes back to it.
  const [hasStarted, setHasStarted] = useState(false);
  const pick = useRandomNames();

  /** Shows a name for the answers. */
  const showName = (chosen: Answers) => {
    setAnswers(chosen);
    setStep('result');
    pick.mutate({ ...chosen, howMany: 1 });
  };
  /** Keeps the language and asks for the letter, or shows a name when there are no letters. */
  const pickLanguage = (languageSlug: string | null) => {
    setHasStarted(true);
    const chosen = { languageSlug, letter: null };
    if (lettersOf(languages, languageSlug).length === 0) {
      showName(chosen);
      return;
    }
    setAnswers(chosen);
    setStep('letter');
  };
  /** The language again, with no answers and no name. */
  const backToLanguage = () => {
    pick.reset();
    setAnswers(noAnswers);
    setStep('language');
  };
  return { step, answers, hasStarted, pick, showName, pickLanguage, backToLanguage };
}

/** What the steps need. */
interface HelpStepsProps {
  /** The languages to choose from. */
  languages: ListedLanguage[];
  /** Goes back to "What's missing?"; undefined while the language is the first question. */
  onFirstQuestion?: () => void;
}

/**
 * Renders the step on show.
 *
 * @returns a question or the name
 */
export function HelpSteps({ languages, onFirstQuestion }: HelpStepsProps) {
  const { t } = useNamesTranslation();
  const { step, answers, ...steps } = useSteps(languages);
  const before = onFirstQuestion === undefined ? 0 : 1;
  if (step === 'result') {
    return (
      <Result
        pick={steps.pick}
        language={languages.find(({ slug }) => slug === answers.languageSlug)?.label ?? null}
        onAgain={() => steps.showName(answers)}
        onRestart={onFirstQuestion ?? steps.backToLanguage}
      />
    );
  }
  if (step === 'letter') {
    return (
      <LetterStep
        before={before}
        letters={lettersOf(languages, answers.languageSlug)}
        onPick={(letter) => steps.showName({ ...answers, letter })}
        onBack={steps.backToLanguage}
      />
    );
  }
  return (
    <HelpQuestion
      step={before + 1}
      steps={before + 2}
      question={t('helper.language')}
      takesFocus={before > 0 || steps.hasStarted}
    >
      <div className="mt-3 rounded-field bg-surface-inner p-3 sm:mt-5">
        <LanguageFinder isShort languages={languages} onPick={steps.pickLanguage} />
      </div>
      {onFirstQuestion !== undefined && (
        <button
          type="button"
          onClick={onFirstQuestion}
          className={buttonClassName({ variant: 'text' }, 'mt-4 self-start')}
        >
          {t('helper.back')}
        </button>
      )}
    </HelpQuestion>
  );
}
