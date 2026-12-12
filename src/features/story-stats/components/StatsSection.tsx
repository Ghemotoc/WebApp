/**
 * StatsSection: one section of Story stats: its heading, a quiet line under it, an optional
 * Chart or Table switch at the right, and its content (story PREMIUM-4; boards D22 and D23).
 * Who uses it: StoryStatsBody and the premium sections. What it calls: SegmentedControl.
 */
import { useId, type ReactNode } from 'react';

import { SegmentedControl } from '@/components/ui/SegmentedControl';

import type { StatsView } from '../hooks/useStatsView';
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';

/** What a section needs. */
interface StatsSectionProps {
  heading: string;
  note?: string;
  /** The Chart or Table choice; left out, the section has no switch. */
  view?: { value: StatsView; onChange: (view: StatsView) => void };
  children: ReactNode;
}

/** The Chart or Table switch, named for its section. */
function ViewSwitch({
  heading,
  view,
}: {
  heading: string;
  view: NonNullable<StatsSectionProps['view']>;
}) {
  const { t } = useStoryStatsTranslation();
  const name = useId();
  return (
    <SegmentedControl
      legend={t('view.label', { section: heading })}
      isLegendVisible={false}
      name={name}
      options={[
        { value: 'chart', label: t('view.chart') },
        { value: 'table', label: t('view.table') },
      ]}
      value={view.value}
      onChange={view.onChange}
    />
  );
}

/**
 * Renders one section.
 *
 * @returns the section, named by its heading
 */
export function StatsSection({ heading, note, view, children }: StatsSectionProps) {
  const headingId = useId();
  return (
    <section aria-labelledby={headingId} className="flex min-w-0 flex-col gap-4">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div className="flex min-w-0 flex-col gap-1">
          <h2 id={headingId} className="m-0 type-heading text-ink-heading">
            {heading}
          </h2>
          {note !== undefined && <p className="m-0 type-meta text-ink-muted">{note}</p>}
        </div>
        {view !== undefined && <ViewSwitch heading={heading} view={view} />}
      </div>
      {children}
    </section>
  );
}
