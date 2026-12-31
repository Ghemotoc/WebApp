/**
 * WayPicker: "How do you want to show you teach?", one radio card for each way on offer (story
 * S1-E2-11, criterion 1; board Onboarding 2.5, step 3).
 *
 * Who shows it: TeacherBadgeForm, only while openTeacherCheckWays holds more than one way. Real radio
 * buttons in a fieldset, so the arrow keys move between the ways and a screen reader hears the legend first (WCAG 1.3.1, 2.1.1). The chosen card
 * gets a plum border as well as the checked radio, so colour is never the only sign.
 */

import { cn } from '@/lib/utils';

import type { TeacherCheckWay } from '../api/teacherBadge';
import { openTeacherCheckWays } from '../openTeacherCheckWays';

import { useTeacherBadgeTranslation } from '../registerTeacherBadgeTranslations';

/** What the picker needs. */
export interface WayPickerProps {
  /** Tells the radio group apart when the form shows twice on a page. */
  idPrefix: string;
  chosen: TeacherCheckWay;
  onChoose: (way: TeacherCheckWay) => void;
}

/**
 * Renders the cards.
 *
 * @returns the fieldset
 */
export function WayPicker({ idPrefix, chosen, onChoose }: WayPickerProps) {
  const { t } = useTeacherBadgeTranslation();
  return (
    <fieldset className="m-0 min-w-0 border-0 p-0">
      <legend className="mb-3 p-0 type-body font-semibold text-ink">{t('wayLegend')}</legend>
      <div className="grid grid-cols-[repeat(auto-fit,minmax(min(100%,320px),1fr))] gap-3">
        {openTeacherCheckWays.map((way) => (
          <label
            key={way}
            className={cn(
              'grid cursor-pointer grid-cols-[auto_1fr] gap-x-3 rounded-field border bg-surface p-4 has-focus-visible:outline-2 has-focus-visible:outline-offset-2 has-focus-visible:outline-(--focus-ring)',
              way === chosen ? 'border-2 border-primary' : 'border-border',
            )}
          >
            <input
              type="radio"
              name={`${idPrefix}-teacher-way`}
              value={way}
              checked={way === chosen}
              onChange={() => onChoose(way)}
              className="row-span-2 mt-1 size-6 shrink-0 cursor-pointer accent-(--link)"
            />
            <span className="block type-body font-semibold text-ink">{t(`ways.${way}.title`)}</span>
            <span className="mt-1 block type-body leading-relaxed text-ink-muted">
              {t(`ways.${way}.text`)}
            </span>
          </label>
        ))}
      </div>
    </fieldset>
  );
}
