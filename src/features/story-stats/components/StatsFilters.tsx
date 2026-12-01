/**
 * StatsFilters: the box at the top of Story stats (story PREMIUM-4; boards D22 and D23): which
 * story (or every story), the period, the writer's two dates, and "Compare with the period before".
 *
 * Free writers pick "Since chapter 1" or "Last 30 days", with the Premium note under them naming
 * the rest once premium closes; premium adds 7 and 90 days, 12 months, two dates and comparing.
 * Who uses it: StoryStatsPage. What it calls: Select, SegmentedControl, DateTimeField and
 * PremiumNote; the choices go back up to the page.
 */
import { DateTimeField } from '@/components/ui/DateTimeField';
import { SegmentedControl } from '@/components/ui/SegmentedControl';
import { Select } from '@/components/ui/Select';
import { PremiumNote } from '@/features/premium/components/PremiumNote';

import {
  freeStatsPeriods,
  statsPeriods,
  type StatsDays,
  type StatsPeriod,
} from '../lib/statsPeriods';
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';

import { StatsRangeLine } from './StatsRangeLine';

/** What the box shows and reports. */
export interface StatsChoice {
  /** The story's slug, or '' for every story. */
  storySlug: string;
  period: StatsPeriod;
  ownDays: StatsDays;
  isComparing: boolean;
}

/** What the box needs. */
interface StatsFiltersProps {
  stories: { slug: string; title: string }[];
  choice: StatsChoice;
  onChange: (choice: StatsChoice) => void;
  /** May the writer use the premium periods and comparing? */
  isDeep: boolean;
  /** The days the numbers cover, or null while two dates are incomplete. */
  days: StatsDays | null;
}

/** The writer's own first and last days, date boxes only. */
function OwnDays({ choice, onChange, days }: Omit<StatsFiltersProps, 'stories' | 'isDeep'>) {
  const { t } = useStoryStatsTranslation();
  const setDay = (key: keyof StatsDays, value: string) =>
    onChange({ ...choice, ownDays: { ...choice.ownDays, [key]: value } });
  return (
    <div className="grid gap-3 sm:grid-cols-2">
      <DateTimeField
        id="stats-first-day"
        isDateOnly
        dateLabel={t('filters.from')}
        value={{ date: choice.ownDays.firstDay, time: '' }}
        onChange={(value) => setDay('firstDay', value.date)}
        dateErrorMessage={days === null ? t('filters.datesMissing') : undefined}
      />
      <DateTimeField
        id="stats-last-day"
        isDateOnly
        dateLabel={t('filters.to')}
        value={{ date: choice.ownDays.lastDay, time: '' }}
        onChange={(value) => setDay('lastDay', value.date)}
      />
    </div>
  );
}

/** "Compare with the period before", premium only. */
function CompareBox({ choice, onChange }: Pick<StatsFiltersProps, 'choice' | 'onChange'>) {
  const { t } = useStoryStatsTranslation();
  return (
    <div className="flex items-center gap-3">
      <input
        id="stats-compare"
        type="checkbox"
        className="size-6 shrink-0"
        checked={choice.isComparing}
        onChange={() => onChange({ ...choice, isComparing: !choice.isComparing })}
      />
      <label htmlFor="stats-compare" className="type-body text-ink-heading">
        {t('filters.compare')}
      </label>
    </div>
  );
}

/**
 * Renders the box.
 *
 * @returns the box with its choices
 */
export function StatsFilters({ stories, choice, onChange, isDeep, days }: StatsFiltersProps) {
  const { t } = useStoryStatsTranslation();
  const periods = isDeep ? statsPeriods : freeStatsPeriods;
  return (
    <div className="box-surface flex flex-col gap-4 rounded-card border border-border p-6">
      <div className="flex flex-wrap items-end gap-6">
        <Select
          id="stats-story"
          label={t('filters.story')}
          isLabelAbove
          isLabelStrong
          options={[
            { value: '', label: t('everyStory') },
            ...stories.map((story) => ({ value: story.slug, label: story.title })),
          ]}
          value={choice.storySlug}
          onChange={(storySlug) => onChange({ ...choice, storySlug })}
        />
        <SegmentedControl
          legend={t('filters.period')}
          name="stats-period"
          options={periods.map((period) => ({
            value: period,
            label: t(`filters.periods.${period}`),
          }))}
          value={choice.period}
          onChange={(period) => onChange({ ...choice, period })}
        />
      </div>
      {isDeep && choice.period === 'twoDates' && (
        <OwnDays choice={choice} onChange={onChange} days={days} />
      )}
      {isDeep && <CompareBox choice={choice} onChange={onChange} />}
      {isDeep ? (
        <StatsRangeLine days={days} isComparing={choice.isComparing} />
      ) : (
        <PremiumNote sentence={t('filters.premium')} />
      )}
    </div>
  );
}
