/**
 * PageSearchWordsForm: one page's search title and description in one language, with Save, on
 * Staff › Website › Search and sharing (bundle SEO-META-1; Robert, 15 Dec 2026).
 *
 * The title is written exactly as search results show it; "{{productName}}" puts in the site's
 * name. The counters show the length that reads best (title 50 to 60 characters, description 150
 * to 160), as a guide: anything up to the database's limit saves. Empty fields keep the page's
 * automatic words, so clearing both and saving takes the page back to them.
 * Who shows it: PageSearchWordsRow, once per language. What it calls: CountedField and onSave.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { languageNameIn } from '@/lib/language-names';

import {
  pageSearchWordAims,
  pageSearchWordLimits,
  type PageSearchWordsChange,
} from '../../api/staff/pageSearchWords';

import { CountedField } from './CountedField';

/** What the form needs. */
interface PageSearchWordsFormProps {
  path: string;
  language: string;
  /** The saved words, or empty strings when there are none. */
  savedTitle: string;
  savedDescription: string;
  isBusy: boolean;
  onSave: (change: PageSearchWordsChange) => void;
}

/**
 * Renders the form.
 *
 * @returns a fieldset with the two counted fields and Save
 */
export function PageSearchWordsForm({
  path,
  language,
  savedTitle,
  savedDescription,
  isBusy,
  onSave,
}: PageSearchWordsFormProps) {
  const { t, i18n } = useTranslation('websiteAdmin');
  const [title, setTitle] = useState(savedTitle);
  const [description, setDescription] = useState(savedDescription);
  // Ids from the address and language, so two forms on the screen never share one.
  const idStart = `page-search-${path.replace(/[^a-z0-9]+/g, '-')}-${language}`;
  const isUnchanged = title === savedTitle && description === savedDescription;
  return (
    <fieldset className="m-0 flex min-w-0 flex-col gap-3 border-0 p-0">
      <legend className="mb-2 type-label font-bold text-ink-heading">
        {languageNameIn(language, i18n.language)}
      </legend>
      <CountedField
        id={`${idStart}-title`}
        label={t('pageSearch.titleLabel')}
        hint={t('pageSearch.titleHint')}
        value={title}
        lang={language}
        limit={pageSearchWordLimits.title}
        aim={pageSearchWordAims.title}
        onChange={setTitle}
      />
      <CountedField
        id={`${idStart}-description`}
        label={t('pageSearch.descriptionLabel')}
        hint={t('pageSearch.descriptionHint')}
        value={description}
        lang={language}
        limit={pageSearchWordLimits.description}
        aim={pageSearchWordAims.description}
        isMultiline
        rows={3}
        onChange={setDescription}
      />
      <div className="flex flex-wrap items-center gap-3">
        {/* Save waits only for a change: there is nothing to save before one (design books item 9). */}
        <Button
          type="button"
          variant="primary"
          isLoading={isBusy}
          disabled={isBusy || isUnchanged}
          onClick={() => onSave({ path, language, title, description })}
        >
          {t('pageSearch.save', { language: languageNameIn(language, i18n.language) })}
        </Button>
      </div>
    </fieldset>
  );
}
