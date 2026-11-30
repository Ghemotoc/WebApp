/**
 * SeriesJoinMergePicks: under "Merge into one" (PREMIUM-2c, board E41: "Where the two differ, you
 * pick each line next"): one small radio group per line both sides fill in differently, the
 * series value first and picked by default.
 *
 * Who uses it: SeriesJoinPairCard. What it calls: AtlasDownloadChoiceRow for each radio and
 * lib/seriesJoinWords.ts for each line's words.
 */
import type { PairLine } from '../lib/seriesJoin';
import { lineLabelOf, lineValueOf } from '../lib/seriesJoinWords';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasDownloadChoiceRow } from './AtlasDownloadChoiceRow';

/** What the picks need. */
interface SeriesJoinMergePicksProps {
  /** The pair's book item ID, which keeps the radio groups' names apart. */
  pairId: string;
  lines: PairLine[];
  /** The keys of the lines picked from the book. */
  bookPicks: ReadonlySet<string>;
  onPick: (key: string, side: 'series' | 'book') => void;
}

/**
 * Renders one radio group per differing line.
 *
 * @returns the groups, or nothing when the two sides agree on every line both fill in
 */
export function SeriesJoinMergePicks({
  pairId,
  lines,
  bookPicks,
  onPick,
}: SeriesJoinMergePicksProps) {
  const { t } = useAtlasTranslation();
  if (lines.length === 0) return null;
  return (
    <div className="flex flex-col gap-4 pl-8">
      {lines.map((line) => {
        // Step 1: one group per line, named by the pair and the line so each stays its own.
        const groupId = `join-${pairId}-${line.key.replace('.', '-')}`;
        const isFromBook = bookPicks.has(line.key);
        return (
          <fieldset key={line.key} className="m-0 flex min-w-0 flex-col gap-2 border-0 p-0">
            <legend className="mb-2 type-label font-semibold text-ink-heading">
              {t('series.join.pair.pickLegend', { line: lineLabelOf(line.key, t) })}
            </legend>
            <AtlasDownloadChoiceRow
              id={`${groupId}-series`}
              type="radio"
              name={groupId}
              label={t('series.join.pair.pickSeries', {
                value: lineValueOf(line.key, line.seriesValue, t),
              })}
              isChosen={!isFromBook}
              onChange={() => onPick(line.key, 'series')}
            />
            <AtlasDownloadChoiceRow
              id={`${groupId}-book`}
              type="radio"
              name={groupId}
              label={t('series.join.pair.pickBook', {
                value: lineValueOf(line.key, line.bookValue, t),
              })}
              isChosen={isFromBook}
              onChange={() => onPick(line.key, 'book')}
            />
          </fieldset>
        );
      })}
    </div>
  );
}
