/**
 * HowToLists: Materials and Tools of a How-to chapter (COOK-3b, board K02), side by side from
 * 768 px and one under the other below, each row with a tick the reader presses as they gather
 * things. The ticks stay on this device (useRecipeTicks, one list each).
 * Who uses it: HowToChapter. What it calls: TickButton, materialAmountText() and materialName().
 */
import { cn } from '@/lib/utils';
import type { HowToFields } from '@/schemas/layoutFields';

import { useRecipeTranslation } from '../registerRecipeTranslations';

import { materialAmountText, materialName } from './howToReading';
import { TickButton } from './TickButton';
import type { RecipeTicks } from './useRecipeTicks';

/** One row of either list: the tick, the amount (materials only) and the words. */
function ListRow(props: { place: number; amount: string; name: string; ticks: RecipeTicks }) {
  const { t } = useRecipeTranslation();
  const isTicked = props.ticks.isTicked(props.place);
  return (
    <li className={cn('flex items-start gap-3 py-2', isTicked && 'text-ink-muted')}>
      <TickButton
        isTicked={isTicked}
        label={t('ingredients.gotIt', {
          item: [props.amount, props.name].filter(Boolean).join(' '),
        })}
        onToggle={() => props.ticks.toggle(props.place)}
      />
      {props.amount !== '' && <span className="min-w-16 font-semibold">{props.amount}</span>}
      <span className={cn(isTicked && 'line-through')}>{props.name}</span>
    </li>
  );
}

/** What the two lists need. */
export interface HowToListsProps {
  fields: HowToFields;
  materialTicks: RecipeTicks;
  toolTicks: RecipeTicks;
}

/**
 * Renders Materials and Tools.
 *
 * @returns the two lists, each only when the writer filled it
 */
export function HowToLists({ fields, materialTicks, toolTicks }: HowToListsProps) {
  const { t, i18n } = useRecipeTranslation();
  if (fields.materials.length === 0 && fields.tools.length === 0) return null;
  return (
    <div className="mb-8 grid gap-6 md:grid-cols-2">
      {fields.materials.length > 0 && (
        <section aria-labelledby="how-to-materials" className="flex flex-col gap-3">
          <h2 id="how-to-materials" className="m-0 type-heading text-ink-heading">
            {t('howTo.materials')}
          </h2>
          <ul className="m-0 list-none p-0">
            {fields.materials.map((row, place) => (
              <ListRow
                key={place}
                place={place}
                amount={materialAmountText(row, i18n.language)}
                name={materialName(row)}
                ticks={materialTicks}
              />
            ))}
          </ul>
        </section>
      )}
      {fields.tools.length > 0 && (
        <section aria-labelledby="how-to-tools" className="flex flex-col gap-3">
          <h2 id="how-to-tools" className="m-0 type-heading text-ink-heading">
            {t('howTo.tools')}
          </h2>
          <ul className="m-0 list-none p-0">
            {fields.tools.map((tool, place) => (
              <ListRow key={place} place={place} amount="" name={tool} ticks={toolTicks} />
            ))}
          </ul>
        </section>
      )}
    </div>
  );
}
