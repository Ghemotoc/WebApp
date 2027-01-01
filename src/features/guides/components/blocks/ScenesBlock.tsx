/**
 * ScenesBlock: two or more scenes beside each other, so a writer compares them (story S1-E11-126; boards
 * A13n-Guide and A13n-GuideBlocks).
 *
 * The length of the scenes decides how many stand in a row (guideBlockLayout.ts); on a phone they stand
 * under each other. When the scenes have marked phrases, those are the answers: "Show the answers" is
 * closed at first and no mark shows, and opening it marks the phrases and lists the notes under it.
 * The notes are numbered through every card.
 * Who shows it: GuideBlockView. What it calls: SceneCard and NumberedNotes.
 */
import { useState } from 'react';

import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import { withBrand } from '@/features/website/lib/brandText';
import { cn } from '@/lib/utils';
import type { GuideBlock } from '@/schemas/guideBlocks';

import { hasExplanation, sceneColumns, type GuideSceneCard } from '../../lib/guideBlockLayout';
import { useGuidePageTranslation } from '../../registerGuidePageTranslations';
import { NumberedNotes } from './GuideWords';
import { ExplainedSceneCard, PaperSceneCard } from './SceneCard';

/** The grid for each number of cards in a row, from 768 px. */
const gridClasses = { 1: '', 2: 'md:grid-cols-2', 3: 'md:grid-cols-3' } as const;

/**
 * Each card's phrases with the numbers of their notes, counted through every card.
 *
 * @param cards - the cards
 * @returns one list a card
 */
function numberedPhrases(cards: readonly GuideSceneCard[]) {
  return cards.map((card, cardIndex) => {
    const before = cards.slice(0, cardIndex).flatMap(({ marks = [] }) => marks).length;
    return (card.marks ?? []).map(({ phrase }, index) => ({ phrase, number: before + index + 1 }));
  });
}

/** "Show the answers": the button and, once open, the notes. */
function SceneAnswers(props: {
  notes: readonly string[];
  language: string;
  onOpenChange: (isOpen: boolean) => void;
}) {
  const { t } = useGuidePageTranslation();
  return (
    <details
      onToggle={(event) => props.onOpenChange(event.currentTarget.open)}
      className="group rounded-card border border-border bg-surface-inner"
    >
      <summary className="flex min-h-14 cursor-pointer list-none items-center gap-3 px-5 type-label text-ink-heading md:px-6 [&::-webkit-details-marker]:hidden">
        <ChevronDownIcon
          aria-hidden="true"
          size={16}
          className="shrink-0 transition-transform group-open:rotate-180 motion-reduce:transition-none"
        />
        {t('guidePage.showAnswers')}
      </summary>
      <div className="px-5 pt-2 pb-6 md:px-6">
        <NumberedNotes notes={props.notes} language={props.language} />
      </div>
    </details>
  );
}

/**
 * Renders the scenes.
 *
 * @param props.block - the question above and the cards
 * @param props.language - the guide's language
 * @returns the question, the cards and the answers
 */
export function ScenesBlock(props: {
  block: Extract<GuideBlock, { type: 'scenes' }>;
  language: string;
}) {
  const { block, language } = props;
  const [areAnswersOpen, setAreAnswersOpen] = useState(false);
  // Step 1: one look for every card of the block, and the answers with their numbers.
  const Card = block.cards.some(hasExplanation) ? ExplainedSceneCard : PaperSceneCard;
  const phrases = numberedPhrases(block.cards);
  const notes = block.cards.flatMap(({ marks = [] }) => marks.map(({ note }) => note));
  const columns = sceneColumns(block.cards);
  const question = withBrand(block.question ?? '').trim();
  return (
    <div className="flex flex-col gap-6">
      {question !== '' && (
        <p className="m-0 max-w-none type-heading wrap-anywhere text-ink-heading">{question}</p>
      )}
      <ul className={cn('m-0 grid list-none grid-cols-1 gap-4 p-0 md:gap-6', gridClasses[columns])}>
        {block.cards.map((card, index) => (
          <li
            key={`${index}-${card.title}`}
            // Two in a row: the last of an odd number takes the full width.
            className={cn('min-w-0', columns === 2 && 'md:last:odd:col-span-2')}
          >
            <Card
              card={card}
              language={language}
              phrases={areAnswersOpen ? (phrases[index] ?? []) : []}
            />
          </li>
        ))}
      </ul>
      {notes.length > 0 && (
        <SceneAnswers notes={notes} language={language} onOpenChange={setAreAnswersOpen} />
      )}
    </div>
  );
}
