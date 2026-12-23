/**
 * What each growth graph on the staff Metrics page shows, and where its marks go (bundle
 * GROWTH-STATS-1). Everything here is pure.
 *
 * Who uses it: GrowthSection, GrowthChart, GrowthPlot, GrowthTable and CountryLists. What it
 * calls: the writing dashboard's line geometry (bundle CALM-7b), so staff and writers' graphs share
 * one plot area and one way of rounding the axis.
 */
import { chartBox, xOf, yOf } from '@/features/writing/lib/followersLineGeometry';

import type { GrowthPoint } from '../api/growthNumbers';
import type { MarketWriters } from '../api/marchNumbers';

/** The six graphs, in the page's order. */
export const growthMeasures = [
  'members',
  'works',
  'classics',
  'reads',
  'active',
  'writers',
] as const;
export type GrowthMeasure = (typeof growthMeasures)[number];

/** Whether the first three graphs add up ("total") or show only what is new ("new"). */
export type GrowthMode = 'total' | 'new';

/** A line for a running total or a level, bars for something counted per day, week or month. */
export type GrowthMark = 'line' | 'bars';

/** The measures with a running total, and the field that holds what is new. */
const newField = { members: 'newMembers', works: 'newWorks', classics: 'newClassics' } as const;

/** Whether a measure has a running total. */
function hasTotal(measure: GrowthMeasure): measure is keyof typeof newField {
  return measure in newField;
}

/**
 * How a graph is drawn.
 *
 * @param measure - the graph
 * @param mode - total or new
 * @returns a line or bars
 */
export function markFor(measure: GrowthMeasure, mode: GrowthMode): GrowthMark {
  if (measure === 'active') return 'line';
  return hasTotal(measure) && mode === 'total' ? 'line' : 'bars';
}

/**
 * The value a graph draws for a point.
 *
 * @param point - the day, week or month
 * @param measure - the graph
 * @param mode - total or new
 * @returns the value, or null when nothing was counted
 */
export function valueOf(
  point: GrowthPoint,
  measure: GrowthMeasure,
  mode: GrowthMode,
): number | null {
  if (hasTotal(measure) && mode === 'new') return point[newField[measure]];
  return point[measure];
}

/** The number a graph opens with, and what it gained when it is a total. */
export interface GrowthHeadline {
  value: number | null;
  gained: number | null;
}

/**
 * The number over a graph: the total now (with the gain over the range), the reads of the whole
 * range, the latest count of active members, or the writers of the period still running.
 *
 * @param points - the points, oldest first
 * @param measure - the graph
 * @returns the headline
 */
export function headlineOf(points: GrowthPoint[], measure: GrowthMeasure): GrowthHeadline {
  // Step 1: a total: the last point, and everything new since the range began.
  if (hasTotal(measure)) {
    const field = newField[measure];
    const gained = points.reduce((sum, point) => sum + point[field], 0);
    return { value: points.at(-1)?.[measure] ?? 0, gained };
  }
  // Step 2: the others, leaving out periods nothing was counted for.
  const counted = points.map((point) => point[measure]).filter((value) => value !== null);
  if (counted.length === 0) return { value: null, gained: null };
  if (measure === 'reads') return { value: counted.reduce((a, b) => a + b, 0), gained: null };
  return { value: counted.at(-1) ?? null, gained: null };
}

/** The day, week or month a mark stands for; the posting numbers' weeks have one too (S1-E15-07). */
export type PlotPoint = Pick<GrowthPoint, 'startsOn'>;

/** One mark on the drawing, and the point it stands for. */
export interface PlacedMark {
  point: PlotPoint;
  value: number;
  x: number;
  y: number;
}

/** The widest a bar gets, so three months don't become three slabs. */
const widestBar = 24;

/** The empty space between two bars. */
const barGap = 2;

/**
 * How wide each period's column is when bars are drawn.
 *
 * @param count - how many periods there are
 * @returns the width in viewBox units
 */
function columnWidth(count: number): number {
  return (chartBox.right - chartBox.left) / Math.max(1, count);
}

/**
 * How wide a bar is.
 *
 * @param count - how many periods there are
 * @returns the width in viewBox units
 */
export function barWidth(count: number): number {
  return Math.min(widestBar, columnWidth(count) - barGap);
}

/**
 * The x of a period: spread from edge to edge for a line, in the middle of its column for bars.
 *
 * @param index - the period's place, oldest first
 * @param count - how many periods there are
 * @param mark - line or bars
 * @returns the x in viewBox units
 */
export function growthX(index: number, count: number, mark: GrowthMark): number {
  if (mark === 'line') return xOf(index, count);
  return chartBox.left + columnWidth(count) * (index + 0.5);
}

/**
 * Places a graph's marks. A period nothing was counted for gets no mark, so a line starts where
 * counting started.
 *
 * @param points - the points, oldest first
 * @param values - each point's value, or null
 * @param mark - line or bars
 * @param top - the axis's top value
 * @returns the marks, oldest first
 */
export function placeMarks(
  points: PlotPoint[],
  values: (number | null)[],
  mark: GrowthMark,
  top: number,
): PlacedMark[] {
  return points.flatMap((point, index) => {
    const value = values[index] ?? null;
    if (value === null) return [];
    return [{ point, value, x: growthX(index, points.length, mark), y: yOf(value, top) }];
  });
}

/**
 * The SVG path of a bar: square on the zero line, 4 px round corners at the top.
 *
 * @param mark - where the bar's top sits
 * @param width - the bar's width
 * @returns the path's d attribute, or an empty string for 0
 */
export function barPath(mark: PlacedMark, width: number): string {
  const height = chartBox.bottom - mark.y;
  if (height <= 0) return '';
  const corner = Math.min(4, width / 2, height);
  const left = mark.x - width / 2;
  const right = mark.x + width / 2;
  return [
    `M${left.toFixed(1)},${chartBox.bottom}`,
    `V${(mark.y + corner).toFixed(1)}`,
    `Q${left.toFixed(1)},${mark.y.toFixed(1)} ${(left + corner).toFixed(1)},${mark.y.toFixed(1)}`,
    `H${(right - corner).toFixed(1)}`,
    `Q${right.toFixed(1)},${mark.y.toFixed(1)} ${right.toFixed(1)},${(mark.y + corner).toFixed(1)}`,
    `V${chartBox.bottom} Z`,
  ].join(' ');
}

/**
 * The biggest countries, with the rest added up as "other", so a list stays readable.
 *
 * @param rows - every country, biggest first
 * @param shown - how many countries to name
 * @returns the rows to show
 */
export function biggestCountries(rows: MarketWriters[], shown: number): MarketWriters[] {
  // Step 1: name the biggest; the database's own "other" always joins the rest.
  const named = rows.filter((row) => row.market !== 'other').slice(0, shown);
  const rest =
    rows.reduce((sum, row) => sum + row.count, 0) - named.reduce((sum, row) => sum + row.count, 0);
  // Step 2: the rest in one row, only when there is any.
  return rest > 0 ? [...named, { market: 'other', count: rest }] : named;
}
