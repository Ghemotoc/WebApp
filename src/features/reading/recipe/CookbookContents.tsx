/**
 * CookbookContents: a cookbook's contents on its story page (COOK-4c, board K05-Cookbook).
 *
 * In place of the plain chapter list, a story with Recipe chapters shows "Recipes" with how many
 * there are, two filters (Vegetarian, Under 30 min) and a table: the number, the recipe (a link to
 * it), its total time and its diet marks in words, never icons alone. A book of how-to guides
 * says "Steps" and shows the difficulty in place of the diet. Long books show the first ten rows
 * and "Show 14 more". Chapters in prose (an introduction) keep their row, with a dot where a fact
 * is missing, and drop out while a filter is on.
 *
 * It is a lazy chunk with its texts in the "recipes" namespace, so an ordinary story page never
 * downloads it (scripts/check-bundle-size.ts).
 * Who uses it: StoryPage (StoryChapters), for readers of a story with laid-out chapters.
 * What it calls: lib/cookbookContents.ts for the rules, useRecipeTimeWords for the times.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { Chip } from '@/components/ui/Chip';

import type { StoryPageChapter } from '../api/storyPage';
import { chapterListTitle } from '../lib/chapterListTitle';
import {
  filterCookbookRows,
  NO_COOKBOOK_FILTERS,
  type CookbookFilters,
  type CookbookKind,
} from '../lib/cookbookContents';
import { useRecipeTranslation } from '../registerRecipeTranslations';

import { useRecipeTimeWords } from './useRecipeTimeWords';

/** How many rows show before "Show N more" (board K05 folds 24 recipes to the first few). */
const FOLDED_ROW_COUNT = 10;

/** What the contents need. */
export interface CookbookContentsProps {
  chapters: StoryPageChapter[];
  storySlug: string;
  kind: CookbookKind;
}

/** The cell for a missing fact: a dot people see and words a screen reader says. */
function MissingFact() {
  const { t } = useRecipeTranslation();
  return (
    <span className="text-ink-muted">
      <span aria-hidden="true">·</span>
      <span className="sr-only">{t('contents.notGiven')}</span>
    </span>
  );
}

/**
 * The last column's words: a recipe's diet marks ("Vegan · Gluten free") or a guide's difficulty.
 *
 * @returns the words, or the missing-fact dot
 */
function ExtraFact({ chapter }: { chapter: StoryPageChapter }) {
  const { t } = useRecipeTranslation();
  const summary = chapter.layoutSummary;
  if (summary === null) return <MissingFact />;
  if (chapter.layout === 'how_to') {
    return summary.difficulty === null ? (
      <MissingFact />
    ) : (
      <>{t(`howTo.levels.${summary.difficulty}`)}</>
    );
  }
  if (summary.diet.length === 0) return <MissingFact />;
  return <>{summary.diet.map((diet) => t(`diets.${diet}`)).join(' · ')}</>;
}

/** One row: number, linked title, total time and the last fact. */
function ContentsRow({ chapter, storySlug }: { chapter: StoryPageChapter; storySlug: string }) {
  const { t } = useTranslation('reading');
  const timeWords = useRecipeTimeWords();
  const minutes = chapter.layoutSummary?.totalMinutes ?? null;
  return (
    <tr className="border-b border-border align-top">
      <td className="py-3 pr-4 type-meta text-ink-muted">{chapter.kindNumber ?? ''}</td>
      <th scope="row" className="py-3 pr-4 text-left font-semibold text-ink-heading">
        <Link
          to={`/s/${storySlug}/${chapter.code}`}
          className="text-inherit no-underline hover:underline"
        >
          {chapterListTitle(chapter, t)}
        </Link>
      </th>
      <td className="py-3 pr-4 whitespace-nowrap">
        {minutes === null ? <MissingFact /> : timeWords(minutes)}
      </td>
      <td className="py-3">
        <ExtraFact chapter={chapter} />
      </td>
    </tr>
  );
}

/** The filter chips; Vegetarian only in a recipe book (a guide has no diet). */
function ContentsFilters(props: {
  kind: CookbookKind;
  filters: CookbookFilters;
  onChange: (filters: CookbookFilters) => void;
}) {
  const { t } = useRecipeTranslation();
  const { kind, filters, onChange } = props;
  return (
    <div
      role="group"
      aria-label={t(`contents.filters.${kind}`)}
      className="mb-4 flex flex-wrap gap-2"
    >
      {kind === 'recipes' && (
        <Chip
          isPressed={filters.vegetarian}
          onPressedChange={(isPressed) => onChange({ ...filters, vegetarian: isPressed })}
        >
          {t('diets.vegetarian')}
        </Chip>
      )}
      <Chip
        isPressed={filters.under30}
        onPressedChange={(isPressed) => onChange({ ...filters, under30: isPressed })}
      >
        {t('contents.under30')}
      </Chip>
    </div>
  );
}

/** The table head: number (for screen readers), title, Total, Diet or Difficulty. */
function ContentsHead({ kind }: { kind: CookbookKind }) {
  const { t } = useRecipeTranslation();
  return (
    <thead>
      <tr className="border-b border-border text-left type-meta text-ink-muted">
        <th scope="col" className="py-2 pr-4 font-semibold">
          <span className="sr-only">{t('contents.number')}</span>
        </th>
        <th scope="col" className="py-2 pr-4 font-semibold">
          {t(`contents.titleColumn.${kind}`)}
        </th>
        <th scope="col" className="py-2 pr-4 font-semibold">
          {t('contents.total')}
        </th>
        <th scope="col" className="py-2 font-semibold">
          {kind === 'recipes' ? t('contents.diet') : t('howTo.facts.difficulty')}
        </th>
      </tr>
    </thead>
  );
}

/**
 * Renders the cookbook's contents.
 *
 * @returns the heading, the filters and the table (or "nothing matches")
 */
export default function CookbookContents({ chapters, storySlug, kind }: CookbookContentsProps) {
  const { t } = useRecipeTranslation();
  const [filters, setFilters] = useState<CookbookFilters>(NO_COOKBOOK_FILTERS);
  const [isOpen, setIsOpen] = useState(false);
  // Step 1: the rows the filters keep, then the fold (a filtered list never folds).
  const rows = filterCookbookRows(chapters, filters);
  const isFiltered = rows !== chapters;
  const shown = isOpen || isFiltered ? rows : rows.slice(0, FOLDED_ROW_COUNT);
  const hiddenCount = rows.length - shown.length;
  // The count beside the heading names one kind, so a guide in a recipe book isn't called a
  // recipe (COOK-QA).
  const countedLayout = kind === 'recipes' ? 'recipe' : 'how_to';
  const laidOutCount = chapters.filter((chapter) => chapter.layout === countedLayout).length;
  return (
    <section aria-labelledby="story-chapters-heading" className="flex flex-col gap-1">
      <div className="flex items-baseline justify-between gap-4">
        <h2 id="story-chapters-heading" className="m-0 type-h2 text-ink-heading">
          {t(`contents.heading.${kind}`)}
        </h2>
        <p className="m-0 type-meta text-ink-muted">
          {t(`contents.count.${kind}`, { count: laidOutCount })}
        </p>
      </div>
      <ContentsFilters kind={kind} filters={filters} onChange={setFilters} />
      {rows.length === 0 ? (
        <p className="m-0 type-body text-ink-muted">{t(`contents.noMatch.${kind}`)}</p>
      ) : (
        // Words may break anywhere, so four columns still fit a 320 px phone (COOK-QA).
        <table className="w-full border-collapse type-body wrap-anywhere">
          <ContentsHead kind={kind} />
          <tbody>
            {shown.map((chapter) => (
              <ContentsRow key={chapter.code} chapter={chapter} storySlug={storySlug} />
            ))}
          </tbody>
        </table>
      )}
      {hiddenCount > 0 && (
        <button
          type="button"
          onClick={() => setIsOpen(true)}
          className={`${buttonClassName({ variant: 'text' })} self-start`}
        >
          {t('contents.showMore', { count: hiddenCount })}
        </button>
      )}
    </section>
  );
}
