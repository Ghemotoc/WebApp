/**
 * StaffHubPage: /staff/hub, where staff with the contests area (owner and admin) keep what the
 * Writers' hub shows beyond contests: the prompt of the week (GAPS-12c), Prompt picks
 * (NEWLOOK-3c), the calls for
 * submissions (GAPS-12d), the writer of the week (GAPS-12e), the learning path (GAPS-12g) and
 * the live sessions (GAPS-12h), and the switches for the writing days and Milestones this month
 * (NEWLOOK-3c). Every change is in the audit log with the before and after values.
 * Plain components (staff screens).
 *
 * Who shows it: the router, inside StaffLayout; the side menu lists it under Content.
 * What it calls: PromptsSection, PromptPicksSection, CallsSection, SpotlightsSection,
 * LearningPathSection, SessionsSection and WritingDaysSection. The server decides who may: each table's
 * policy shows other staff no rows and the admin functions refuse them (architecture 1.8.1).
 */
import { PageContainer } from '@/components/ui/PageContainer';

import { useHubTranslation } from '../../registerHubTranslations';

import { CallsSection } from './CallsSection';
import { LearningPathSection } from './LearningPathSection';
import { PromptPicksSection } from './PromptPicksSection';
import { PromptsSection } from './PromptsSection';
import { SessionsSection } from './SessionsSection';
import { SpotlightsSection } from './SpotlightsSection';
import { WritingDaysSection } from './WritingDaysSection';

/**
 * Renders the page.
 *
 * @returns the screen
 */
export function StaffHubPage() {
  const { t } = useHubTranslation();
  return (
    <PageContainer className="flex flex-col gap-12 pt-12 pb-8">
      <title>{t('hubStaff.documentTitle')}</title>
      <div className="flex max-w-[720px] flex-col gap-2">
        <h1 className="m-0 type-title text-ink-heading">{t('hubStaff.heading')}</h1>
        <p className="m-0 text-ink-muted">{t('hubStaff.intro')}</p>
      </div>
      <PromptsSection kind="weekly" />
      <PromptsSection kind="campaign" />
      <PromptPicksSection />
      <CallsSection />
      <SpotlightsSection />
      <LearningPathSection />
      <SessionsSection />
      <WritingDaysSection />
    </PageContainer>
  );
}
