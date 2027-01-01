/**
 * LineInTime: points one after another, such as the days of a week (story S1-E11-126; board
 * A13n-GuideBlocks). It stands alone in a step, in a scene card and in the exercise.
 *
 * Two to four points with short lines lie side by side from 768 px; otherwise, and always on a phone,
 * they stand under each other (guideBlockLayout.ts). A point that stands out has its own color and
 * always a title, so the color is never the only sign.
 * Who shows it: GuideBlockView, SceneCard and GuideTryIt. What it calls: GuideWords.
 */
import { cn } from '@/lib/utils';
import type { GuideTimePoint } from '@/schemas/guideBlocks';
import { withBrand } from '@/features/website/lib/brandText';

import { isLineFlat } from '../../lib/guideBlockLayout';
import { GuideWords } from './GuideWords';

/** What the line needs. */
interface LineInTimeProps {
  points: readonly GuideTimePoint[];
  language: string;
  /** True on the exercise's dark band, where the point that stands out is yellow. */
  isOnBand?: boolean;
  /** True inside a scene card, whose width leaves no room for titles beside the lines. */
  isNarrow?: boolean;
}

/** One point, with how it is drawn. */
type TimePointProps = LineInTimeProps & { point: GuideTimePoint; isFlat: boolean };

/** The point's dot and the line to the next one. */
function PointDot({ point, isFlat, isOnBand = false }: TimePointProps) {
  const markedDot = isOnBand ? 'bg-guide-band-point' : 'bg-link';
  return (
    <span aria-hidden="true" className={cn('flex h-6 shrink-0 items-center', isFlat && 'md:h-3')}>
      <span
        className={cn(
          'absolute start-[5px] top-3 -bottom-3 w-0.5 bg-control-border group-last:hidden',
          isFlat && 'md:start-0 md:end-0 md:top-[5px] md:bottom-auto md:h-0.5 md:w-auto',
        )}
      />
      <span
        className={cn('relative size-3 rounded-full', point.standsOut ? markedDot : 'bg-heading')}
      />
    </span>
  );
}

/** The point's title, in its own color when it stands out. */
function PointTitle(props: { title: string; isMarked: boolean; isOnBand: boolean }) {
  const markedTitle = props.isOnBand ? 'text-guide-band-point' : 'text-link';
  return (
    <p
      className={cn(
        'm-0 type-body font-semibold wrap-anywhere',
        props.isMarked ? markedTitle : 'text-ink-heading',
      )}
    >
      {props.title}
    </p>
  );
}

/** One point: its dot and its words. */
function TimePoint(props: TimePointProps) {
  const { point, isFlat, isNarrow = false, isOnBand = false } = props;
  const title = withBrand(point.title ?? '').trim();
  // Standing, the title takes a column of 200 px beside its line, where there is room.
  const isBeside = !isFlat && !isNarrow;
  return (
    <li
      className={cn(
        'group relative flex gap-4 pb-5 last:pb-0',
        isFlat && 'md:min-w-0 md:flex-1 md:flex-col md:gap-3 md:pb-0',
      )}
    >
      <PointDot {...props} />
      <div
        className={cn(
          'flex min-w-0 flex-1 flex-col',
          isBeside && title !== '' && 'md:grid md:grid-cols-[200px_minmax(0,1fr)] md:gap-4',
          isFlat && 'md:pe-4',
        )}
      >
        {title !== '' && (
          <PointTitle title={title} isMarked={point.standsOut === true} isOnBand={isOnBand} />
        )}
        <GuideWords markdown={point.line} language={props.language} look="plain" />
      </div>
    </li>
  );
}

/**
 * Renders the line.
 *
 * @param props.points - its points, in order
 * @param props.language - the guide's language
 * @param props.isOnBand - true on the exercise's dark band
 * @param props.isNarrow - true inside a scene card
 * @returns an ordered list
 */
export function LineInTime(props: LineInTimeProps) {
  const isFlat = isLineFlat(props.points);
  return (
    <ol className={cn('m-0 flex list-none flex-col p-0', isFlat && 'md:flex-row')}>
      {props.points.map((point, index) => (
        <TimePoint key={`${index}-${point.line}`} {...props} point={point} isFlat={isFlat} />
      ))}
    </ol>
  );
}
