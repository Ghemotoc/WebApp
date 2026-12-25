/**
 * SearchForm: the search field with "Search" and "Clear" (story S1-E5-04; user story 1.7, board
 * A07-Search).
 *
 * Nothing happens while the member types: the results come only after Search or the Enter key
 * (S1-E5-28; Robert, 25 Dec 2026: "I would prefer it if people had to wait until they pressed
 * search before offering suggestions"). Until then the page keeps the last search's results.
 * A search puts the term in the address with a history entry, so Back works, and keeps the term in
 * Recent searches on this device (lib/recentSearches.ts); one letter says that two are needed.
 * "Clear" empties the field and puts the focus back in it.
 * Both keep the results tab in use (the scope chips before a search, the tabs after it), so the
 * search opens where the member asked (user story 1.7, board A07).
 * Look (board A07): one bordered field the width of the page, with a quiet Search button beside
 * it; Clear is a round × named "Clear the search", shown once there is text, and the browser's own ×
 * is hidden, so there is one (S1-E5-30). The button shows on
 * phones too, under the field so the words keep their room, as in the forum search (S1-E5-28; it
 * replaces CALM-7c, which hid it there).
 * Who uses it: SearchPage. What it calls: the router and lib/recentSearches.ts.
 */
import { useId, useRef, useState, type FormEvent } from 'react';
import { useNavigate } from 'react-router';

import { CrossIcon } from '@/components/icons/CrossIcon';
import { Button } from '@/components/ui/Button';
import { SearchInput } from '@/components/ui/SearchInput';

import { addRecentSearch } from '../lib/recentSearches';
import { isSearchable, searchAddress } from '../lib/searchAddresses';
import { useSearchTranslation } from '../registerSearchTranslations';

/** What the form needs. */
export interface SearchFormProps {
  /** The term in the address now. */
  initialTerm?: string;
  /** The results tab the search opens on (the address's "in"); Stories when left out. */
  scope?: string;
}

/**
 * Renders the form.
 *
 * @returns the search form
 */
export function SearchForm({ initialTerm = '', scope = 'stories' }: SearchFormProps) {
  const { t } = useSearchTranslation();
  const navigate = useNavigate();
  const id = useId();
  const field = useRef<HTMLInputElement>(null);
  const [term, setTerm] = useState(initialTerm);
  const [lastAddressTerm, setLastAddressTerm] = useState(initialTerm);
  // A new term from outside the field (a recent search, Back) fills the field; one sent from the
  // field is already there.
  if (initialTerm !== lastAddressTerm) {
    setLastAddressTerm(initialTerm);
    if (initialTerm.trim() !== term.trim()) setTerm(initialTerm);
  }

  /** Opens the search page for what was typed, and remembers it on this device. */
  function handleSubmit(event: FormEvent) {
    event.preventDefault();
    if (isSearchable(term.trim())) addRecentSearch(term);
    void navigate(searchAddress(term, scope));
  }

  return (
    // Board A07 (the kit's `.sbox`): a 56 px field and button, the row at most 880 px wide.
    <form
      role="search"
      onSubmit={handleSubmit}
      className="flex max-w-[880px] items-center gap-3 max-sm:flex-col max-sm:items-start"
    >
      <div className="relative min-w-0 flex-1 max-sm:w-full">
        <SearchInput
          ref={field}
          id={id}
          enterKeyHint="search"
          label={t('form.label')}
          placeholder={t('form.placeholder')}
          value={term}
          onChange={(event) => setTerm(event.target.value)}
          className="h-14 w-full rounded-field border border-control-border bg-field pr-14 pl-12 font-body type-long text-ink [&::-webkit-search-cancel-button]:appearance-none"
        />
        {term !== '' && (
          <button
            type="button"
            aria-label={t('form.clearLabel')}
            className="absolute top-1/2 right-2 inline-flex size-9 -translate-y-1/2 items-center justify-center rounded-field border border-control-border bg-field text-ink-heading hover:bg-tint"
            onClick={() => {
              setTerm('');
              field.current?.focus();
            }}
          >
            <CrossIcon size={18} />
          </button>
        )}
      </div>
      <Button type="submit" variant="secondary" className="h-14 max-sm:h-11">
        {t('form.submit')}
      </Button>
    </form>
  );
}
