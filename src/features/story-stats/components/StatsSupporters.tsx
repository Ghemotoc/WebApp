/**
 * StatsSupporters: Supporters and earnings (story PREMIUM-4; boards D22 and D23): a box saying
 * these numbers start with writer pay (Robert, 30 Nov 2026), shown to every writer. No number is
 * made up while there is nothing to count.
 * Who uses it: StoryStatsBody. What it calls: StatsSection.
 */
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';

import { StatsSection } from './StatsSection';

/**
 * Renders the section.
 *
 * @returns the section with its box
 */
export function StatsSupporters() {
  const { t } = useStoryStatsTranslation();
  return (
    <StatsSection heading={t('supporters.heading')}>
      <div className="box-surface flex flex-col gap-2 rounded-card border border-border px-6 py-6">
        <h3 className="m-0 type-subheading text-ink-heading">{t('supporters.title')}</h3>
        <p className="m-0 type-body">{t('supporters.body')}</p>
      </div>
    </StatsSection>
  );
}
