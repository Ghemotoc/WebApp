/**
 * PublicPlanHero: the head of a story's public plan (story S1-E17-33; GAPS-4; redrawn as boards
 * E35 to E37 in user stories bundle 6, story 6.16, and the new look, NEWLOOK-8b).
 *
 * For readers, the breadcrumb "Read › <story> › The story's world" (the story a link back to its
 * page); then "The story's world" as the page's heading and the lead "<story> by <pen name>,
 * shared by the writer. Only what the writer shares, and only up to the chapter reached.", the
 * name a link to the writer's profile (a classic's real author has none). The story's cover moved
 * to the side card (PublicPlanStoryCard). In the writer's preview the Story Atlas bar already
 * says where the writer is, so the breadcrumb stays out.
 * Who uses it: PublicPlanPage and PlanPreviewPage. What it calls: Breadcrumb and React i18next's
 * Trans.
 */
import { Trans } from 'react-i18next';
import { Link } from 'react-router';

import { Breadcrumb } from '@/components/ui/Breadcrumb';

import type { PublicPlan } from '../api/publicPlan';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** "Read › <story> › The story's world" (board E35). */
function PlanBreadcrumb({ plan, storyAddress }: { plan: PublicPlan; storyAddress: string }) {
  const { t } = useAtlasTranslation();
  return (
    <Breadcrumb
      label={t('breadcrumb.label')}
      steps={[
        { label: t('publicPlan.breadcrumbRead'), to: '/discover' },
        { label: plan.storyTitle, to: storyAddress },
        { label: t('publicPlan.eyebrow') },
      ]}
    />
  );
}

/** The lead: the story, who wrote it (a link to the profile when there is one) and the rule. */
function Lead({ plan }: { plan: PublicPlan }) {
  const { t } = useAtlasTranslation();
  const values = { title: plan.storyTitle, name: plan.writerName };
  if (plan.writerHandle === null) return <>{t('publicPlan.lead', values)}</>;
  return (
    <Trans
      t={t}
      i18nKey="publicPlan.leadLinked"
      values={values}
      components={{
        writer: <Link to={`/u/${plan.writerHandle}`} className="text-link underline" />,
      }}
    />
  );
}

/**
 * Renders the head.
 *
 * @param props.plan - the public plan
 * @param props.storyAddress - the story page's address for the breadcrumb, or null in the preview
 * @returns the breadcrumb, the heading and the lead
 */
export function PublicPlanHero({
  plan,
  storyAddress,
}: {
  plan: PublicPlan;
  storyAddress: string | null;
}) {
  const { t } = useAtlasTranslation();
  return (
    <header className="flex min-w-0 flex-col gap-4">
      {storyAddress !== null && <PlanBreadcrumb plan={plan} storyAddress={storyAddress} />}
      <h1 className="m-0 type-title break-words text-ink-heading lg:type-display">
        {t('publicPlan.eyebrow')}
      </h1>
      <p className="m-0 type-lead break-words text-ink" data-testid="atlas-public-byline">
        <Lead plan={plan} />
      </p>
    </header>
  );
}
