/**
 * PlanShareBlock: "Share the plan without spoilers" (S1-E11-97; Anna's drawing of 23 Dec 2026):
 * pick how far a reader has got, and the card shows the characters that reader sees. The rule is
 * the planner's: each character shows from the chapter the writer picked. Nothing is stored or sent.
 *
 * The buttons are the different chapters in the block's own lines, and the second one is chosen
 * first, so the card opens with something shown and something still to come.
 * Who shows it: ToolBlockView. What it calls: SplitBand, Chip, PlanPersonRow, parseSharedPeople
 * and useTriedValue.
 */
import { useId } from 'react';

import { Chip } from '@/components/ui/Chip';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { useTriedValue } from '../../hooks/useTriedValue';
import { wordsOf } from '../../lib/blocks';
import { parseSharedPeople } from '../../lib/planSample';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

import { PlanPersonRow } from './plan/PlanPersonRow';
import { SplitBand } from './SplitBand';

/** What the block needs. */
interface PlanShareBlockProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/**
 * The chapter buttons.
 *
 * @returns the label and one button a chapter, the chosen one pressed
 */
function ChapterPicker(props: {
  label: string;
  chapters: readonly number[];
  reached: number;
  onPick: (chapter: number) => void;
}) {
  const { t } = useLandingPageTranslation();
  const labelId = useId();
  return (
    <div className="flex flex-col gap-3 pt-2">
      <p id={labelId} className="m-0 type-label font-semibold text-ink-heading">
        {props.label}
      </p>
      <div role="group" aria-labelledby={labelId} className="flex flex-wrap gap-2">
        {props.chapters.map((chapter) => (
          <Chip
            key={chapter}
            isPressed={chapter === props.reached}
            onPressedChange={() => props.onPick(chapter)}
          >
            {t('planShare.chapter', { number: chapter })}
          </Chip>
        ))}
      </div>
    </div>
  );
}

/**
 * Renders the band.
 *
 * @returns the section
 */
export function PlanShareBlock({ block, language }: PlanShareBlockProps) {
  const { t } = useLandingPageTranslation();
  const people = parseSharedPeople(wordsOf(block, language, 'shared_cast'));
  // Step 1: the different chapters, in order, and the one the reader has reached.
  const chapters = [...new Set(people.map((person) => person.chapter))].sort((a, b) => a - b);
  const [chosen, setChosen] = useTriedValue(
    `${block.id}-reached`,
    String(chapters[1] ?? chapters[0] ?? 1),
  );
  const reached = Number(chosen);
  return (
    <SplitBand
      block={block}
      language={language}
      underWords={
        <ChapterPicker
          label={wordsOf(block, language, 'reached_label')}
          chapters={chapters}
          reached={reached}
          onPick={(chapter) => setChosen(String(chapter))}
        />
      }
    >
      {/* Step 2: what that reader sees. The height stays, so the page doesn't jump. */}
      <div className="flex min-h-[400px] min-w-0 flex-col gap-1 rounded-card bg-paper p-5 sm:min-h-[380px] sm:p-6">
        <h3 className="m-0 type-heading text-ink-heading">{wordsOf(block, language, 'title')}</h3>
        <p className="m-0 type-meta text-ink-muted">{wordsOf(block, language, 'story_name')}</p>
        <ul aria-live="polite" className="m-0 list-none divide-y divide-hairline p-0">
          {people.map((person, place) =>
            person.chapter > reached ? null : (
              <li key={person.name} className="flex items-center gap-3 py-3">
                <PlanPersonRow person={person} place={place}>
                  <span className="shrink-0 type-meta text-ink-muted">
                    {person.chapter === 1
                      ? t('planShare.fromStart')
                      : t('planShare.fromChapter', { number: person.chapter })}
                  </span>
                </PlanPersonRow>
              </li>
            ),
          )}
        </ul>
      </div>
    </SplitBand>
  );
}
