/**
 * SeriesJoinSide: one side of a same-name pair on "What <book> brings" (PREMIUM-2c, board E41,
 * redrawn in NEWLOOK-8b): a white card with a hairline edge (the kit's .cmpc), the face and name
 * with "In the series, from book 1" or "In <book>" under it, then the lines in the sheet's order as
 * label and value rows (the kit's .kvl), each value that differs from the other side followed by
 * a bold "Differs".
 *
 * Who uses it: SeriesJoinPairCard. What it calls: CharacterFace and lib/seriesJoinWords.ts for each
 * line's words.
 */
import type { JoinPair } from '../api/seriesJoin';
import type { PairLine } from '../lib/seriesJoin';
import { lineLabelOf, lineValueOf } from '../lib/seriesJoinWords';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { CharacterFace } from './CharacterFace';

/** What one side shows. */
interface SeriesJoinSideProps {
  kind: JoinPair['kind'];
  /** Where this one lives, under the name. */
  whereLine: string;
  id: string;
  name: string;
  lines: PairLine[];
  /** The keys of the lines both sides fill in differently, marked "Differs". */
  differingKeys: ReadonlySet<string>;
  side: 'series' | 'book';
}

/** One row as the card draws it. */
interface SideRow {
  key: string;
  label: string;
  value: string;
  differs: boolean;
}

/**
 * The label and value rows: the label in bold, the value beside it from 1024 px (under it before).
 *
 * @returns the list, a real <dl>
 */
function SideRows({ rows }: { rows: SideRow[] }) {
  const { t } = useAtlasTranslation();
  return (
    <dl className="m-0 flex flex-col">
      {rows.map((row) => (
        <div
          key={row.key}
          className="grid min-w-0 grid-cols-1 gap-x-4 gap-y-1 border-b border-hairline py-2 last:border-b-0 min-[1024px]:grid-cols-[minmax(0,2fr)_minmax(0,3fr)]"
        >
          <dt className="type-label font-semibold text-ink-heading">{row.label}</dt>
          <dd className="m-0 type-body wrap-anywhere whitespace-pre-line text-ink">
            {row.value}
            {row.differs && (
              <>
                {' '}
                <b className="font-semibold text-ink-heading">{t('series.join.pair.differs')}</b>
              </>
            )}
          </dd>
        </div>
      ))}
    </dl>
  );
}

/**
 * Renders one side.
 *
 * @returns a white card beside the other side
 */
export function SeriesJoinSide({
  kind,
  whereLine,
  id,
  name,
  lines,
  differingKeys,
  side,
}: SeriesJoinSideProps) {
  const { t } = useAtlasTranslation();
  // Step 1: this side's value of each line, leaving out the lines it leaves empty.
  const rows: SideRow[] = lines
    .map((line) => ({
      key: line.key,
      value: side === 'series' ? line.seriesValue : line.bookValue,
    }))
    .filter((line) => line.value !== '')
    .map((line) => ({
      key: line.key,
      label: lineLabelOf(line.key, t),
      value: lineValueOf(line.key, line.value, t),
      differs: differingKeys.has(line.key),
    }));
  return (
    <div className="flex min-w-0 flex-col gap-2 rounded-card border border-border bg-editor-paper px-4 py-3">
      <div className="flex items-center gap-2">
        {kind === 'character' && <CharacterFace id={id} name={name} character={null} size="tiny" />}
        <div className="min-w-0">
          <p className="m-0 type-label font-semibold break-words text-ink-heading">{name}</p>
          <p className="m-0 type-meta text-ink-muted">{whereLine}</p>
        </div>
      </div>
      {rows.length === 0 ? (
        <p className="m-0 type-meta text-ink-muted">{t('series.join.pair.noLines')}</p>
      ) : (
        <SideRows rows={rows} />
      )}
    </div>
  );
}
