/**
 * GuessPreview: "In the game", the picked paragraphs as visitors see them on the home page
 * (S1-E11-114; board D24), one at a time with two arrows.
 *
 * It is the home page's own paper and buttons (PassagePaper, LandingPassageGuess), so the preview always
 * looks like the game. The buttons are a picture here: `inert` keeps them from the mouse, the keyboard
 * and screen readers.
 * Who shows it: GuessGamePage. What it calls: PassagePaper, LandingPassageGuess and LandingStyles.
 */
import { useState } from 'react';

import { ChevronLeftIcon } from '@/components/icons/ChevronLeftIcon';
import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { ShelfArrow } from '@/components/ui/ShelfArrows';
import { LandingPassageGuess } from '@/features/website/components/landing/LandingPassageGuess';
import { LandingStyles } from '@/features/website/components/landing/LandingStyles';
import { PassagePaper } from '@/features/website/components/landing/PassagePaper';

import type { GuessGameParagraph } from '../api/guessGame';
import { useGuessGameTranslation } from '../registerGuessGameTranslations';

/** The game's two buttons need a passage; before the guess they show nothing of it. */
const buttonsOnly = {
  passage: '',
  storySlug: 'preview',
  storyTitle: '',
  author: '',
  chapterCode: '',
  chapterTitle: '',
  choices: [],
  memberChapterId: null,
};

/**
 * Renders the preview.
 *
 * @param props.picks - the paragraphs picked now, in the order they were picked
 * @returns the heading with its arrows, and the card or a line while nothing is picked
 */
export function GuessPreview({ picks }: { picks: GuessGameParagraph[] }) {
  const { t } = useGuessGameTranslation();
  const [wanted, setWanted] = useState(0);
  // Unpicking can leave fewer paragraphs than the place shown.
  const index = Math.min(wanted, Math.max(picks.length - 1, 0));
  const shown = picks[index];
  return (
    <section aria-labelledby="guess-game-preview-heading" className="flex min-w-0 flex-col gap-4">
      <div className="flex items-center justify-between gap-4">
        <h2 id="guess-game-preview-heading" className="m-0 type-heading">
          {t('page.previewHeading')}
        </h2>
        <div className="flex gap-2">
          <ShelfArrow
            label={t('page.previous')}
            isDisabled={index === 0}
            onPress={() => setWanted(index - 1)}
          >
            <ChevronLeftIcon size={18} />
          </ShelfArrow>
          <ShelfArrow
            label={t('page.next')}
            isDisabled={index >= picks.length - 1}
            onPress={() => setWanted(index + 1)}
          >
            <ChevronRightIcon size={18} />
          </ShelfArrow>
        </div>
      </div>
      {shown === undefined ? (
        <p className="m-0 type-body text-ink-muted">{t('page.previewEmpty')}</p>
      ) : (
        <div aria-live="polite" className="rounded-card bg-hero p-3 sm:p-5">
          {/* The size of the words and of the quotation mark come from the home page's own rules. */}
          <LandingStyles />
          <PassagePaper passage={shown.passage} label={t('page.previewHeading')}>
            <div inert>
              <LandingPassageGuess passage={buttonsOnly} onAnother={() => undefined} />
            </div>
          </PassagePaper>
        </div>
      )}
    </section>
  );
}
