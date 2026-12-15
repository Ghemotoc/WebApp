/**
 * PageSearchWordsRow: one public page in "Page titles and descriptions" on Staff › Website ›
 * Search and sharing (bundle SEO-META-1).
 *
 * The summary line names the page, its address and whether it shows staff's own words or the
 * automatic ones; opening it shows one form per language (English, then Romanian). The forms are
 * drawn only while the row is open, so each page is read for its automatic words only when staff
 * look at it (SEO-META-1b).
 * Who shows it: PageSearchWordsSection. What it calls: PageSearchWordsLanguage.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import type { PageSearchWordsChange, SavedPageSearchWords } from '../../api/staff/pageSearchWords';
import { catalogueNameKeyOf, pageSearchLanguages } from '../../lib/pageSearchCatalogue';

import { PageSearchWordsLanguage } from './PageSearchWordsLanguage';

/** What a row needs. */
interface PageSearchWordsRowProps {
  path: string;
  /** This page's saved words, one entry per language that has some. */
  saved: readonly SavedPageSearchWords[];
  isBusy: boolean;
  /** Opens the row at once (a page staff just added). */
  isOpen: boolean;
  onSave: (change: PageSearchWordsChange) => void;
}

/**
 * Renders the row.
 *
 * @returns a list item with a disclosure
 */
export function PageSearchWordsRow({
  path,
  saved,
  isBusy,
  isOpen,
  onSave,
}: PageSearchWordsRowProps) {
  const { t } = useTranslation('websiteAdmin');
  // Whether the row is open now: the forms (and their page reads) exist only then.
  const [isShown, setIsShown] = useState(isOpen);
  const nameKey = catalogueNameKeyOf(path);
  // The languages with staff's own words, for the summary ("Own words: EN, RO").
  const ownLanguages = saved.map((row) => row.language.toUpperCase()).join(', ');
  return (
    <li className="border-b border-border last:border-b-0">
      <details
        className="py-3"
        open={isOpen}
        onToggle={(event) => setIsShown(event.currentTarget.open)}
      >
        <summary className="flex min-h-11 cursor-pointer flex-wrap items-center gap-x-3 gap-y-1">
          {nameKey !== null && (
            <span className="font-bold text-ink-heading">{t(`pageSearch.pages.${nameKey}`)}</span>
          )}
          <span className="break-all text-ink">{path}</span>
          <span className="type-body text-ink-muted">
            {saved.length === 0
              ? t('pageSearch.automatic')
              : t('pageSearch.ownWords', { languages: ownLanguages })}
          </span>
        </summary>
        {isShown && (
          <div className="grid gap-6 pt-4 lg:grid-cols-2">
            {pageSearchLanguages.map((language) => (
              <PageSearchWordsLanguage
                key={language}
                path={path}
                language={language}
                saved={saved.find((entry) => entry.language === language)}
                isBusy={isBusy}
                onSave={onSave}
              />
            ))}
          </div>
        )}
      </details>
    </li>
  );
}
