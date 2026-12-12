/**
 * AtlasHomePage: /plan, the way into Story Atlas (stories S1-E17-01 and S1-E17-02; board E20,
 * redrawn in user stories bundle 6, story 6.1, and in the new look, NEWLOOK-8a).
 *
 * As drawn: the trail "Writing › Story Atlas", "Story Atlas" in display type with its lead line,
 * New story (the page's one main button) and Make a series (quiet, PREMIUM-2a, board E39), the
 * "Free while we test" note for series, then the plans on three coloured shelves by the writer's
 * own writing status: lilac In progress across the page, then yellow Finished and sky On hold
 * side by side, the newest edit first in each (lib/planGroups.ts; my_story_plans() sorts them).
 * Every story has a plan, published or not; a card opens that story's plan on At a glance. New
 * story goes to the usual New story form, which comes back to the new story's plan (S1-E17-01).
 * A writer with no stories yet gets "Plan your first story". Only the writer sees any of it.
 * Who calls it: src/app/router.tsx. What it calls: useMyStories (titles, genres and covers),
 * useMyStoryPlans → my_story_plans() (the plans' own fields), PlanShelf, MakeSeriesDialog,
 * PremiumTestNotice.
 */
import { useState } from 'react';
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Breadcrumb } from '@/components/ui/Breadcrumb';
import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Eyebrow } from '@/components/ui/Eyebrow';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PremiumTestNotice } from '@/features/premium/components/PremiumTestNotice';
import type { MyStory } from '@/features/writing/api/stories';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

import type { StoryPlanSummary } from '../api/storyPlanList';
import { useMyStoryPlans } from '../hooks/useMyStoryPlans';
import { groupPlans, type PlanGroup } from '../lib/planGroups';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { MakeSeriesDialog } from './MakeSeriesDialog';
import { PlanShelf, type PlanShelfItem } from './PlanShelf';

/** Where New story goes: the usual form, coming back to the new story's plan (S1-E17-01). */
const newStoryAddress = '/write/new?from=plan';

/**
 * Joins each plan to its story, keeping the server's order (the newest edit first, story 6.1).
 *
 * @param stories - the writer's stories (deleted ones are left out)
 * @param plans - the plans, the newest edit first
 * @returns the cards' data in the order they show
 */
function itemsInOrder(stories: MyStory[], plans: StoryPlanSummary[]): PlanShelfItem[] {
  const items: PlanShelfItem[] = [];
  for (const plan of plans) {
    const story = stories.find((candidate) => candidate.slug === plan.slug);
    if (story !== undefined && story.deletedAt === null) items.push({ story, plan });
  }
  return items;
}

/** New story, the page's one main button. */
function NewStoryLink() {
  const { t } = useAtlasTranslation();
  return (
    <Link to={newStoryAddress} className={buttonClassName({ variant: 'primary' })}>
      <ActionIcon name="plus" />
      {t('switcher.newStory')}
    </Link>
  );
}

/** The trail, the title, the lead, the buttons and the series note (board E20's `.ptop`). */
function HomeHeader() {
  const { t } = useAtlasTranslation();
  const [isMakingSeries, setIsMakingSeries] = useState(false);
  return (
    <header className="flex flex-col items-start gap-3">
      <MakeSeriesDialog isOpen={isMakingSeries} onClose={() => setIsMakingSeries(false)} />
      <Breadcrumb
        label={t('breadcrumb.label')}
        steps={[{ label: t('home.writing'), to: '/write' }, { label: t('home.heading') }]}
      />
      <h1 className="m-0 type-title lg:type-display text-ink-heading">{t('home.heading')}</h1>
      <p className="m-0 type-lead text-ink">{t('home.lead')}</p>
      <div className="mt-1 flex flex-wrap items-center gap-3">
        <NewStoryLink />
        {/* PREMIUM-2a, board E39. The quiet style: New story stays the one main button. */}
        <Button variant="secondary" onClick={() => setIsMakingSeries(true)}>
          <ActionIcon name="folder" />
          {t('series.make')}
        </Button>
      </div>
      <div className="mt-1 max-w-[560px]">
        <PremiumTestNotice sentence={t('series.premiumSentence')} />
      </div>
    </header>
  );
}

/** The first-story invitation for a writer with no stories yet (board E20's notes). */
function NoPlansYet() {
  const { t } = useAtlasTranslation();
  return (
    <section
      aria-labelledby="atlas-no-plans"
      className="flex flex-col items-start gap-3 rounded-card bg-card-lilac p-6 min-[1024px]:p-8"
    >
      <h2 id="atlas-no-plans" className="m-0 type-heading text-ink-heading">
        {t('empty.title')}
      </h2>
      <p className="m-0 type-body text-ink">{t('empty.description')}</p>
      <NewStoryLink />
    </section>
  );
}

/**
 * The shelves: In progress across the page, then Finished and On hold side by side from 1024 px,
 * with the On hold note under its shelf.
 *
 * @param props.groups - the shelves that have plans, in the board's order
 * @returns the shelves
 */
function PlanShelves({ groups }: { groups: PlanGroup<PlanShelfItem>[] }) {
  const { t } = useAtlasTranslation();
  const inProgress = groups.find((group) => group.kind === 'inProgress');
  const lowerGroups = groups.filter((group) => group.kind !== 'inProgress');
  return (
    <>
      {inProgress !== undefined && <PlanShelf kind="inProgress" items={inProgress.items} isWide />}
      {lowerGroups.length > 0 && (
        <div className="grid grid-cols-1 items-start gap-10 min-[1024px]:grid-cols-2 min-[1024px]:gap-5">
          {lowerGroups.map((group) => (
            <div key={group.kind} className="flex min-w-0 flex-col gap-3">
              <PlanShelf kind={group.kind} items={group.items} isWide={false} />
              {group.kind === 'onHold' && (
                <p className="m-0 type-meta text-ink-muted">{t('home.onHoldNote')}</p>
              )}
            </div>
          ))}
        </div>
      )}
    </>
  );
}

/**
 * The signed-in writer's part of the page: the header, a load problem, and the shelves or the
 * first-story invitation once the plans are in.
 *
 * @returns the header and what follows it
 */
function WriterView() {
  const { t } = useAtlasTranslation();
  const { stories } = useMyStories();
  const { plans, loadFailed } = useMyStoryPlans();
  const groups =
    plans === undefined
      ? undefined
      : groupPlans(itemsInOrder(stories, plans), (item) => item.plan.writingStatus);
  return (
    <>
      <HomeHeader />
      {loadFailed && <Notice tone="error">{t('home.loadFailed')}</Notice>}
      {groups !== undefined && groups.length === 0 && <NoPlansYet />}
      {groups !== undefined && <PlanShelves groups={groups} />}
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the shelves of plans, a wait or a plain message
 */
export function AtlasHomePage() {
  const { t } = useAtlasTranslation();
  const { isSignedIn, isKnown } = useMyStories();
  if (!isKnown) return <PagePlaceholder />;
  return (
    <PageContainer className="tmc-rise flex flex-col gap-10 pt-10 pb-12">
      <title>{t('homeDocumentTitle')}</title>
      {isSignedIn ? (
        <WriterView />
      ) : (
        <>
          <Eyebrow>{t('eyebrow')}</Eyebrow>
          <p className="m-0 text-ink-muted">{t('signedOut')}</p>
        </>
      )}
    </PageContainer>
  );
}
