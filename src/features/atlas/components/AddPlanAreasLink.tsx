/**
 * AddPlanAreasLink: "+ Add Characters and Relationships" under the plan's sections (NEWLOOK-8a-2,
 * board E38).
 *
 * A category starts its plan with some areas only (a book of poems with Notes and Order of
 * poems); this text button adds the ones the plan doesn't show yet, so a poet who wants a cast
 * gets Characters and Relationships in one press. It is a button (it changes the plan), drawn as
 * the board's raspberry underlined words with a plus. Nothing shows once every area is there.
 * Saving it sets story_plans.added_areas to the areas shown plus the missing ones; the menu then
 * reads the new areas from atlas_section_counts().
 * Who uses it: AtlasSectionNav (desktop column). What it calls: useStoryPlan's savePlan and
 * lib/planAreas.ts.
 */
import { useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Notice } from '@/components/ui/Notice';

import { useStoryPlan } from '../hooks/useStoryPlan';
import { missingAreas, type PlanArea } from '../lib/planAreas';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** Each area's name, the same words as its menu row. */
const areaNameKeys: Record<PlanArea, string> = {
  characters: 'nav.characters',
  relationships: 'nav.connections',
  world: 'nav.bible',
  storyline: 'nav.storyline',
};

/**
 * Renders the button, or nothing when the plan already shows every area.
 *
 * @param props.slug - the story open now
 * @param props.areas - the areas the plan shows, or undefined while they load
 * @returns the button, or null
 */
export function AddPlanAreasLink({
  slug,
  areas,
}: {
  slug: string;
  areas: readonly PlanArea[] | undefined;
}) {
  const { t, i18n } = useAtlasTranslation();
  const { savePlan } = useStoryPlan(slug);
  const [isBusy, setIsBusy] = useState(false);
  const [failed, setFailed] = useState(false);
  if (areas === undefined) return null;
  const missing = missingAreas(areas);
  if (missing.length === 0) return null;
  // "Characters and Relationships", joined the language's way.
  const names = new Intl.ListFormat(i18n.language, { type: 'conjunction' }).format(
    missing.map((area) => t(areaNameKeys[area])),
  );

  /** Adds the missing areas, or says plainly that it couldn't. */
  async function add() {
    setIsBusy(true);
    setFailed(false);
    try {
      await savePlan('areas', [...(areas ?? []), ...missing]);
    } catch {
      setFailed(true);
    } finally {
      setIsBusy(false);
    }
  }

  return (
    <div className="flex min-w-0 flex-col gap-2">
      <button
        type="button"
        disabled={isBusy}
        onClick={() => void add()}
        className="flex min-h-6 cursor-pointer items-center gap-2 border-0 bg-transparent p-0 text-left type-label text-link underline"
      >
        <ActionIcon name="plus" size={16} />
        {t('nav.addAreas', { areas: names })}
      </button>
      <div aria-live="polite">
        {failed && <Notice tone="error">{t('nav.addAreasFailed')}</Notice>}
      </div>
    </div>
  );
}
