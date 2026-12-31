/**
 * PublicPlanPage: /s/:storySlug/atlas (it opens the first shared part), /s/:storySlug/atlas/:area, /s/:storySlug/atlas/characters/:itemId and
 * /s/:storySlug/atlas/world/:itemId (GAPS-4), the parts of a story's plan its writer shares with
 * readers (story S1-E17-33).
 *
 * Two columns, as boards E35 to E37 draw them (NEWLOOK-8b): PublicPlanHero (the breadcrumb, "The
 * story's world" and the lead) and PublicPlanView on the left, PublicPlanStoryCard (the story and
 * the reader's place) on the right from 1024 px, under the page below that. The database
 * decides what this reader may see (get_public_story_plan(): the story's rating, blocks,
 * moderation and the writer's switches, S1-E17-32 to S1-E17-35); an area that is off or a story
 * the reader may not read gets the same plain message. No doodles: plain reading pages.
 * Who calls it: src/app/router.tsx. What it calls: usePublicPlan, PublicPlanHero, PublicPlanView and
 * PublicPlanStoryCard.
 */
import { useState } from 'react';
import { Navigate, useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';

import type { PlanArea, PublicPlan } from '../api/publicPlan';
import { CastCardPlaceContext } from '../hooks/castCardPlaceContext';
import { usePublicPlan } from '../hooks/usePublicPlan';
import { areaFromPath, areaPaths, readerPlanBase } from '../lib/publicPlanAreas';
import { findPublicEntry } from '../lib/worldEntries';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { PublicPlanHero } from './PublicPlanHero';
import { PublicPlanStoryCard } from './PublicPlanStoryCard';
import { PublicPlanView } from './PublicPlanView';
import { useFooterPageValues } from '@/app/shell/useFooterPageValues';

/** The heading and the area, once the reader may see it. */
function PublicPlanBody({
  plan,
  area,
  itemId,
}: {
  plan: PublicPlan;
  area: PlanArea;
  itemId: string | undefined;
}) {
  // Where the relationship map puts the card of the person picked (S1-E17-39).
  const [cardPlace, setCardPlace] = useState<HTMLElement | null>(null);
  return (
    // Boards E35 to E37: the page and a 400 px story card, 48 px apart, from 1024 px.
    <div className="grid min-w-0 gap-8 lg:grid-cols-[minmax(0,1fr)_400px] lg:gap-12">
      <div className="flex min-w-0 flex-col gap-8">
        <PublicPlanHero plan={plan} storyAddress={`/s/${plan.storySlug}`} />
        <CastCardPlaceContext value={cardPlace}>
          <PublicPlanView
            plan={plan}
            area={area}
            itemId={itemId}
            base={readerPlanBase(plan.storySlug)}
            isPreview={false}
          />
        </CastCardPlaceContext>
      </div>
      {/* It follows down a tall map, so the card is beside the name that was pressed. */}
      <aside className="flex min-w-0 flex-col gap-6 lg:sticky lg:top-24 lg:self-start">
        <div ref={setCardPlace} className="empty:hidden" />
        <PublicPlanStoryCard plan={plan} />
      </aside>
    </div>
  );
}

/**
 * The area to show, or null when the area is off, unknown or the plan isn't readable.
 *
 * @returns the area readers may open
 */
function shownArea(plan: PublicPlan | null | undefined, area: PlanArea | null): PlanArea | null {
  if (!plan || area === null) return null;
  return plan.areas.includes(area) ? area : null;
}

/**
 * True when there is nothing to show: the reader may not read the story, or the area is off.
 *
 * @returns whether to show the plain "not available" message
 */
function isNothingToShow(plan: PublicPlan | null | undefined, area: PlanArea | null): boolean {
  if (plan === null) return true;
  return plan !== undefined && area === null;
}

/**
 * What the tab's title calls the open page: a world entry's own title on its page (GAPS-4),
 * otherwise the area's name.
 *
 * @returns the entry's title, or null to use the area's name
 */
function openEntryTitle(
  plan: PublicPlan,
  area: PlanArea,
  itemId: string | undefined,
): string | null {
  if (area !== 'bible' || itemId === undefined) return null;
  return findPublicEntry(plan, itemId)?.entry.title ?? null;
}

/**
 * The browser tab's title: the area (or the open world entry) and the story, or the plain "not
 * available" message.
 *
 * @returns the title
 */
function pageTitle(
  t: ReturnType<typeof useAtlasTranslation>['t'],
  plan: PublicPlan | null | undefined,
  area: PlanArea | null,
  itemId: string | undefined,
): string {
  if (!plan || area === null) return t('publicPlan.notFound');
  return t('publicPlan.documentTitle', {
    area: openEntryTitle(plan, area, itemId) ?? t(`publicPlan.areas.${area}`),
    title: plan.storyTitle,
  });
}

/**
 * Where "/s/<story>/atlas" without a part goes: the first part the writer shares (S1-E17-36).
 *
 * @returns that part's address, or null while the plan loads and when nothing is shared
 */
function firstAreaAddress(storySlug: string, plan: PublicPlan | null | undefined): string | null {
  const firstArea = plan?.areas[0];
  return firstArea === undefined ? null : `${readerPlanBase(storySlug)}/${areaPaths[firstArea]}`;
}

/**
 * Renders the page.
 *
 * @returns the readers' page, a wait or a plain message
 */
export function PublicPlanPage() {
  const { t } = useAtlasTranslation();
  const { storySlug = '', areaPath, itemId } = useParams();
  const { plan, loadFailed } = usePublicPlan(storySlug);
  // FOOTER-SEO-1: the footer's summary names the story whose plan this is.
  useFooterPageValues(plan ? { title: plan.storyTitle } : null);
  const firstAddress = areaPath === undefined ? firstAreaAddress(storySlug, plan) : null;
  if (firstAddress !== null) return <Navigate to={firstAddress} replace />;
  // Step 1: the area from the address, kept only when the writer turned it on.
  const area = shownArea(plan, areaFromPath(areaPath));
  // Step 2: the tab's title names the area and the story, or says there is nothing to see.
  const title = pageTitle(t, plan, area, itemId);
  return (
    <PageContainer className="tmc-rise flex flex-col gap-4 pt-6 pb-12">
      <title>{title}</title>
      {loadFailed && <Notice tone="error">{t('publicPlan.loadFailed')}</Notice>}
      {isNothingToShow(plan, area) && <Notice tone="error">{t('publicPlan.notFound')}</Notice>}
      {plan && area !== null && <PublicPlanBody plan={plan} area={area} itemId={itemId} />}
    </PageContainer>
  );
}
