/**
 * WritingBreadcrumb: "Writing > New story" or "Writing > The Salt Mine Choir > Chapters" above a
 * page of the writer's side (boards D02, D03 and D07, bundle 5: the boards' `.crumbs`).
 *
 * It draws nothing itself: the shared Breadcrumb does, with the small chevron between the steps
 * (S1-E3-23; a slash before that). This file only names the trail in the writing texts.
 * Who shows it: NewStoryPage, ManageChaptersPage, StorySettingsSide and, for the Languages
 * screens (board D08), LanguagesBreadcrumb. What it calls: Breadcrumb.
 */
import { useTranslation } from 'react-i18next';

import { Breadcrumb, type BreadcrumbStep } from '@/components/ui/Breadcrumb';

/** One step: its words, its address unless it is the page itself, and a title's own language. */
export type WritingCrumb = BreadcrumbStep;

/**
 * Renders the breadcrumb.
 *
 * @param props.crumbs - the steps from "Writing" to the page itself
 * @returns the breadcrumb navigation
 */
export function WritingBreadcrumb({ crumbs }: { crumbs: WritingCrumb[] }) {
  const { t } = useTranslation('writing');
  return <Breadcrumb label={t('breadcrumb.label')} steps={crumbs} />;
}
