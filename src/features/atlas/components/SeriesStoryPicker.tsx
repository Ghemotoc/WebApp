/**
 * SeriesStoryPicker: "Stories in the series, in order" on Make a series (story PREMIUM-2a, board
 * E39). One row per story of the writer's: a tick, the cover and the title; a ticked story shows
 * "Book 2" with Earlier and Later; a story already in another series says which and can't be
 * ticked (a story is in one series at most).
 * Who uses it: MakeSeriesForm. What it calls: SeriesBookCover, SeriesMoveButtons, lib/seriesOrder.
 */
import { FieldProblem } from '@/components/ui/FieldProblem';
import type { MyStory } from '@/features/writing/api/stories';

import { moveSeriesBook, toggleSeriesBook } from '../lib/seriesOrder';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { SeriesBookCover } from './SeriesBookCover';
import { SeriesMoveButtons } from './SeriesMoveButtons';

/** What the picker needs. */
interface SeriesStoryPickerProps {
  stories: MyStory[];
  /** For each story already in a series, that series' name. */
  otherSeriesOf: Map<string, string>;
  chosenIds: string[];
  onChange: (chosenIds: string[]) => void;
  /** "Tick at least one story." after pressing Next with none ticked. */
  problem: string | null;
}

/** One story's row. */
function PickerRow({
  story,
  otherSeries,
  chosenIds,
  onChange,
}: Omit<SeriesStoryPickerProps, 'stories' | 'otherSeriesOf' | 'problem'> & {
  story: MyStory;
  otherSeries: string | undefined;
}) {
  const { t } = useAtlasTranslation();
  const place = chosenIds.indexOf(story.id);
  const boxId = `series-pick-${story.id}`;
  return (
    <li className="flex min-w-0 items-start gap-3 py-2">
      <input
        id={boxId}
        type="checkbox"
        className="mt-1 size-6 shrink-0"
        checked={place !== -1}
        disabled={otherSeries !== undefined}
        onChange={() => onChange(toggleSeriesBook(chosenIds, story.id))}
      />
      <SeriesBookCover story={story} className="w-10 shrink-0" />
      <div className="flex min-w-0 flex-1 flex-col gap-1">
        <label htmlFor={boxId} className="type-body font-semibold break-words text-ink-heading">
          {story.title}
        </label>
        {otherSeries !== undefined && (
          <span className="type-meta">{t('series.dialog.inOther', { name: otherSeries })}</span>
        )}
      </div>
      {place !== -1 && (
        <div className="flex shrink-0 items-center gap-3">
          <span className="type-meta font-semibold">
            {t('series.bookNumber', { number: place + 1 })}
          </span>
          <SeriesMoveButtons
            earlierLabel={t('series.dialog.earlier', { title: story.title })}
            laterLabel={t('series.dialog.later', { title: story.title })}
            isFirst={place === 0}
            isLast={place === chosenIds.length - 1}
            onMove={(direction) => onChange(moveSeriesBook(chosenIds, story.id, direction))}
          />
        </div>
      )}
    </li>
  );
}

/**
 * Renders the list with its heading and note.
 *
 * @returns the fieldset of stories
 */
export function SeriesStoryPicker({
  stories,
  otherSeriesOf,
  chosenIds,
  onChange,
  problem,
}: SeriesStoryPickerProps) {
  const { t } = useAtlasTranslation();
  return (
    <fieldset
      id="series-books"
      tabIndex={-1}
      aria-describedby={
        problem === null ? 'series-books-note' : 'series-books-note series-books-problem'
      }
      className="m-0 flex min-w-0 flex-col gap-1 border-0 p-0"
    >
      <legend className="mb-2 type-label font-semibold text-ink-heading">
        {t('series.dialog.books')}
      </legend>
      <ul className="m-0 list-none p-0">
        {stories.map((story) => (
          <PickerRow
            key={story.id}
            story={story}
            otherSeries={otherSeriesOf.get(story.id)}
            chosenIds={chosenIds}
            onChange={onChange}
          />
        ))}
      </ul>
      <p id="series-books-note" className="m-0 type-meta">
        {t('series.dialog.booksNote')}
      </p>
      <FieldProblem id="series-books-problem" isShown={problem !== null}>
        {problem}
      </FieldProblem>
    </fieldset>
  );
}
