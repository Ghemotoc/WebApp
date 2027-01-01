/**
 * useNamesSearch: the search for names by what they mean (S1-E3-35; Robert, 31 Dec 2026: "they put
 * star and then they find names like Estrella or Estelle").
 *
 * It starts only with the button or Enter, never while somebody types. The word lives in this page's
 * memory only: not in the address, not in this browser's storage and not in the saved answers.
 * Who calls it: TenNames. What it calls: fetchNamesByMeaning → search_character_names().
 */
import { useMutation } from '@tanstack/react-query';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { fetchNamesByMeaning } from '../api/characterNames';

import { useNamesKind } from './useNamesKind';

/** How many names show at first, and how many more each press of "More names" adds. */
const firstNames = 10;
const moreNames = 20;

/** The search field, for its label and for the focus after "Clear search". */
export const namesSearchFieldId = 'names-search';

/**
 * Follows the field and what was found.
 *
 * @param languageSlug - the language of the names, or null for any
 * @returns what is typed and its setter, `found` (null without a search; its `word` is the one that
 *   was searched), whether an answer is on its way or failed, and the three presses
 */
export function useNamesSearch(languageSlug: string | null) {
  const { i18n } = useTranslation();
  const kind = useNamesKind();
  const [typed, setTyped] = useState('');
  const [shownCount, setShownCount] = useState(firstNames);
  const answer = useMutation({
    // Forgotten as soon as the page closes.
    gcTime: 0,
    mutationFn: async (word: string) => {
      const found = await fetchNamesByMeaning(await requireClient(), {
        kind,
        language: i18n.language,
        word,
        languageSlug,
      });
      return { ...found, word };
    },
  });
  const focusField = () => document.getElementById(namesSearchFieldId)?.focus();

  /** Searches for the typed word; an empty field gets the focus instead. */
  function search() {
    const word = typed.trim();
    if (word === '') return focusField();
    setShownCount(firstNames);
    answer.mutate(word);
  }

  /** Ends the search: the ten names come back and the empty field has the focus. */
  function clear() {
    setTyped('');
    answer.reset();
    focusField();
  }

  const found = answer.data;
  return {
    typed,
    setTyped,
    found:
      found === undefined
        ? null
        : {
            word: found.word,
            isSpelling: found.is_spelling,
            names: found.names.slice(0, shownCount),
            hasMore: found.names.length > shownCount,
          },
    isSearching: answer.isPending,
    hasFailed: answer.isError,
    search,
    clear,
    showMore: () => setShownCount(shownCount + moreNames),
  };
}

/** What the search gives the parts that show it. */
export type NamesSearch = ReturnType<typeof useNamesSearch>;
