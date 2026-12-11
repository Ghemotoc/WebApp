/**
 * SearchUnderstoodChips: the filters read from a search in plain words, above the stories
 * (SEARCH-2c, board A08b).
 *
 * "Filters:" in the meta type, then one selected chip per filter (Revolver by day, violet at
 * night, the kit's `.chip.on`) with a cross: "Fantasy ×", "Completed ×", "French ×". Pressing one
 * takes that filter off, and its words are searched for again. Each chip is named "Remove filter
 * Fantasy", as the board names it. The chips follow the board's order (genre, status, language,
 * rating, with category after genre and length after language), whatever the order typed.
 * Who uses it: SearchStoriesTab. What it calls: useGenres() for the genre's name, the writing and
 * search locale files for the other names; the parent changes the address.
 */
import { useTranslation } from 'react-i18next';

import { CrossIcon } from '@/components/icons/CrossIcon';
import { genreName } from '@/features/writing/api/genres';
import { useGenres } from '@/features/writing/hooks/useGenres';
import { languageNameIn } from '@/lib/language-names';

import type { UnderstoodFilter, UnderstoodKind } from '../lib/searchUnderstanding';
import { useSearchTranslation } from '../registerSearchTranslations';

/** What the chips need. */
export interface SearchUnderstoodChipsProps {
  filters: readonly UnderstoodFilter[];
  /** Takes one filter off. */
  onRemove: (kind: UnderstoodKind) => void;
}

/** The board's order of the chips. */
const chipOrder: readonly UnderstoodKind[] = [
  'genre',
  'category',
  'completion',
  'language',
  'length',
  'rating',
];

/**
 * The words on one chip, in the interface language.
 *
 * @returns a function from a filter to its label
 */
function useFilterLabel(): (filter: UnderstoodFilter) => string {
  const { t: tWriting, i18n } = useTranslation('writing');
  const { t } = useSearchTranslation();
  const { genres } = useGenres();
  const language = i18n.language;
  return (filter) => {
    // Step 1: each kind has its own name: the genre's, the language's, the status's or the rating's.
    if (filter.kind === 'genre') {
      const genre = genres.find((each) => each.slug === filter.value);
      return genre === undefined ? filter.text : genreName(genre, language);
    }
    if (filter.kind === 'language') return languageNameIn(filter.value, language);
    if (filter.kind === 'completion') return tWriting(`status.${filter.value}`);
    if (filter.kind === 'category') return tWriting(`categories.${filter.value}`);
    if (filter.kind === 'length') return t(`filters.lengths.${filter.value}`);
    return tWriting(`rating.${filter.value}`);
  };
}

/**
 * Renders the chips, or nothing when no filter was read.
 *
 * @param props.filters - the filters read from the search
 * @param props.onRemove - takes one off
 * @returns the group of chips
 */
export function SearchUnderstoodChips({ filters, onRemove }: SearchUnderstoodChipsProps) {
  const { t } = useSearchTranslation();
  const labelOf = useFilterLabel();
  if (filters.length === 0) return null;
  const ordered = [...filters].sort(
    (first, second) => chipOrder.indexOf(first.kind) - chipOrder.indexOf(second.kind),
  );
  return (
    <div
      role="group"
      aria-label={t('understood.label')}
      className="flex flex-wrap items-center gap-2"
    >
      <span className="type-meta text-ink-muted">{t('understood.title')}</span>
      {ordered.map((filter) => {
        const label = labelOf(filter);
        return (
          <button
            key={filter.kind}
            type="button"
            aria-label={t('understood.remove', { filter: label })}
            onClick={() => onRemove(filter.kind)}
            className="relative inline-flex h-9 items-center gap-2 rounded-field border border-chip-on bg-chip-on px-4 font-body type-meta leading-none font-semibold whitespace-nowrap text-chip-on-text after:absolute after:inset-x-0 after:top-1/2 after:h-11 after:-translate-y-1/2 after:content-['']"
          >
            {label}
            <CrossIcon />
          </button>
        );
      })}
    </div>
  );
}
