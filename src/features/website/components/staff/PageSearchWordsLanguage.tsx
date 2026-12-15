/**
 * PageSearchWordsLanguage: one page's words in one language on Staff › Website › Search and
 * sharing: reads the page's automatic words, then shows the form opened with them (bundle
 * SEO-META-1b; Robert, 15 Dec 2026: the fields should be prefilled).
 *
 * Who shows it: PageSearchWordsRow, once per language while the row is open.
 * What it calls: useAutomaticPageSearchWords, then PageSearchWordsForm.
 */
import type { PageSearchWordsChange, SavedPageSearchWords } from '../../api/staff/pageSearchWords';
import { useAutomaticPageSearchWords } from '../../hooks/useAutomaticPageSearchWords';

import { PageSearchWordsForm } from './PageSearchWordsForm';

/** What it needs. */
interface PageSearchWordsLanguageProps {
  path: string;
  language: string;
  /** Staff's saved words in this language, if any. */
  saved: SavedPageSearchWords | undefined;
  isBusy: boolean;
  onSave: (change: PageSearchWordsChange) => void;
}

/**
 * Renders the form once the automatic words are read (or known to be missing).
 *
 * @returns the form, or nothing for the moment it takes to read the page
 */
export function PageSearchWordsLanguage({
  path,
  language,
  saved,
  isBusy,
  onSave,
}: PageSearchWordsLanguageProps) {
  const automatic = useAutomaticPageSearchWords(path, language);
  // Wait for the read, so a field never changes under someone already typing in it.
  if (automatic.isPending) return null;
  const titleWords = { saved: saved?.title ?? '', automatic: automatic.data?.title ?? '' };
  const descriptionWords = {
    saved: saved?.description ?? '',
    automatic: automatic.data?.description ?? '',
  };
  return (
    <PageSearchWordsForm
      // A new key after a save, so the form starts from what was saved.
      key={`${titleWords.saved}:${descriptionWords.saved}`}
      path={path}
      language={language}
      titleWords={titleWords}
      descriptionWords={descriptionWords}
      isBusy={isBusy}
      onSave={onSave}
    />
  );
}
