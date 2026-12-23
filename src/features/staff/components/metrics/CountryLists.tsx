/**
 * CountryLists: members and writers who published, by country, on the staff Metrics page (stories
 * S1-E15-02 and GROWTH-STATS-1; board AdminMetrics).
 *
 * The ten biggest countries by name and the rest added up. Totals only: no row is about a person.
 * Chapter reads per day, once the second list here, are a graph in GrowthSection.
 * Who uses it: MarchNumbersPage. What it calls: useGrowthNumbers, sharing GrowthSection's first read.
 */
import { useTranslation } from 'react-i18next';

import { LabelRows } from '@/components/ui/LabelRows';
import { dateLocaleFor } from '@/lib/romania-time';

import type { MarketWriters } from '../../api/marchNumbers';
import { useGrowthNumbers } from '../../hooks/useGrowthNumbers';
import { biggestCountries } from '../../lib/growthCharts';
import { marketName } from '../../lib/marchNumbers';

/** How many countries a list names. */
const namedCountries = 10;

/**
 * One list with its heading, or a line saying it is empty.
 *
 * @param props.headingId - links the heading to the section
 * @param props.countries - every country's total, biggest first
 * @returns the section
 */
function CountryList({
  headingId,
  heading,
  countries,
}: {
  headingId: string;
  heading: string;
  countries: MarketWriters[];
}) {
  const { t, i18n } = useTranslation('staff');
  const rows = biggestCountries(countries, namedCountries).map((row) => ({
    label: marketName(row.market, i18n.language, t('metrics.otherMarkets')),
    value: row.count.toLocaleString(dateLocaleFor(i18n.language)),
  }));
  return (
    <section
      aria-labelledby={headingId}
      className="flex min-w-0 flex-col gap-3 rounded-card border border-border bg-surface p-6 shadow-card"
    >
      <h2 id={headingId} className="m-0 type-heading text-ink-heading">
        {heading}
      </h2>
      {rows.length === 0 ? (
        <p className="m-0 text-ink-muted">{t('metrics.noneYet')}</p>
      ) : (
        <LabelRows rows={rows} />
      )}
    </section>
  );
}

/**
 * Renders both lists.
 *
 * @param props.writersByMarket - from admin_march_numbers()
 * @returns the two sections
 */
export function CountryLists({ writersByMarket }: { writersByMarket: MarketWriters[] }) {
  const { t } = useTranslation('staff');
  const { numbers } = useGrowthNumbers(null);
  return (
    <div className="grid gap-6 md:grid-cols-2">
      <CountryList
        headingId="metrics-members-countries"
        heading={t('metrics.growth.countriesHeading')}
        countries={numbers?.membersByCountry ?? []}
      />
      <CountryList
        headingId="metrics-markets"
        heading={t('metrics.marketsHeading')}
        countries={writersByMarket}
      />
    </div>
  );
}
