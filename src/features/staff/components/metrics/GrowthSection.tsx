/**
 * GrowthSection: how members, works and reading grew over time, first on the staff Metrics page
 * (bundle GROWTH-STATS-1; Robert, 22 Dec 2026, 20:59 UTC: "I would like a graph showing how the
 * user acquisition increased over time and works increased over time and all these analytics were
 * better").
 *
 * Six graphs, each with its own scale because classics outnumber members' works by thousands:
 * members, works by members, classics, chapter reads, active members and writers who published.
 * One row of switches rules them all: the time range, total or new, chart or table.
 * Who shows it: MarchNumbersPage. What it calls: useGrowthNumbers → admin_growth_numbers().
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { CompactSegments } from '@/components/ui/CompactSegments';
import { Notice } from '@/components/ui/Notice';

import { type GrowthRange, growthRanges } from '../../api/growthNumbers';
import { useGrowthNumbers } from '../../hooks/useGrowthNumbers';
import { type GrowthMode, growthMeasures } from '../../lib/growthCharts';

import { GrowthChart } from './GrowthChart';
import { GrowthTable } from './GrowthTable';

/** How the numbers show. */
type GrowthView = 'chart' | 'table';

/** What the switches hold. */
interface GrowthChoices {
  range: GrowthRange;
  mode: GrowthMode;
  view: GrowthView;
}

/** The row of switches over the graphs. */
function GrowthSwitches({
  choices,
  onChange,
}: {
  choices: GrowthChoices;
  onChange: (choices: GrowthChoices) => void;
}) {
  const { t } = useTranslation('staff');
  return (
    <div className="flex flex-wrap items-center gap-3">
      <CompactSegments
        legend={t('metrics.growth.rangeLabel')}
        name="growth-range"
        options={growthRanges.map((range) => ({
          value: String(range),
          label: t(`metrics.growth.ranges.${range ?? 'start'}`),
        }))}
        value={String(choices.range)}
        onChange={(value) => {
          // Only the offered values come back from the switch.
          const range = growthRanges.find((offered) => String(offered) === value);
          if (range !== undefined) onChange({ ...choices, range });
        }}
      />
      {/* The table always shows both, so the total or new switch belongs to the graphs. */}
      {choices.view === 'chart' && (
        <CompactSegments
          legend={t('metrics.growth.modeLabel')}
          name="growth-mode"
          options={[
            { value: 'total', label: t('metrics.growth.modes.total') },
            { value: 'new', label: t('metrics.growth.modes.new') },
          ]}
          value={choices.mode}
          onChange={(mode) => onChange({ ...choices, mode })}
        />
      )}
      <CompactSegments
        legend={t('metrics.growth.viewLabel')}
        name="growth-view"
        options={[
          { value: 'chart', label: t('metrics.growth.views.chart') },
          { value: 'table', label: t('metrics.growth.views.table') },
        ]}
        value={choices.view}
        onChange={(view) => onChange({ ...choices, view })}
      />
    </div>
  );
}

/**
 * Renders the section.
 *
 * @returns the heading, the switches and the graphs or the table
 */
export function GrowthSection() {
  const { t } = useTranslation('staff');
  const [choices, setChoices] = useState<GrowthChoices>({
    range: null,
    mode: 'total',
    view: 'chart',
  });
  const { numbers, hasFailed } = useGrowthNumbers(choices.range);
  return (
    <section aria-labelledby="metrics-growth" className="flex min-w-0 flex-col gap-4">
      <div className="flex flex-col gap-1">
        <h2 id="metrics-growth" className="m-0 type-heading text-ink-heading">
          {t('metrics.growth.heading')}
        </h2>
        <p className="m-0 max-w-none type-body text-ink-muted">{t('metrics.growth.intro')}</p>
      </div>
      <GrowthSwitches choices={choices} onChange={setChoices} />
      {hasFailed && <Notice tone="error">{t('metrics.unreachable')}</Notice>}
      {numbers === null && !hasFailed && (
        <p className="m-0 text-ink-muted">{t('metrics.loading')}</p>
      )}
      {numbers !== null && choices.view === 'chart' && (
        <div className="grid gap-6 lg:grid-cols-2">
          {growthMeasures.map((measure) => (
            <GrowthChart key={measure} measure={measure} mode={choices.mode} numbers={numbers} />
          ))}
        </div>
      )}
      {numbers !== null && <GrowthTable numbers={numbers} isVisible={choices.view === 'table'} />}
    </section>
  );
}
