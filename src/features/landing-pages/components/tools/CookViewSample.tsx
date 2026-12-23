/**
 * CookViewSample: the cook view's step with the sample recipe of a public page (S1-E11-99). It
 * opens on the step marked "start". The step a visitor moved to stays while the tab is open, also
 * when the language changes; nothing is stored or sent.
 * Who shows it: CookViewBlock, as a lazy chunk. What it calls: CookStepPanel, parseSampleSteps and
 * useTriedValue.
 */
import { CookStepPanel } from '@/features/reading/recipe/CookStepPanel';

import { useTriedValue } from '../../hooks/useTriedValue';
import { parseSampleSteps } from '../../lib/recipeSample';

/**
 * Renders the step.
 *
 * @param props.sampleKey - the block's id, the same in both languages
 * @param props.steps - the field's words
 * @returns the step with its timer and buttons, or null without steps
 */
export default function CookViewSample({ sampleKey, steps }: { sampleKey: string; steps: string }) {
  const sample = parseSampleSteps(steps);
  const [tried, setTried] = useTriedValue(`${sampleKey}-step`, String(sample.start));
  // Staff may shorten the recipe while a tab is open, so the step stays inside it.
  const last = sample.steps.length - 1;
  const step = Math.min(Number(tried), last);
  if (last < 0) return null;
  /** Moves by one step, staying inside the recipe. */
  function move(by: number) {
    setTried(String(Math.min(Math.max(step + by, 0), last)));
  }
  return <CookStepPanel steps={sample.steps} step={step} move={move} isSample />;
}
