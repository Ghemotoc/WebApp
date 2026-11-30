/**
 * StatsPlaces: Countries and Language editions side by side (story PREMIUM-4; board D22): reads
 * by the reader's profile country, the top six and "Other countries", and reads by edition.
 * Who uses it: StoryStatsBody (premium). What it calls: StatsSection, StatsBars and lib/statsNames.
 */
import type { StoryStats } from '../api/storyStats';
import { countryName, ownLanguageName } from '../lib/statsNames';
import { useStatsView } from '../hooks/useStatsView';
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';

import { StatsBars, type StatsBarRow } from './StatsBars';
import { StatsSection } from './StatsSection';

/** What the two lists need: the premium numbers, never null here. */
interface StatsPlacesProps {
  countries: NonNullable<StoryStats['countries']>;
  editions: NonNullable<StoryStats['editions']>;
}

/**
 * Renders the two lists.
 *
 * @returns two sections, side by side from 1024 px
 */
export function StatsPlaces({ countries, editions }: StatsPlacesProps) {
  const { t, i18n } = useStoryStatsTranslation();
  const [countryView, setCountryView] = useStatsView();
  const [editionView, setEditionView] = useStatsView();
  // Step 1: name each country in the page's language; "other" is the rest together.
  const countryRows: StatsBarRow[] = countries.map((row) => ({
    key: row.country,
    label: row.country === 'other' ? t('countries.other') : countryName(row.country, i18n.language),
    reads: row.reads,
  }));
  // Step 2: name each edition in its own language, marked so screen readers say it right.
  const editionRows: StatsBarRow[] = editions.map((row) => ({
    key: row.language,
    label: ownLanguageName(row.language),
    lang: row.language,
    reads: row.reads,
  }));
  return (
    <div className="grid items-start gap-12 lg:grid-cols-2">
      <StatsSection
        heading={t('countries.heading')}
        note={t('countries.note')}
        view={{ value: countryView, onChange: setCountryView }}
      >
        <StatsBars rows={countryRows} view={countryView} itemHeading={t('countries.item')} />
      </StatsSection>
      <StatsSection
        heading={t('editions.heading')}
        note={t('editions.note')}
        view={{ value: editionView, onChange: setEditionView }}
      >
        <StatsBars rows={editionRows} view={editionView} itemHeading={t('editions.item')} />
      </StatsSection>
    </div>
  );
}
