/**
 * SeriesStoryPicker: "Stories in the series, in order" on Make a series (story PREMIUM-2a, board
 * E39). One row per story of the writer's between hairlines: a tick, the title and a quiet line
 * with its writing status and what is out ("Drafting · 15 chapters out", board E39 in
 * NEWLOOK-8b); a ticked story shows "Book 2" with Earlier and Later; a story already in another
 * series says which and can't be ticked (a story is in one series at most).
 * Who uses it: MakeSeriesForm. What it calls: useMyStoryPlans (the status and the published
 * parts), planPublishedFact, MetaLine, SeriesMoveButtons, lib/seriesOrder.
 */
import { FieldProblem } from '@/components/ui/FieldProblem';
import { MetaLine } from '@/components/ui/MetaLine';
import type { MyStory } from '@/features/writing/api/stories';

import type { StoryPlanSummary } from '../api/storyPlanList';
import { useMyStoryPlans } from '../hooks/useMyStoryPlans';
import { planPublishedFact } from '../lib/planRowFacts';
import { moveSeriesBook, toggleSeriesBook } from '../lib/seriesOrder';
import { useAtlasTranslation } from '../registerAtlasTranslations';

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

/**
 * The quiet line under a story's title: its writing status, then what is out.
 *
 * @returns the words, empty for a story with no plan yet
 */
function usePlanFacts(story: MyStory, plan: StoryPlanSummary | undefined): string[] {
  const { t } = useAtlasTranslation();
  if (plan === undefined) return [];
  const published = planPublishedFact(plan, story.categorySlug);
  const publishedWords =
    published.kind === 'notPublished'
      ? t('home.notPublished')
      : t(`home.${published.kind}`, { count: published.count });
  return [t(`writingStatus.${plan.writingStatus}`), publishedWords];
}

/** One story's row. */
function PickerRow({
  story,
  plan,
  otherSeries,
  chosenIds,
  onChange,
}: Omit<SeriesStoryPickerProps, 'stories' | 'otherSeriesOf' | 'problem'> & {
  story: MyStory;
  plan: StoryPlanSummary | undefined;
  otherSeries: string | undefined;
}) {
  const { t } = useAtlasTranslation();
  const facts = usePlanFacts(story, plan);
  const place = chosenIds.indexOf(story.id);
  const boxId = `series-pick-${story.id}`;
  return (
    <li className="flex min-h-15 min-w-0 items-center gap-3 border-b border-hairline py-2">
      <input
        id={boxId}
        type="checkbox"
        className="size-5 shrink-0 accent-(--quiet-pressed-bg)"
        checked={place !== -1}
        disabled={otherSeries !== undefined}
        onChange={() => onChange(toggleSeriesBook(chosenIds, story.id))}
      />
      <div className="flex min-w-0 flex-1 flex-col">
        <label htmlFor={boxId} className="type-label font-semibold break-words text-ink-heading">
          {story.title}
        </label>
        {otherSeries === undefined ? (
          <MetaLine facts={facts.map((text) => ({ text }))} />
        ) : (
          <span className="type-meta">{t('series.dialog.inOther', { name: otherSeries })}</span>
        )}
      </div>
      {place !== -1 && (
        <div className="flex shrink-0 items-center gap-3">
          <span className="type-label font-semibold text-ink-heading">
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
  const { plans } = useMyStoryPlans();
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
      <ul className="m-0 list-none border-t border-hairline p-0">
        {stories.map((story) => (
          <PickerRow
            key={story.id}
            story={story}
            plan={plans?.find((candidate) => candidate.slug === story.slug)}
            otherSeries={otherSeriesOf.get(story.id)}
            chosenIds={chosenIds}
            onChange={onChange}
          />
        ))}
      </ul>
      <p id="series-books-note" className="m-0 mt-3 type-meta">
        {t('series.dialog.booksNote')}
      </p>
      <FieldProblem id="series-books-problem" isShown={problem !== null}>
        {problem}
      </FieldProblem>
    </fieldset>
  );
}
