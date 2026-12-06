/**
 * StoryWorldLinks: "Shared by the writer" on a story's page, a card for each part of the plan its
 * writer shares (story S1-E17-33: "when I open the story page, then tabs or links for those
 * areas show … and none for areas that are off").
 *
 * Nothing shows while nothing is shared, or for a reader the story's rules keep out (the
 * database answers the same for both). Since NEWLOOK-5a (board B01 `.acards`): the heading, the
 * meta line "From the writer's Story Atlas." and one box per area, 12 px apart: a 40 px icon tile,
 * the area's name and a short line saying what it holds, and an arrow. The board's lines name the
 * characters ("Ana, Teo, Mrs Dobre and 6 more"); until the public plan sends names, each area has
 * a fixed line (docs/board-fixes.md, "B01 Shared by the writer").
 * Texts live in reading.json, so the story page doesn't load all of Story Atlas's texts.
 * Who uses it: StoryPage. What it calls: usePublicPlan (get_public_story_plan()) and
 * lib/publicPlanAreas.ts from src/features/atlas.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { ActionIcon, type ActionIconName } from '@/components/icons/ActionIcon';
import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { usePublicPlan } from '@/features/atlas/hooks/usePublicPlan';
import type { PlanArea } from '@/features/atlas/api/publicPlan';
import { areaPaths, readerPlanBase } from '@/features/atlas/lib/publicPlanAreas';

/** The line icon in each area's tile. */
const areaIcons: Record<PlanArea, ActionIconName> = {
  characters: 'people',
  relationship_map: 'link',
  family_tree: 'people',
  bible: 'globe',
  timeline: 'clock',
};

/**
 * Renders the cards, or nothing.
 *
 * @param props.storySlug - the story's address
 * @returns the section, or null while nothing is shared
 */
export function StoryWorldLinks({ storySlug }: { storySlug: string }) {
  const { t } = useTranslation('reading');
  const { plan } = usePublicPlan(storySlug);
  if (!plan || plan.areas.length === 0) return null;
  return (
    <section aria-labelledby="story-world-heading" className="grid content-start gap-4">
      <div className="grid gap-1">
        <h2 id="story-world-heading" className="m-0 type-heading text-ink-heading">
          {t('storyPage.world.sharedHeading')}
        </h2>
        <p className="m-0 type-meta text-ink-muted">{t('storyPage.world.fromAtlas')}</p>
      </div>
      <ul className="m-0 grid list-none gap-3 p-0">
        {plan.areas.map((area) => (
          <li key={area}>
            {/* One box per area (kit `.acard`): the box fill, 16 px round, 14 px gaps. */}
            <Link
              to={`${readerPlanBase(plan.storySlug)}/${areaPaths[area]}`}
              className="flex items-center gap-4 rounded-card bg-surface px-4 py-3 text-ink no-underline hover:underline"
            >
              <span className="inline-flex size-10 flex-none items-center justify-center rounded-field bg-surface-inner">
                <ActionIcon name={areaIcons[area]} size={20} />
              </span>
              <span className="flex min-w-0 flex-col">
                <span className="type-label font-semibold text-ink">
                  {t(`storyPage.world.areas.${area}`)}
                </span>
                <span className="type-meta text-ink-muted">
                  {t(`storyPage.world.areaNotes.${area}`)}
                </span>
              </span>
              <span className="ml-auto text-ink-muted" aria-hidden="true">
                <ChevronRightIcon size={16} />
              </span>
            </Link>
          </li>
        ))}
      </ul>
    </section>
  );
}
