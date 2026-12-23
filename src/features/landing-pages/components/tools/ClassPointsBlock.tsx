/**
 * ClassPointsBlock: class points to try (S1-E11-96; the drawing of 23 Dec 2026): a visitor gives
 * points to three chapters with the live rules, 10 a week and at most 3 for a chapter. A button
 * that would break a rule is off. Nothing is stored or sent.
 * Who shows it: ToolBlockView. What it calls: SplitBand, parsePointedChapters and useTriedValue,
 * so the points stay when the language changes.
 */
import { ActionIcon } from '@/components/icons/ActionIcon';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { useTriedValue } from '../../hooks/useTriedValue';
import { wordsOf } from '../../lib/blocks';
import {
  mostPointsPerChapter,
  parsePointedChapters,
  pointsLeft,
  type PointedChapter,
} from '../../lib/classLines';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

import { SplitBand } from './SplitBand';

/** One of a row's two buttons, 44 px square. */
function PointButton(props: {
  icon: 'plus' | 'minus';
  name: string;
  isOff: boolean;
  onPress: () => void;
}) {
  return (
    <button
      type="button"
      aria-label={props.name}
      // aria-disabled, not disabled: the keyboard's place isn't lost when the last point is given.
      aria-disabled={props.isOff}
      onClick={() => {
        if (!props.isOff) props.onPress();
      }}
      className="inline-flex size-11 cursor-pointer items-center justify-center rounded-field border border-control-border bg-field text-ink-heading hover:bg-tint aria-disabled:cursor-not-allowed aria-disabled:border-dashed aria-disabled:text-ink-muted"
    >
      <ActionIcon name={props.icon} size={20} aria-hidden="true" />
    </button>
  );
}

/** One chapter with its points and the two buttons. */
function ChapterRow(props: {
  chapter: PointedChapter;
  points: number;
  /** What is left to give this week. */
  left: number;
  onChange: (points: number) => void;
}) {
  const { t } = useLandingPageTranslation();
  const { chapter, points, onChange } = props;
  return (
    <li className="flex items-center gap-2 py-3">
      <span className="flex min-w-0 flex-1 flex-col">
        <b className="type-label font-semibold wrap-anywhere text-ink-heading">{chapter.title}</b>{' '}
        <span className="type-meta text-ink-muted">{chapter.writer}</span>
      </span>
      <PointButton
        icon="minus"
        name={t('classPoints.fewer', { name: chapter.writer })}
        isOff={points === 0}
        onPress={() => onChange(points - 1)}
      />
      <span className="w-8 text-center font-heading type-heading text-ink-heading" role="status">
        {points}
      </span>
      <PointButton
        icon="plus"
        name={t('classPoints.more', { name: chapter.writer })}
        isOff={points === mostPointsPerChapter || props.left === 0}
        onPress={() => onChange(points + 1)}
      />
    </li>
  );
}

/**
 * Renders the band.
 *
 * @returns the words, and the points beside them
 */
export function ClassPointsBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const { t } = useLandingPageTranslation();
  const chapters = parsePointedChapters(wordsOf(block, language, 'point_lines'));
  // The points of every chapter in one text, "2,1,0", by place: the titles change with the language.
  const [given, setGiven] = useTriedValue(
    `${block.id}-points`,
    chapters.map((chapter) => chapter.points).join(','),
  );
  const points = given.split(',').map(Number);
  const left = pointsLeft(points);
  return (
    <SplitBand block={block} language={language}>
      <div className="min-w-0 rounded-card bg-paper p-4 sm:p-6">
        <p className="m-0 mb-2 flex items-baseline gap-3 type-label font-semibold text-ink-heading">
          <span className="font-heading type-display">{left}</span>{' '}
          {t('classPoints.left', { count: left })}
        </p>
        <ul className="m-0 list-none divide-y divide-hairline p-0">
          {chapters.map((chapter, place) => (
            <ChapterRow
              key={chapter.title}
              chapter={chapter}
              points={points[place] ?? 0}
              left={left}
              onChange={(next) =>
                setGiven(points.map((old, at) => (at === place ? next : old)).join(','))
              }
            />
          ))}
        </ul>
      </div>
    </SplitBand>
  );
}
