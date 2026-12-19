/**
 * HowToSafetyNotes: the Safety notes box of a How-to chapter (COOK-3b, board K02), placed before
 * the steps so nobody meets it halfway through cutting, and never folded away. The notes are the
 * writer's own words: each paragraph or line becomes one point.
 * Who uses it: HowToChapter. What it calls: ActionIcon (the shield).
 */
import { ActionIcon } from '@/components/icons/ActionIcon';

import { useRecipeTranslation } from '../registerRecipeTranslations';

/**
 * Renders the box.
 *
 * @param props.notes - the writer's safety notes, or undefined
 * @returns the box, or nothing when the writer wrote none
 */
export function HowToSafetyNotes({ notes }: { notes: string | undefined }) {
  const { t } = useRecipeTranslation();
  const points = (notes ?? '')
    .split(/\n+/)
    .map((point) => point.trim())
    .filter((point) => point !== '');
  if (points.length === 0) return null;
  return (
    <section
      aria-labelledby="how-to-safety"
      className="mb-8 rounded-card border border-border bg-surface px-5 py-4"
    >
      <h2
        id="how-to-safety"
        className="m-0 mb-2 flex items-center gap-2 type-subheading text-ink-heading"
      >
        <ActionIcon name="shield" aria-hidden="true" />
        {t('howTo.safetyNotes')}
      </h2>
      <ul className="m-0 flex flex-col gap-2 pl-6 type-long">
        {points.map((point, index) => (
          <li key={index}>{point}</li>
        ))}
      </ul>
    </section>
  );
}
