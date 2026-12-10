/**
 * PlanShelf: one coloured shelf of plans on /plan (board E20, kit `.bhead2` and `.plans`;
 * NEWLOOK-8a).
 *
 * As drawn: the shelf's name in the heading type with its count beside it in the meta type ("In
 * progress 4 plans · newest edit first"), then a band in the shelf's colour (lilac in progress,
 * yellow finished, sky on hold, the Library's bookshelf colours) holding the plan cards: two
 * across from 1024 px for the wide In progress shelf, one across on the half-width shelves. The
 * cards are a list named by the heading.
 * Who uses it: AtlasHomePage. What it calls: PlanCard for each plan, designsForRow so neighbours
 * never share a drawn cover.
 */
import { automaticCoverFor, designsForRow } from '@/components/covers/automaticCover';
import type { MyStory } from '@/features/writing/api/stories';
import { cn } from '@/lib/utils';

import type { StoryPlanSummary } from '../api/storyPlanList';
import type { PlanGroupKind } from '../lib/planGroups';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { PlanCard } from './PlanCard';

/** One plan and its story, as the shelf draws it. */
export interface PlanShelfItem {
  story: MyStory;
  plan: StoryPlanSummary;
}

/** What one shelf needs. */
export interface PlanShelfProps {
  kind: PlanGroupKind;
  items: PlanShelfItem[];
  /** True for the full-width shelf, which sets its cards two across from 1024 px. */
  isWide: boolean;
}

/** Each shelf's band colour, as board E20 draws it. */
const shelfColours: Record<PlanGroupKind, string> = {
  inProgress: 'bg-card-lilac',
  finished: 'bg-card-yellow',
  onHold: 'bg-card-sky',
};

/**
 * Renders the shelf.
 *
 * @returns a section with its heading and the band of cards
 */
export function PlanShelf({ kind, items, isWide }: PlanShelfProps) {
  const { t } = useAtlasTranslation();
  const headingId = `atlas-shelf-${kind}`;
  // Automatic covers come from each story's ID; two neighbours never share a design (S1-E3-13).
  const covers = designsForRow(items.map((item) => item.story));
  // Only the first shelf says its order; the board names it once, on In progress.
  const countText = t('home.shelfCount', { count: items.length });
  const countLine = kind === 'inProgress' ? `${countText} · ${t('home.newestFirst')}` : countText;
  return (
    <section aria-labelledby={headingId} className="flex min-w-0 flex-col gap-3">
      <div className="flex flex-wrap items-baseline gap-x-3 gap-y-1">
        <h2 id={headingId} className="m-0 type-heading text-ink-heading">
          {t(`home.shelf.${kind}`)}
        </h2>
        <span className="type-meta text-ink-muted">{countLine}</span>
      </div>
      <ul
        aria-labelledby={headingId}
        className={cn(
          'm-0 grid list-none grid-cols-1 gap-4 rounded-card p-4 min-[1024px]:p-5',
          isWide && 'min-[1024px]:grid-cols-2',
          shelfColours[kind],
        )}
      >
        {items.map((item, index) => (
          <PlanCard
            key={item.story.id}
            story={item.story}
            plan={item.plan}
            cover={covers[index] ?? automaticCoverFor(item.story.id)}
          />
        ))}
      </ul>
    </section>
  );
}
