/**
 * PublicPlanNav: the row of a story's public areas on the readers' pages (story S1-E17-33:
 * "tabs or links for those areas show … and none for areas that are off").
 *
 * Real links drawn as 40 px chips (board E35, user stories bundle 6, story 6.16; NEWLOOK-8b): the
 * open one filled in Revolver (violet at night) with bold words and aria-current, so it isn't
 * told by colour alone; the others quiet with the control edge. On a narrow screen the row
 * scrolls sideways rather than wrapping. Who uses it: PublicPlanView.
 * What it calls: lib/publicPlanAreas.ts.
 */
import { Link } from 'react-router';

import { cn } from '@/lib/utils';

import type { PlanArea } from '../api/publicPlan';
import { areaPaths } from '../lib/publicPlanAreas';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/**
 * Renders the links.
 *
 * @param props.base - the base address (the readers' or the preview's)
 * @param props.areas - the public areas, in order
 * @param props.current - the area open now
 * @returns the navigation row
 */
export function PublicPlanNav({
  base,
  areas,
  current,
}: {
  base: string;
  areas: PlanArea[];
  current: PlanArea;
}) {
  const { t } = useAtlasTranslation();
  return (
    <nav aria-label={t('publicPlan.navLabel')} className="max-w-full overflow-x-auto">
      <ul className="m-0 inline-flex list-none gap-2 p-0">
        {areas.map((area) => (
          <li key={area}>
            <Link
              to={`${base}/${areaPaths[area]}`}
              aria-current={area === current ? 'page' : undefined}
              className={cn(
                'inline-flex h-10 items-center rounded-field border px-4 type-label whitespace-nowrap no-underline',
                area === current
                  ? 'border-chip-on bg-chip-on font-semibold text-chip-on-text'
                  : 'border-control-border bg-editor-paper font-normal text-ink-heading hover:bg-tint',
              )}
            >
              {t(`publicPlan.areas.${area}`)}
            </Link>
          </li>
        ))}
      </ul>
    </nav>
  );
}
