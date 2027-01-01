/**
 * useKindWords: the words that differ between the first names' pages and the last names' pages
 * (S1-E3-34), in one place, so no component has to choose between two texts itself.
 *
 * Who calls it: LanguageMenu's finder, NamesByLanguage, LetterLinks, NamesPage and TenNames. What it
 * calls: useNamesKind for the kind of the page.
 */
import type { NameLanguage } from '../api/characterNames';
import { useNamesTranslation } from '../registerNamesTranslations';

import { useNamesKind } from './useNamesKind';

/** The words of one kind. */
interface KindWords {
  /** The heading over ten names by chance. */
  listTitle: (hasMeanings: boolean) => string;
  /** What a screen reader says for "We're not sure". */
  notSureLabel: string;
  /** "Swedish last names by letter"; undefined for names without a known language. */
  lettersTitle: (language: NameLanguage) => string | undefined;
  /** What a screen reader says for a letter. */
  letterLabel: (letter: string) => string;
}

/**
 * Gives the words of the page's kind.
 *
 * @returns the words
 */
export function useKindWords(): KindWords {
  const { t } = useNamesTranslation();
  const kind = useNamesKind();
  if (kind === 'last') {
    return {
      listTitle: (hasMeanings) => t(hasMeanings ? 'list.lastTitle' : 'kind.last'),
      notSureLabel: t('list.notSureLast'),
      lettersTitle: ({ last_many }) =>
        last_many === undefined ? undefined : t('letters.lastTitle', { last_many }),
      letterLabel: (letter) => t('letters.lastLabel', { letter }),
    };
  }
  return {
    listTitle: (hasMeanings) => t(hasMeanings ? 'list.title' : 'list.titlePlain'),
    notSureLabel: t('list.notSureLabel'),
    lettersTitle: ({ first_many }) =>
      first_many === undefined ? undefined : t('letters.title', { first_many }),
    letterLabel: (letter) => t('letters.label', { letter }),
  };
}
