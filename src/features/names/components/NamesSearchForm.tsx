/**
 * NamesSearchForm: "Search by meaning", the field and its button in the bar over the names
 * (S1-E3-35; drawn by DESIGN on 31 December 2026).
 *
 * The label stands inside the field, before the word, and above it under 640 px, where the example
 * would be cut beside it (DESIGN, 1 January 2027). "Clear search" is there only while results
 * show. The field is no part of the address and has no name, so a form sent without the page's code
 * carries nothing.
 * Who shows it: NamesBar. What it calls: useNamesSearch, through its props.
 */
import type { FormEvent } from 'react';

import { SearchIcon } from '@/components/icons/SearchIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { normaliseTypedText } from '@/lib/romanian-text';
import { cn } from '@/lib/utils';

import { namesSearchFieldId, type NamesSearch } from '../hooks/useNamesSearch';
import { useNamesTranslation } from '../registerNamesTranslations';

/** The longest word the database reads. */
const longestWord = 60;

/**
 * "Clear search": inside the field from 768 px, under the button on a narrower screen, where the word
 * needs the room.
 *
 * @param props.search - the search of the page
 * @param props.className - where it shows
 * @returns the button
 */
function ClearSearch({ search, className }: { search: NamesSearch; className: string }) {
  const { t } = useNamesTranslation();
  return (
    <button
      type="button"
      onClick={search.clear}
      className={cn(buttonClassName({ variant: 'text' }, 'shrink-0'), className)}
    >
      {t('search.clear')}
    </button>
  );
}

/**
 * Renders the field and the button.
 *
 * @param props.search - the search of the page
 * @returns the form
 */
export function NamesSearchForm({ search }: { search: NamesSearch }) {
  const { t } = useNamesTranslation();
  /** The button and Enter both come here. */
  function submit(event: FormEvent) {
    event.preventDefault();
    search.search();
  }
  return (
    <form role="search" onSubmit={submit} className="flex min-w-0 flex-1 flex-wrap gap-2">
      <div className="flex min-h-12 min-w-0 flex-1 flex-wrap items-center gap-x-3 max-sm:basis-full rounded-field border border-control-border bg-field px-4 focus-within:[outline:2px_solid_var(--focus-ring)]">
        <SearchIcon aria-hidden="true" size={20} className="shrink-0 text-ink max-sm:hidden" />
        <label
          htmlFor={namesSearchFieldId}
          className="type-label font-semibold text-ink-heading max-sm:basis-full max-sm:pt-3"
        >
          {t('search.label')}
        </label>
        <input
          id={namesSearchFieldId}
          type="search"
          enterKeyHint="search"
          autoComplete="off"
          maxLength={longestWord}
          placeholder={t('search.placeholder')}
          value={search.typed}
          onChange={(event) => {
            normaliseTypedText(event.target);
            search.setTyped(event.target.value);
          }}
          className="h-11 min-w-16 flex-1 border-0 bg-transparent p-0 font-body type-body text-ink shadow-none! outline-none! [&::-webkit-search-cancel-button]:appearance-none"
        />
        {search.found !== null && <ClearSearch search={search} className="max-md:hidden" />}
      </div>
      <button
        type="submit"
        aria-disabled={search.isSearching}
        className={buttonClassName({ variant: 'secondary' }, 'h-12 shrink-0 max-sm:w-full')}
      >
        {t('search.button')}
      </button>
      {search.found !== null && <ClearSearch search={search} className="w-full md:hidden" />}
    </form>
  );
}
