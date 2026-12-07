/**
 * GenreSuggestions: five genres to add with one press, under the genre field (NEWLOOK-7a, board
 * D02: "Coming of age, Romance, Thriller, Fantasy, Humour" as chips with a plus).
 *
 * They are the first five of the genres the empty field already offers (the most common ones,
 * lib/genreChoices.ts suggestedGenres()), so the row and the pop-up list never disagree. The row
 * hides once three genres are picked.
 * Who shows it: GenrePickerField. What it calls: AddChip.
 */
import { useTranslation } from 'react-i18next';

import type { GenreChoice } from '../lib/genreChoices';

import { AddChip } from './AddChip';

/** How many suggestions the board shows. */
const SHOWN_SUGGESTIONS = 5;

/** What the row needs. */
export interface GenreSuggestionsProps {
  /** The suggested genres not yet picked, most common first. */
  suggestions: readonly GenreChoice[];
  /** Adds one, by its slug. */
  onAdd: (slug: string) => void;
}

/**
 * Renders the row.
 *
 * @returns the labelled group of chips, or nothing when there is nothing to suggest
 */
export function GenreSuggestions({ suggestions, onAdd }: GenreSuggestionsProps) {
  const { t } = useTranslation('writing');
  const shown = suggestions.slice(0, SHOWN_SUGGESTIONS);
  if (shown.length === 0) return null;
  return (
    <div role="group" aria-label={t('genres.suggested')} className="flex flex-wrap gap-2">
      {shown.map((choice) => (
        <AddChip
          key={choice.slug}
          label={choice.name}
          accessibleName={t('genres.addSuggested', { genre: choice.name })}
          onAdd={() => onAdd(choice.slug)}
        />
      ))}
    </div>
  );
}
