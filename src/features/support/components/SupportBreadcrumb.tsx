/**
 * SupportBreadcrumb: "Settings / Account / Support requests / …" at the top of the member's
 * support pages (user stories bundle 10, boards J15, J20 and J21; it replaces the "‹ Settings"
 * back link of bundle G11c; NEWLOOK-12b adds Account, the Settings group the requests belong to).
 *
 * On the list the trail ends at "Support requests"; on a request or the form it adds that page as
 * the last step.
 * Who shows it: SupportFrame. What it calls: Breadcrumb.
 */
import { Breadcrumb, type BreadcrumbStep } from '@/components/ui/Breadcrumb';

import { useSupportTranslation } from '../registerSupportTranslations';

/** What the trail needs. */
export interface SupportBreadcrumbProps {
  /** The page below the list ("Ask for help", "Request 2041"); left out on the list itself. */
  current?: string;
}

/**
 * Renders the trail.
 *
 * @param props.current - the page below the list, if any
 * @returns the breadcrumb
 */
export function SupportBreadcrumb({ current }: SupportBreadcrumbProps) {
  const { t } = useSupportTranslation();
  // Step 1: Settings, then its Account group, where the support requests are listed.
  const steps: BreadcrumbStep[] = [
    { label: t('breadcrumb.settings'), to: '/settings' },
    { label: t('breadcrumb.account'), to: '/settings#account' },
  ];
  // Step 2: the list is a link only when a page below it is open.
  if (current === undefined) {
    steps.push({ label: t('list.title') });
  } else {
    steps.push({ label: t('list.title'), to: '/support' }, { label: current });
  }
  return <Breadcrumb label={t('breadcrumb.label')} steps={steps} />;
}
