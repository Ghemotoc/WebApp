/**
 * GuidesBreadcrumb: "Guides / Area / Guide" above a Guides page (story GUIDES-2; boards A12, A13
 * and A15). Since NEWLOOK-4d the Guides home (board A11) shows it too, and the home and an area's
 * page (A11, A12) start at "Writers' hub", the place most writers come from.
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

/** What the trail needs. */
interface GuidesBreadcrumbProps {
  /** The steps after "Guides", the page itself last (without a path); empty on the Guides home. */
  steps: readonly BreadcrumbStep[];
  /** Start at "Writers' hub" (boards A11 and A12). */
  isFromHub?: boolean;
  /** The Guides home's own title, as the last step, when this is the Guides home (board A11). */
  homeTitle?: string;
  /** True on the author page's sky band (board A15), so the trail takes the card's colour. */
  isOnCard?: boolean;
}

/**
 * Renders the trail.
 *
 * @returns the breadcrumb navigation
 */
export function GuidesBreadcrumb({
  steps,
  isFromHub = false,
  homeTitle,
  isOnCard = false,
}: GuidesBreadcrumbProps) {
  const { t } = useGuidesTranslation();
  const linkTo = useWebsiteLink();
  // Step 1: "Guides" (a link, or the page itself on the Guides home), then the given steps, each
  // website path at the visitor's place.
  const guidesStep: BreadcrumbStep =
    homeTitle === undefined
      ? { label: t('guides.crumbGuides'), to: guidesHomePath }
      : { label: homeTitle };
  const placed = [guidesStep, ...steps].map((step) =>
    step.to === undefined ? step : { ...step, to: linkTo(step.to) },
  );
  // Step 2: the Writers' hub is an app page, not a website one, so its path stays as it is.
  const hubStep: BreadcrumbStep = { label: t('guides.crumbHub'), to: '/hub' };
  return (
    <Breadcrumb
      label={t('guides.breadcrumb')}
      steps={isFromHub ? [hubStep, ...placed] : placed}
      isOnCard={isOnCard}
    />
  );
}
