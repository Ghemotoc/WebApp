/**
 * GuidesBreadcrumb: "Guides / Area / Guide" above a Guides page (story GUIDES-2; boards A12, A13
 * and A15).
 *
 * Who shows it: GuideAreaPage, GuidePage and GuideAuthorPage. What it calls: the shared Breadcrumb,
 * with each step's path put at the visitor's country and language (useWebsiteLink), because the
 * Breadcrumb's links are plain router links. The last step is the page itself and isn't a link.
 * The server writes the same trail as BreadcrumbList data (server/guide-head.ts, GUIDES-3).
 */
import { Breadcrumb, type BreadcrumbStep } from '@/components/ui/Breadcrumb';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';

import { guidesHomePath } from '../lib/guideAddresses';
import { useGuidesTranslation } from '../registerGuidesTranslations';

/**
 * Renders the trail.
 *
 * @param props.steps - the steps after "Guides", the page itself last (without a path)
 * @returns the breadcrumb navigation
 */
export function GuidesBreadcrumb({ steps }: { steps: readonly BreadcrumbStep[] }) {
  const { t } = useGuidesTranslation();
  const linkTo = useWebsiteLink();
  // Step 1: "Guides" first, then the given steps, each path at the visitor's place.
  const placed = [{ label: t('guides.crumbGuides'), to: guidesHomePath }, ...steps].map((step) =>
    step.to === undefined ? step : { ...step, to: linkTo(step.to) },
  );
  return <Breadcrumb label={t('guides.breadcrumb')} steps={placed} />;
}
