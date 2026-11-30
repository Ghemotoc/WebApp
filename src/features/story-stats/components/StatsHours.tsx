/**
 * StatsHours: Best time to publish (story PREMIUM-4; board D22): reads by weekday and hour,
 * Romanian time, as a grid of shaded hours or as a table.
 *
 * The grid is one picture with a name that says which hour brings the most, so a screen reader
 * gets the finding; the table lists every hour with reads. Shading is never the only signal: the
 * table carries the numbers, and the legend runs from "Fewer than 5" to "Most reads".
 * Who uses it: StoryStatsBody (premium). What it calls: lib/hoursGrid and StatsSection.
 */
import { formatShownCount } from '@/features/writing/lib/dashboardNumbers';
import { cn } from '@/lib/utils';

import type { StoryStats } from '../api/storyStats';
import { cellKey, hourName, hoursOfDay, shadeHours, weekdayName, weekdays } from '../lib/hoursGrid';
import { useStatsView } from '../hooks/useStatsView';
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';

import { StatsSection } from './StatsSection';

type HourCells = NonNullable<StoryStats['hours']>;

/** The fill of each shade step: none, then the thread colour from faint to full. */
const stepClasses = [
  'bg-surface border border-border',
  'bg-(--thread) opacity-20',
  'bg-(--thread) opacity-40',
  'bg-(--thread) opacity-60',
  'bg-(--thread) opacity-80',
  'bg-(--thread)',
];

/** The grid itself: a row per weekday, a cell per hour, hours marked every three. */
function HoursPicture({ cells, name }: { cells: HourCells; name: string }) {
  const { i18n } = useStoryStatsTranslation();
  const { steps } = shadeHours(cells);
  return (
    <div role="img" aria-label={name}>
      <div className="grid grid-cols-[3rem_repeat(24,minmax(0,1fr))] gap-1">
        <span />
        {hoursOfDay.map((hour) => (
          <span key={hour} className="type-meta text-ink-muted">
            {hour % 3 === 0 ? hour : ''}
          </span>
        ))}
        {weekdays.map((weekday) => [
          <span key={`day-${weekday}`} className="type-meta">
            {weekdayName(weekday, i18n.language, 'short')}
          </span>,
          ...hoursOfDay.map((hour) => (
            <span
              key={cellKey(weekday, hour)}
              className={cn('h-6', stepClasses[steps.get(cellKey(weekday, hour)) ?? 0])}
            />
          )),
        ])}
      </div>
    </div>
  );
}

/** The legend from "Fewer than 5" to "Most reads". */
function HoursLegend() {
  const { t } = useStoryStatsTranslation();
  return (
    <p aria-hidden="true" className="m-0 flex items-center gap-2 type-meta">
      {t('hours.fewer')}
      {stepClasses.map((step) => (
        <span key={step} className={cn('inline-block size-4', step)} />
      ))}
      {t('hours.most')}
    </p>
  );
}

/** Every hour with reads as a table. */
function HoursTable({ cells }: { cells: HourCells }) {
  const { t, i18n } = useStoryStatsTranslation();
  return (
    <table className="w-full border-collapse type-body">
      <thead>
        <tr className="border-b border-hairline text-left type-meta">
          <th className="py-2 font-semibold">{t('hours.day')}</th>
          <th className="py-2 font-semibold">{t('hours.hour')}</th>
          <th className="py-2 text-right font-semibold">{t('hours.reads')}</th>
        </tr>
      </thead>
      <tbody>
        {cells.map((cell) => (
          <tr key={cellKey(cell.weekday, cell.hour)} className="border-b border-hairline">
            <td className="py-2">{weekdayName(cell.weekday, i18n.language, 'long')}</td>
            <td className="py-2">{hourName(cell.hour)}</td>
            <td className="py-2 text-right">
              {formatShownCount(cell.reads, i18n.language, t('fewerThanFive'))}
            </td>
          </tr>
        ))}
      </tbody>
    </table>
  );
}

/**
 * Renders the section.
 *
 * @param cells - the hours that have reads
 * @returns the section
 */
export function StatsHours({ cells }: { cells: HourCells }) {
  const { t, i18n } = useStoryStatsTranslation();
  const [view, setView] = useStatsView();
  const { busiest } = shadeHours(cells);
  // The note names the busiest hour, as the board does ("Thursday evenings bring the most").
  const best =
    busiest === null
      ? ''
      : t('hours.best', {
          day: weekdayName(busiest.weekday, i18n.language, 'long'),
          hour: hourName(busiest.hour),
        });
  const note = `${t('hours.note')} ${best}`.trim();
  return (
    <StatsSection
      heading={t('hours.heading')}
      note={note}
      view={{ value: view, onChange: setView }}
    >
      {cells.length === 0 && <p className="m-0 type-body text-ink-muted">{t('hours.empty')}</p>}
      {cells.length > 0 && view === 'chart' && (
        <>
          <HoursPicture cells={cells} name={note} />
          <HoursLegend />
        </>
      )}
      {cells.length > 0 && view === 'table' && <HoursTable cells={cells} />}
    </StatsSection>
  );
}
