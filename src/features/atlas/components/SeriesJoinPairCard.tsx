/**
 * SeriesJoinPairCard: one same-name pair on "What <book> brings" (PREMIUM-2c, board E41): "Same
 * name: Mara Rus", the series one and the book's one side by side, then "What to do": Merge into
 * one (with a pick for each line that differs), Keep both (the book's one becomes "Mara Rus
 * (book 2)") or Use the series one here (the book's notes go to Ideas). Nothing is merged unless
 * the writer chooses it; the page starts on Merge into one with every line kept from the series.
 *
 * Redrawn in NEWLOOK-8b as board E41 draws it: the heading and its line, the two sides as white
 * cards, and the choices as bordered cards with a tick at the right (the picked one with the 2 px
 * Revolver edge and the lilac fill, like the new story's category cards); each card is the label of
 * a real radio button, so the group still reads and works as radio buttons.
 * Who uses it: SeriesJoinForm. What it calls: SeriesJoinSide, SeriesJoinMergePicks, CheckIcon and
 * lib/seriesJoin.ts.
 */
import type { ReactNode } from 'react';

import { CheckIcon } from '@/components/icons/CheckIcon';
import { cn } from '@/lib/utils';

import type { JoinPair } from '../api/seriesJoin';
import { linesToPick, pairLines } from '../lib/seriesJoin';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { SeriesJoinMergePicks } from './SeriesJoinMergePicks';
import { SeriesJoinSide } from './SeriesJoinSide';

/** What the writer chose for one pair, while the page is open. */
export interface PairState {
  choice: 'merge' | 'keep_both' | 'use_series';
  /** The keys of the differing lines picked from the book when merging. */
  bookPicks: ReadonlySet<string>;
}

/** What the card needs. */
interface SeriesJoinPairCardProps {
  pair: JoinPair;
  bookTitle: string;
  /** The book's name once Keep both renames it, "Mara Rus (book 2)". */
  keptName: string;
  state: PairState;
  onChange: (state: PairState) => void;
}

/** The three choices, in the board's order. */
const choices = [
  { value: 'merge', label: 'merge', hint: 'mergeHint' },
  { value: 'keep_both', label: 'keepBoth', hint: 'keepBothHint' },
  { value: 'use_series', label: 'useSeries', hint: 'useSeriesHint' },
] as const;

/**
 * One merge line picked from one side, keeping the other picks.
 *
 * @param state - the pair's choice now
 * @param key - the line
 * @param side - where its value comes from
 * @returns the new choice
 */
function withLinePicked(state: PairState, key: string, side: 'series' | 'book'): PairState {
  const bookPicks = new Set(state.bookPicks);
  if (side === 'book') bookPicks.add(key);
  else bookPicks.delete(key);
  return { ...state, bookPicks };
}

/** One choice as a bordered card (the kit's .pick4 .pk): the name, its line, a tick at the right. */
function ChoiceCard({
  id,
  name,
  label,
  note,
  isChosen,
  onChoose,
}: {
  id: string;
  name: string;
  label: string;
  note: string;
  isChosen: boolean;
  onChoose: () => void;
}) {
  return (
    <label
      htmlFor={id}
      className={cn(
        'flex min-w-0 cursor-pointer items-center gap-4 rounded-card px-4 py-4 text-ink-heading has-[:focus-visible]:outline-2 has-[:focus-visible]:outline-offset-2 has-[:focus-visible]:outline-(--focus-ring) has-[:focus-visible]:outline-solid',
        isChosen ? 'border-2 border-chip-on bg-hero' : 'border border-control-border bg-page',
      )}
    >
      {/* The real radio button, out of sight: the card is its label, the tick its picture. */}
      <input
        id={id}
        type="radio"
        name={name}
        className="sr-only"
        checked={isChosen}
        onChange={onChoose}
        aria-labelledby={`${id}-label`}
        aria-describedby={`${id}-note`}
      />
      <span className="flex min-w-0 flex-1 flex-wrap items-baseline gap-x-4 gap-y-1">
        <span id={`${id}-label`} className="type-long font-semibold">
          {label}
        </span>
        <span id={`${id}-note`} className="type-meta text-ink-muted">
          {note}
        </span>
      </span>
      <span
        aria-hidden="true"
        className={cn(
          'grid size-6 shrink-0 place-items-center rounded-cover border',
          isChosen
            ? 'border-chip-on bg-chip-on text-chip-on-text'
            : 'border-control-border text-transparent',
        )}
      >
        <CheckIcon size={14} />
      </span>
    </label>
  );
}

/**
 * "What to do": the three choices as cards, with the merge picks under Merge into one while it is
 * chosen.
 *
 * @returns the radio group
 */
function PairChoices({
  pairId,
  name,
  keptName,
  state,
  onChange,
  picks,
}: {
  pairId: string;
  name: string;
  keptName: string;
  state: PairState;
  onChange: (state: PairState) => void;
  picks: ReactNode;
}) {
  const { t } = useAtlasTranslation();
  return (
    <fieldset className="m-0 flex min-w-0 flex-col gap-3 border-0 p-0">
      <legend className="mb-2 type-label font-semibold text-ink-heading">
        {t('series.join.pair.choiceLegend')}
      </legend>
      {choices.map((choice) => (
        <div key={choice.value} className="flex flex-col gap-3">
          <ChoiceCard
            id={`${pairId}-${choice.value}`}
            name={`${pairId}-choice`}
            label={t(`series.join.pair.${choice.label}`)}
            note={t(`series.join.pair.${choice.hint}`, { name, newName: keptName })}
            isChosen={state.choice === choice.value}
            onChoose={() => onChange({ ...state, choice: choice.value })}
          />
          {choice.value === 'merge' && state.choice === 'merge' && picks}
        </div>
      ))}
    </fieldset>
  );
}

/**
 * Renders the pair.
 *
 * @returns a box with the two sides and the choice
 */
export function SeriesJoinPairCard({
  pair,
  bookTitle,
  keptName,
  state,
  onChange,
}: SeriesJoinPairCardProps) {
  const { t } = useAtlasTranslation();
  const name = pair.seriesItem.name;
  const lines = pairLines(pair);
  // The lines both sides fill in differently: marked "Differs" and picked one by one when merging.
  const differing = linesToPick(lines);
  const differingKeys = new Set(differing.map((line) => line.key));
  const headingId = `join-pair-${pair.bookItem.id}`;

  return (
    <section aria-labelledby={headingId} className="flex min-w-0 flex-col gap-3">
      <div>
        <h2 id={headingId} className="m-0 type-heading text-ink-heading">
          {t('series.join.pair.heading', { name })}
        </h2>
        <p className="m-0 mt-1 type-meta text-ink-muted">{t('series.join.pair.lead', { name })}</p>
      </div>
      <div className="grid gap-3 md:grid-cols-2">
        <SeriesJoinSide
          kind={pair.kind}
          whereLine={t('series.join.pair.seriesSide', { number: pair.seriesItem.bookNumber })}
          id={pair.seriesItem.id}
          name={name}
          lines={lines}
          differingKeys={differingKeys}
          side="series"
        />
        <SeriesJoinSide
          kind={pair.kind}
          whereLine={t('series.join.pair.bookSide', { title: bookTitle })}
          id={pair.bookItem.id}
          name={pair.bookItem.name}
          lines={lines}
          differingKeys={differingKeys}
          side="book"
        />
      </div>
      <PairChoices
        pairId={headingId}
        name={name}
        keptName={keptName}
        state={state}
        onChange={onChange}
        picks={
          <SeriesJoinMergePicks
            pairId={pair.bookItem.id}
            lines={differing}
            bookPicks={state.bookPicks}
            onPick={(key, side) => onChange(withLinePicked(state, key, side))}
          />
        }
      />
    </section>
  );
}
