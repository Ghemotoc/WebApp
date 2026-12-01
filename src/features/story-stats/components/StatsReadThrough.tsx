/**
 * StatsReadThrough: Read-through (story PREMIUM-4; board D22): of the readers who started chapter
 * 1 in the period, the share who reached each chapter, as a line or as a table.
 *
 * A chapter whose share comes from fewer than 5 readers has no point (the AC: three readers going
 * from chapter 4 to 5 show as "fewer than 5", never a percentage). The line is one picture named
 * with its last point ("47% reached chapter 15"); the table gives every chapter.
 * Who uses it: StoryStatsBody (premium, one story). What it calls: StatsSection and
 * formatShownCount / formatShownPercent.
 */
import { formatShownCount, formatShownPercent } from '@/features/writing/lib/dashboardNumbers';

import type { StoryStats } from '../api/storyStats';
import { useStatsView } from '../hooks/useStatsView';
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';

import { StatsSection } from './StatsSection';

type ReadThrough = NonNullable<StoryStats['readThrough']>;
type ReadThroughPoint = ReadThrough['chapters'][number];

/**
 * The drawing's size, in viewBox units; it scales to the section's width, which is about 1200 px
 * on a computer, so the 13 px labels stay near their size.
 */
const box = { width: 1200, height: 280, left: 48, right: 1180, top: 12, bottom: 250 };

/** Where a point sits in the drawing. */
function placeOf(index: number, count: number, percent: number) {
  const step = count > 1 ? (box.right - box.left) / (count - 1) : 0;
  return {
    x: box.left + step * index,
    y: box.bottom - ((box.bottom - box.top) * percent) / 100,
  };
}

/** The gridlines at 0, 25, 50, 75 and 100%. */
function PercentLines() {
  return (
    <g>
      {[0, 25, 50, 75, 100].map((percent) => {
        const y = placeOf(0, 1, percent).y;
        return (
          <g key={percent}>
            <line x1={box.left} x2={box.right} y1={y} y2={y} className="stroke-(--hairline)" />
            <text x={box.left - 6} y={y + 4} textAnchor="end" className="fill-body type-meta">
              {`${percent}%`}
            </text>
          </g>
        );
      })}
    </g>
  );
}

/** The line through the chapters that have a share, and the chapter numbers under it. */
function ReadThroughLine({ points, name }: { points: ReadThroughPoint[]; name: string }) {
  const placed = points.map((point, index) => ({
    point,
    place: point.percent === null ? null : placeOf(index, points.length, point.percent),
  }));
  const path = placed
    .flatMap(({ place }) => (place === null ? [] : [`${place.x},${place.y}`]))
    .join(' L ');
  return (
    <svg role="img" aria-label={name} viewBox={`0 0 ${box.width} ${box.height}`} className="w-full">
      <PercentLines />
      {path !== '' && (
        <path d={`M ${path}`} fill="none" strokeWidth={2} className="stroke-(--thread)" />
      )}
      {placed.map(({ point, place }, index) => (
        <g key={point.position}>
          {place !== null && <circle cx={place.x} cy={place.y} r={3} className="fill-(--thread)" />}
          <text
            x={placeOf(index, points.length, 0).x}
            y={box.height - 6}
            textAnchor="middle"
            className="fill-body type-meta"
          >
            {point.position}
          </text>
        </g>
      ))}
    </svg>
  );
}

/** Every chapter as a table row: readers who reached it, and the share. */
function ReadThroughTable({ points }: { points: ReadThroughPoint[] }) {
  const { t, i18n } = useStoryStatsTranslation();
  const fewer = t('fewerThanFive');
  return (
    <table className="w-full border-collapse type-body">
      <thead>
        <tr className="border-b border-hairline text-left type-meta">
          <th className="py-2 font-semibold">{t('chapters.chapter')}</th>
          <th className="py-2 font-semibold">{t('readThrough.reached')}</th>
          <th className="py-2 font-semibold">{t('readThrough.percent')}</th>
        </tr>
      </thead>
      <tbody>
        {points.map((point) => (
          <tr key={point.position} className="border-b border-hairline">
            <th scope="row" className="py-2 text-left font-semibold text-ink-heading">
              {t('chapters.chapterNumber', { position: point.position })}
            </th>
            <td className="py-2">{formatShownCount(point.reached, i18n.language, fewer)}</td>
            <td className="py-2">{formatShownPercent(point.percent, i18n.language, fewer)}</td>
          </tr>
        ))}
      </tbody>
    </table>
  );
}

/**
 * Renders the section.
 *
 * @param readThrough - the shares, or null when every story is chosen (it is one story's line)
 * @returns the section
 */
export function StatsReadThrough({ readThrough }: { readThrough: ReadThrough | null }) {
  const { t, i18n } = useStoryStatsTranslation();
  const [view, setView] = useStatsView();
  const fewer = t('fewerThanFive');
  // Step 1: every story chosen: the line belongs to one story.
  if (readThrough === null) {
    return (
      <StatsSection heading={t('readThrough.heading')} note={t('readThrough.note')}>
        <p className="m-0 type-body text-ink-muted">{t('readThrough.oneStory')}</p>
      </StatsSection>
    );
  }
  // Step 2: the picture's name is how many started and the last chapter's share.
  const last = readThrough.chapters.at(-1);
  const summary = [
    t('readThrough.starters', {
      value: formatShownCount(readThrough.starters, i18n.language, fewer),
    }),
    last === undefined
      ? ''
      : t('readThrough.endLabel', {
          percent: formatShownPercent(last.percent, i18n.language, fewer),
          position: last.position,
        }),
  ].join('. ');
  return (
    <StatsSection
      heading={t('readThrough.heading')}
      note={t('readThrough.note')}
      view={{ value: view, onChange: setView }}
    >
      <p className="m-0 type-meta">{summary}</p>
      {view === 'chart' ? (
        <ReadThroughLine
          points={readThrough.chapters}
          name={t('readThrough.chartName', { summary })}
        />
      ) : (
        <ReadThroughTable points={readThrough.chapters} />
      )}
    </StatsSection>
  );
}
