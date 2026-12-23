/**
 * GrowthPlot: the drawing of one growth graph on the staff Metrics page (bundle GROWTH-STATS-1),
 * in the same style as the writers' followers line (FollowersLinePlot, bundle CALM-7b).
 *
 * A 2 px line with a light wash for a running total, or bars for what is counted per day, week or
 * month. One y axis from 0, four hairline gridlines, three or four dates. Pointer, tap and the
 * arrow keys pick a point and show its number; the drawing is hidden from screen readers because
 * GrowthTable or PostingTable carries the same numbers.
 * Who uses it: GrowthChart and PostingChart (S1-E15-07). What it calls: lib/growthCharts, the followers line's geometry and
 * usePointPicker.
 */
import type { PointerEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { usePointPicker } from '@/features/writing/hooks/usePointPicker';
import { axisDate, pointDate } from '@/features/writing/lib/followersLabels';
import {
  areaPath,
  chartBox,
  labelIndexes,
  linePath,
  nearestPointIndex,
  yAxisFor,
  yOf,
  type YAxis,
} from '@/features/writing/lib/followersLineGeometry';
import { dateLocaleFor } from '@/lib/romania-time';

import type { GrowthStep } from '../../api/growthNumbers';
import {
  barPath,
  barWidth,
  growthX,
  type GrowthMark,
  type PlacedMark,
  placeMarks,
  type PlotPoint,
} from '../../lib/growthCharts';

/** The drawing's box: wider than the plot at the left, so "30,000" fits beside the axis. */
const viewBox = { left: -20, width: 600, height: 200 };

/**
 * A place on the drawing as a share of its box, for the words laid over it.
 *
 * @param x - the x in viewBox units
 * @param y - the y in viewBox units
 * @returns the CSS left and top
 */
function placeOver(x: number, y: number): { left: string; top: string } {
  return {
    left: `${(((x - viewBox.left) / viewBox.width) * 100).toFixed(3)}%`,
    top: `${((y / viewBox.height) * 100).toFixed(3)}%`,
  };
}

/** What the plot needs. */
interface GrowthPlotProps {
  /** The plot's name for screen readers. */
  name: string;
  points: PlotPoint[];
  /** Each point's value, or null when nothing was counted. */
  values: (number | null)[];
  step: GrowthStep;
  mark: GrowthMark;
  /** "%" for a share, drawn on an axis from 0 to 100%; empty for a count. */
  unit?: '' | '%';
}

/** The axis of a share: always 0 to 100%, so two shares can be compared by eye. */
const shareAxis: YAxis = { top: 100, gridValues: [0, 50, 100] };

/** The gridlines. */
function GridLines({ values, top }: { values: number[]; top: number }) {
  return (
    <g>
      {values.map((value) => (
        <line
          key={value}
          x1={chartBox.left}
          x2={chartBox.right}
          y1={yOf(value, top)}
          y2={yOf(value, top)}
          className="stroke-(--hairline)"
        />
      ))}
    </g>
  );
}

/**
 * The gridlines' values and three or four dates, as page text over the drawing: text inside the
 * SVG would shrink with it and fall under 12 px in two columns.
 */
function AxisWords({
  points,
  step,
  mark,
  axis,
  unit,
}: Pick<GrowthPlotProps, 'points' | 'step' | 'mark' | 'unit'> & { axis: YAxis }) {
  const { i18n } = useTranslation('staff');
  return (
    <div aria-hidden="true" className="pointer-events-none absolute inset-0 type-meta text-ink">
      {axis.gridValues.map((value) => (
        <span
          key={value}
          className="absolute -translate-x-full -translate-y-1/2 tabular-nums"
          style={placeOver(chartBox.left - 8, yOf(value, axis.top))}
        >
          {value.toLocaleString(dateLocaleFor(i18n.language))}
          {unit}
        </span>
      ))}
      {labelIndexes(points.length).map((index) => (
        <span
          key={index}
          className="absolute -translate-x-1/2 whitespace-nowrap"
          style={placeOver(growthX(index, points.length, mark), chartBox.bottom + 10)}
        >
          {axisDate(points[index]?.startsOn ?? '', step, i18n.language)}
        </span>
      ))}
    </div>
  );
}

/** The line, its wash and an end dot; the box's big number already says the latest total. */
function LineMarks({ marks }: { marks: PlacedMark[] }) {
  const end = marks.at(-1);
  if (end === undefined) return null;
  return (
    <g>
      <path d={areaPath(marks)} className="fill-(--thread) opacity-10" />
      <path
        d={linePath(marks)}
        fill="none"
        strokeWidth={2}
        strokeLinejoin="round"
        strokeLinecap="round"
        className="stroke-(--thread)"
      />
      <circle
        cx={end.x}
        cy={end.y}
        r={4}
        strokeWidth={2}
        className="fill-(--thread) stroke-(--surface)"
      />
    </g>
  );
}

/** One bar a period. */
function BarMarks({ marks, count }: { marks: PlacedMark[]; count: number }) {
  return (
    <g>
      {marks.map((mark) => (
        <path
          key={mark.point.startsOn}
          d={barPath(mark, barWidth(count))}
          className="fill-(--thread)"
        />
      ))}
    </g>
  );
}

/** The chosen point's number and date, with a hairline down to the axis. */
function PointTip({
  mark,
  step,
  unit,
}: { mark: PlacedMark } & Pick<GrowthPlotProps, 'step' | 'unit'>) {
  const { t, i18n } = useTranslation('staff');
  const { left, top } = placeOver(mark.x, mark.y);
  return (
    <div aria-hidden="true" className="pointer-events-none absolute inset-0">
      <span className="absolute bottom-6 border-l border-border" style={{ left, top }} />
      <span
        className="absolute -translate-x-1/2 rounded-field bg-surface px-3 py-2 type-meta whitespace-nowrap text-ink shadow-popover"
        style={{ left, top: `calc(${top} - 64px)` }}
      >
        <b className="font-semibold text-ink-heading">
          {mark.value.toLocaleString(dateLocaleFor(i18n.language))}
          {unit}
        </b>
        <br />
        {t(`metrics.growth.when.${step}`, {
          date: pointDate(mark.point.startsOn, step, i18n.language),
        })}
      </span>
    </div>
  );
}

/**
 * Renders the plot.
 *
 * @returns the focusable, named drawing
 */
export function GrowthPlot({ name, points, values, step, mark, unit = '' }: GrowthPlotProps) {
  // Step 1: the axis and where each mark sits.
  const axis = unit === '%' ? shareAxis : yAxisFor(values.filter((value) => value !== null));
  const marks = placeMarks(points, values, mark, axis.top);
  const picker = usePointPicker(marks.length);
  const chosen = picker.chosen === null ? undefined : marks[picker.chosen];
  // Step 2: a pointer anywhere over the plot picks the nearest mark, so the target is never tiny.
  const pickNearest = (event: PointerEvent<HTMLDivElement>) => {
    const bounds = event.currentTarget.getBoundingClientRect();
    if (bounds.width === 0) return;
    const share = (event.clientX - bounds.left) / bounds.width;
    picker.choose(nearestPointIndex(marks, viewBox.left + share * viewBox.width));
  };
  return (
    // A picture with a name that also takes focus, because the arrow keys move the tooltip: the
    // same exception as FollowersLinePlot. GrowthTable gives a screen reader the same numbers.
    // eslint-disable-next-line jsx-a11y/no-noninteractive-element-interactions
    <div
      role="img"
      // eslint-disable-next-line jsx-a11y/no-noninteractive-tabindex
      tabIndex={0}
      aria-label={name}
      onKeyDown={picker.onKeyDown}
      onPointerMove={pickNearest}
      onPointerDown={pickNearest}
      onBlur={() => picker.choose(null)}
      onPointerLeave={() => picker.choose(null)}
      className="relative rounded-field focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-(--focus-ring)"
    >
      <svg
        viewBox={`${viewBox.left} 0 ${viewBox.width} ${viewBox.height}`}
        aria-hidden="true"
        focusable="false"
        className="block h-auto w-full overflow-visible"
      >
        <GridLines values={axis.gridValues} top={axis.top} />
        {mark === 'line' ? (
          <LineMarks marks={marks} />
        ) : (
          <BarMarks marks={marks} count={points.length} />
        )}
      </svg>
      <AxisWords points={points} step={step} mark={mark} axis={axis} unit={unit} />
      {chosen !== undefined && <PointTip mark={chosen} step={step} unit={unit} />}
    </div>
  );
}
