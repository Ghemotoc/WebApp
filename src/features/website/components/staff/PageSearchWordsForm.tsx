/**
 * PageSearchWordsForm: one page's search title and description in one language, with Save, on
 * Staff › Website › Search and sharing (bundle SEO-META-1; Robert, 15 Dec 2026).
 *
 * The title is written exactly as search results show it; "{{productName}}" puts in the site's
 * name. The counters show the length that reads best (title 50 to 60 characters, description 150
 * to 160), as a guide: anything up to the database's limit saves. Empty fields keep the page's
 * automatic words, so clearing both and saving takes the page back to them.
 * A field with no saved words opens with the page's automatic words (SEO-META-1b; Robert, 15 Dec
 * 2026), and Save stores only a field staff actually changed (wordsToStore).
 * Who shows it: PageSearchWordsLanguage. What it calls: CountedField, PageSearchSaveButton, onSave.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { languageNameIn } from '@/lib/language-names';

import {
  pageSearchWordAims,
  pageSearchWordLimits,
  type PageSearchWordsChange,
} from '../../api/staff/pageSearchWords';
import {
  opensWithAutomatic,
  startingText,
  wordsToStore,
  type PageSearchFieldWords,
} from '../../lib/pageSearchCatalogue';

import { CountedField } from './CountedField';
import { PageSearchSaveButton } from './PageSearchSaveButton';

/** What the form needs. */
interface PageSearchWordsFormProps {
  path: string;
  language: string;
  /** The title's saved and automatic words. */
  titleWords: PageSearchFieldWords;
  /** The description's saved and automatic words. */
  descriptionWords: PageSearchFieldWords;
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
  titleWords,
  descriptionWords,
  isBusy,
  onSave,
}: PageSearchWordsFormProps) {
  const { t, i18n } = useTranslation('websiteAdmin');
  // Step 1: each field opens with staff's saved words, else with the page's automatic words.
  const [title, setTitle] = useState(() => startingText(titleWords));
  const [description, setDescription] = useState(() => startingText(descriptionWords));
  // Step 2: ids from the address and language, so two forms on the screen never share one.
  const idStart = `page-search-${path.replace(/[^a-z0-9]+/g, '-')}-${language}`;
  const isUnchanged =
    title === startingText(titleWords) && description === startingText(descriptionWords);
  const languageName = languageNameIn(language, i18n.language);
  // Step 3: Save sends an untouched automatic text empty, so the page keeps following it.
  const save = () =>
    onSave({
      path,
      language,
      title: wordsToStore(title, titleWords),
      description: wordsToStore(description, descriptionWords),
    });
  return (
    <fieldset className="m-0 flex min-w-0 flex-col gap-3 border-0 p-0">
      <legend className="mb-2 type-label font-bold text-ink-heading">{languageName}</legend>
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
      {(opensWithAutomatic(titleWords) || opensWithAutomatic(descriptionWords)) && (
        <p className="m-0 type-meta text-ink-muted">{t('pageSearch.prefilled')}</p>
      )}
      <PageSearchSaveButton
        languageName={languageName}
        isBusy={isBusy}
        isUnchanged={isUnchanged}
        onSave={save}
      />
    </fieldset>
  );
}
