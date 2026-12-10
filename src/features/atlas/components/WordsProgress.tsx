/**
 * WordsProgress: the Words block in the story card at the top of the at-a-glance page: the words
 * written against the story's target (story S1-E17-06: "as a number and a progress bar with a text
 * equivalent"; redrawn in NEWLOOK-8a as board E21's hero draws it: "Words", "31,640" in
 * Literata, "of 40,000 · 79% of the target", then the bar).
 *
 * The numbers are real text, and the bar is a <progress> element whose value screen readers
 * announce, with the percentage written under it, so nothing depends on the bar alone.
 * Numbers use the interface language's separators (DoD: locale-aware numbers).
 * A book of poems passes its own heading and count ("Poems", "8", "of 30 · 27% of the target";
 * NEWLOOK-8a-2, board E38).
 * Who uses it: StorySummary and PoemNumbers. What it calls: lib/planProgress.ts.
 */

import { percentOfTarget } from '../lib/planProgress';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/**
 * Renders the words block.
 *
 * @param props.wordsWritten - words in the story's chapters
 * @param props.wordTarget - the plan's target
 * @param props.heading - the block's heading; "Words" when not given
 * @returns the label, the numbers, the bar and the line under it
 */
export function WordsProgress({
  wordsWritten,
  wordTarget,
  heading,
}: {
  wordsWritten: number;
  wordTarget: number;
  heading?: string;
}) {
  const { t, i18n } = useAtlasTranslation();
  const numbers = new Intl.NumberFormat(i18n.language);
  const percent = percentOfTarget(wordsWritten, wordTarget);
  return (
    <div className="flex min-w-0 flex-col">
      <h3 id="atlas-words-heading" className="m-0 type-meta font-normal">
        {heading ?? t('words.heading')}
      </h3>
      <p className="m-0 type-h2 text-ink-heading">{numbers.format(wordsWritten)}</p>
      <p id="atlas-words-percent" className="m-0 type-meta">
        {t('wordsCard.target', { target: numbers.format(wordTarget), percent })}
      </p>
      <progress
        className="tmc-atlas-progress mt-2 h-2 w-full"
        max={100}
        value={percent}
        aria-labelledby="atlas-words-heading"
        aria-describedby="atlas-words-percent"
      />
    </div>
  );
}
