/**
 * MarchNumbersPage: /staff/metrics, the platform's numbers and the compliance log (stories
 * S1-E15-02 and S1-E11-04; board AdminMetrics, screen 8.7; architecture 1.8.3: Metrics is View for
 * owner and admin, queue numbers only for moderators).
 *
 * What it shows: first the growth graphs (GROWTH-STATS-1) and how regularly members post
 * (S1-E15-07); then writers who published, signed-up
 * readers and the return rate (labelled an approximation, decided 17 Oct 2026, 12:34), each with
 * its target; members and writers by country. The names in the code still say "March", the test
 * these numbers were first made for; the words on the page don't. Totals counted once a night; nothing here lists people. Then, from S1-E11-04:
 * sign-ups by age group, age checks, reports by tier, the analytics status and event catalogue,
 * the compliance log, the ANCOM launch task and the transparency note. From S1-E15-04 the investor
 * numbers (active members, retention, month on month and two spreadsheets) follow the
 * country lists. Plain components (staff screens).
 * Who shows it: the router, inside StaffLayout. The database refuses anyone but the owner and
 * admins (admin_march_numbers()); a moderator is pointed to the moderation queue instead.
 * What it calls: useMarchNumbers → api/marchNumbers.ts; the S1-E11-04 sections load their own.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { InfoPill } from '@/components/ui/InfoPill';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { formatCalendarShortDate } from '@/lib/local-time';

import type { MarchNumbers } from '../../api/marchNumbers';
import { useMarchNumbers } from '../../hooks/useMarchNumbers';

import { AnalyticsCards } from './AnalyticsCards';
import { ComplianceLogSection } from './ComplianceLogSection';
import { CountryLists } from './CountryLists';
import { FirstPiecesSection } from './FirstPiecesSection';
import { GrowthSection } from './GrowthSection';
import { InvestorNumbersSection } from './InvestorNumbersSection';
import { MarchTargetCard } from './MarchTargetCard';
import { MetricsOverviewSections } from './MetricsOverviewSections';
import { PostingSection } from './PostingSection';

/**
 * The three numbers with their targets.
 *
 * @param props.numbers - the answer
 * @returns the cards
 */
function MarchTargets({ numbers }: { numbers: MarchNumbers }) {
  const { t } = useTranslation('staff');
  return (
    <section aria-labelledby="metrics-targets" className="flex flex-col gap-3">
      <h2 id="metrics-targets" className="m-0 type-heading text-ink-heading">
        {t('metrics.targetsLabel')}
      </h2>
      <div className="grid gap-6 md:grid-cols-3">
        <MarchTargetCard
          label={t('metrics.writers')}
          value={numbers.writers}
          target={numbers.targets.writers}
          unit=""
          description={t('metrics.writersDescription')}
        />
        <MarchTargetCard
          label={t('metrics.readers')}
          value={numbers.readers}
          target={numbers.targets.readers}
          unit=""
          description={t('metrics.readersDescription')}
        />
        <MarchTargetCard
          label={t('metrics.returnRate')}
          value={numbers.returnRate}
          target={numbers.targets.returnRate}
          unit="%"
          description={t('metrics.returnRateDescription')}
          badge={<InfoPill tone="gold">{t('metrics.approximation')}</InfoPill>}
        />
      </div>
      <p className="m-0 type-meta text-ink-muted">{t('metrics.targetsNote')}</p>
    </section>
  );
}

/**
 * The page's body: the refusal, the error, the wait or the numbers.
 *
 * @returns the body
 */
function MarchNumbersBody() {
  const { t, i18n } = useTranslation('staff');
  const { numbers, failure } = useMarchNumbers();
  if (failure === 'not_allowed') {
    return (
      <p className="m-0 text-ink-muted">
        {t('metrics.notAllowed')} <Link to="/staff/moderation">{t('metrics.queueLink')}</Link>
      </p>
    );
  }
  if (failure !== null) return <Notice tone="error">{t('metrics.unreachable')}</Notice>;
  if (numbers === null) return <p className="m-0 text-ink-muted">{t('metrics.loading')}</p>;
  return (
    <>
      <p className="m-0 type-body text-ink-muted">
        {numbers.countedOn === null
          ? t('metrics.notCountedYet')
          : t('metrics.countedOn', {
              date: formatCalendarShortDate(numbers.countedOn, i18n.language),
            })}
      </p>
      <GrowthSection />
      <PostingSection />
      <FirstPiecesSection />
      <MarchTargets numbers={numbers} />
      <CountryLists writersByMarket={numbers.writersByMarket} />
      <InvestorNumbersSection />
      <MetricsOverviewSections />
      <AnalyticsCards />
      <ComplianceLogSection />
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the Metrics screen
 */
export function MarchNumbersPage() {
  const { t } = useTranslation('staff');
  return (
    <PageContainer className="flex flex-col gap-6 pt-12 pb-8">
      <title>{t('metrics.documentTitle')}</title>
      <div className="flex max-w-[720px] flex-col gap-2">
        <h1 className="m-0 type-title text-ink-heading">{t('metrics.heading')}</h1>
        <p className="m-0 text-ink-muted">{t('metrics.intro')}</p>
      </div>
      <MarchNumbersBody />
    </PageContainer>
  );
}
