/**
 * SeriesJoinSide: one side of a same-name pair on "What <book> brings" (PREMIUM-2c, board E41):
 * "In the series (from book 1)" or "In <book>", the name with its face, then the lines, in the
 * sheet's order, with a fine line between them.
 *
 * Who uses it: SeriesJoinPairCard. What it calls: CharacterFace, LabelRows and
 * lib/seriesJoinWords.ts for each line's words.
 */
import { LabelRows } from '@/components/ui/LabelRows';

import type { JoinPair } from '../api/seriesJoin';
import type { PairLine } from '../lib/seriesJoin';
import { lineLabelOf, lineValueOf } from '../lib/seriesJoinWords';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { CharacterFace } from './CharacterFace';

/** What one side shows. */
interface SeriesJoinSideProps {
  kind: JoinPair['kind'];
  /** The side's heading: where this one lives. */
  heading: string;
  id: string;
  name: string;
  lines: PairLine[];
  side: 'series' | 'book';
}

/**
 * Renders one side.
 *
 * @returns a white card inside the pair's box
 */
export function SeriesJoinSide({ kind, heading, id, name, lines, side }: SeriesJoinSideProps) {
  const { t } = useAtlasTranslation();
  // Step 1: this side's value of each line, leaving out the lines it leaves empty.
  const rows = lines
    .map((line) => ({
      key: line.key,
      value: side === 'series' ? line.seriesValue : line.bookValue,
    }))
    .filter((line) => line.value !== '')
    .map((line) => ({
      label: lineLabelOf(line.key, t),
      value: <span className="whitespace-pre-line">{lineValueOf(line.key, line.value, t)}</span>,
    }));
  return (
    <div className="box-surface flex min-w-0 flex-col gap-3 p-4">
      <p className="m-0 type-label font-semibold text-ink-muted">{heading}</p>
      <div className="flex items-center gap-3">
        {kind === 'character' && <CharacterFace id={id} name={name} character={null} />}
        <p className="m-0 font-heading type-subheading font-bold break-words text-ink-heading">
          {name}
        </p>
      </div>
      {rows.length === 0 ? (
        <p className="m-0 type-meta text-ink-muted">{t('series.join.pair.noLines')}</p>
      ) : (
        <LabelRows rows={rows} />
      )}
    </div>
  );
}
