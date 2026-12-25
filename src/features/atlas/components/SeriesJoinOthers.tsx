/**
 * SeriesJoinOthers: "Other items" on "What <book> brings" (PREMIUM-2c, board E41): every item of
 * the book that has no same-name partner, each with Move into the series or Keep in the book, and
 * Move every item and Keep every item at the top. The page starts with characters and places
 * moving and ideas staying. What it is (Character, Story world, Idea) leads the meta line in bold
 * (board E41's .akind, NEWLOOK-8b).
 *
 * Who uses it: SeriesJoinPage. What it calls: SegmentedControl, MetaLine and Button.
 */
import { Button } from '@/components/ui/Button';
import { MetaLine } from '@/components/ui/MetaLine';
import { SegmentedControl } from '@/components/ui/SegmentedControl';

import type { JoinOtherItem, OtherItemChoice } from '../api/seriesJoin';
import { withoutLinkBrackets } from '../lib/crossLinks';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** What the list needs. */
interface SeriesJoinOthersProps {
  others: JoinOtherItem[];
  choices: OtherItemChoice[];
  onChange: (choices: OtherItemChoice[]) => void;
}

/** One item's row: its name, what it is and where it ends up, and the choice. */
function OtherItemRow({
  item,
  choice,
  onPick,
}: {
  item: JoinOtherItem;
  choice: OtherItemChoice['choice'];
  onPick: (choice: OtherItemChoice['choice']) => void;
}) {
  const { t } = useAtlasTranslation();
  const where =
    choice === 'move' ? t('series.join.others.notYet') : t('series.join.others.bookOnly');
  return (
    <li className="flex flex-col gap-3 border-t border-border py-3 md:flex-row md:items-center md:justify-between">
      <div className="min-w-0">
        <p className="m-0 line-clamp-2 type-label font-semibold break-words text-ink-heading">
          {withoutLinkBrackets(item.name)}
        </p>
        <MetaLine
          facts={[{ text: t(`series.join.kind.${item.kind}`), kind: 'state' }, { text: where }]}
        />
      </div>
      <SegmentedControl
        legend={t('series.join.others.legend', { name: withoutLinkBrackets(item.name) })}
        isLegendVisible={false}
        name={`join-other-${item.id}`}
        options={[
          { value: 'move', label: t('series.join.others.move') },
          { value: 'keep', label: t('series.join.others.keep') },
        ]}
        value={choice}
        onChange={onPick}
      />
    </li>
  );
}

/**
 * Renders the list.
 *
 * @returns the heading with the two shortcuts, then one row per item
 */
export function SeriesJoinOthers({ others, choices, onChange }: SeriesJoinOthersProps) {
  const { t } = useAtlasTranslation();
  if (others.length === 0) return null;

  /** Sets every item to one choice. */
  function setEvery(choice: OtherItemChoice['choice']) {
    onChange(choices.map((item) => ({ ...item, choice })));
  }

  /** Sets one item's choice. */
  function setOne(id: string, choice: OtherItemChoice['choice']) {
    onChange(choices.map((item) => (item.id === id ? { ...item, choice } : item)));
  }

  return (
    <section aria-labelledby="join-others-heading" className="flex min-w-0 flex-col gap-2">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <h2 id="join-others-heading" className="m-0 type-heading text-ink-heading">
          {t('series.join.others.heading')}
        </h2>
        <div className="flex flex-wrap gap-4">
          <Button variant="text" onClick={() => setEvery('move')}>
            {t('series.join.others.moveEvery')}
          </Button>
          <Button variant="text" onClick={() => setEvery('keep')}>
            {t('series.join.others.keepEvery')}
          </Button>
        </div>
      </div>
      <ul className="m-0 flex list-none flex-col p-0">
        {others.map((item) => (
          <OtherItemRow
            key={item.id}
            item={item}
            choice={choices.find((one) => one.id === item.id)?.choice ?? 'keep'}
            onPick={(choice) => setOne(item.id, choice)}
          />
        ))}
      </ul>
    </section>
  );
}
