/**
 * NamesByLanguage: Staff › Tags › Languages, the names of tags, genres and moods that a language
 * still lacks (story S1-E18-16; Robert, 23 Dec 2026: "tags must be translated into every word,
 * into every language").
 *
 * Staff pick a language, open or closed, and see how many names are missing. They type them here,
 * or download the list, fill it in and load it. A language opens only once nothing approved lacks
 * a name in it (admin_set_language_status()).
 * Who shows it: TagsAdminPage. What it calls: useNamesLanguages(), useNamesToWrite(), NamesListFiles and NamesForm.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import { Select } from '@/components/ui/Select';
import { languageMenuName } from '@/lib/language-names';

import type { NamesLanguage, NameToWrite, SavedNames } from '../../api/namesToWrite';
import { useNamesLanguages, useNamesToWrite } from '../../hooks/useNamesToWrite';

import { NamesForm } from './NamesForm';
import { NamesListFiles } from './NamesListFiles';

/**
 * The language the page opens on: the first one still closed, because that one needs names.
 *
 * @param languages - the interface languages
 * @returns its code, or null before the list arrives
 */
function firstLanguageOf(languages: NamesLanguage[]): string | null {
  return (languages.find((language) => !language.isOpen) ?? languages[0])?.code ?? null;
}

/**
 * How many names are missing, by kind, and how many more belong to tags still waiting.
 *
 * @returns the sentence, or two
 */
function MissingCount({ missing }: { missing: NameToWrite[] }) {
  const { t } = useTranslation('tagsAdmin');
  const decided = missing.filter((name) => !name.isWaiting);
  const countOf = (kind: string) => decided.filter((name) => name.kind === kind).length;
  const waitingCount = missing.length - decided.length;
  return (
    <p className="m-0 text-ink">
      {decided.length === 0
        ? t('byLanguage.complete')
        : t('byLanguage.missing', {
            count: decided.length,
            tags: countOf('tag'),
            genres: countOf('genre'),
            moods: countOf('mood'),
          })}{' '}
      {waitingCount > 0 && t('byLanguage.waiting', { count: waitingCount })}
    </p>
  );
}

/**
 * What the last save did: the number saved, then each refused name with the reason.
 *
 * @returns the summary
 */
function SaveResult({ result }: { result: SavedNames }) {
  const { t } = useTranslation('tagsAdmin');
  return (
    <div className="flex flex-col gap-2">
      <Notice tone={result.refused.length === 0 ? 'success' : 'info'}>
        {t('byLanguage.saved', { count: result.saved })}
      </Notice>
      {result.refused.length > 0 && (
        <ul
          aria-label={t('byLanguage.refusedHeading')}
          className="m-0 flex list-none flex-col p-0 type-body text-ink"
        >
          {result.refused.map((row) => (
            <li key={`${row.kind}:${row.key}`} className="border-b border-border py-2">
              {t(`byLanguage.refused.${row.problem}`, {
                name: row.name,
                key: row.key,
                other: row.takenBy,
              })}
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}

/**
 * One language: what the last save did, how many names are missing, the list's files and the
 * fields.
 *
 * @returns the language's part of the view
 */
function LanguageNames({ languageCode }: { languageCode: string }) {
  const { t } = useTranslation('tagsAdmin');
  const names = useNamesToWrite(languageCode);
  const controls = { languageCode, missing: names.missing, isSaving: names.isSaving };
  return (
    <>
      <div aria-live="polite" className="flex flex-col gap-2">
        {names.failure !== null && <Notice tone="error">{t(`failures.${names.failure}`)}</Notice>}
        {names.result !== null && <SaveResult result={names.result} />}
        {!names.isLoading && names.failure === null && <MissingCount missing={names.missing} />}
      </div>
      {!names.isLoading && (
        <>
          <NamesListFiles {...controls} onLoad={names.save} />
          <NamesForm {...controls} onSave={names.save} />
        </>
      )}
    </>
  );
}

/**
 * Renders the view.
 *
 * @returns the language picker and the picked language's names
 */
export function NamesByLanguage() {
  const { t, i18n } = useTranslation('tagsAdmin');
  const { languages, failure } = useNamesLanguages();
  const [pickedCode, setPickedCode] = useState<string | null>(null);
  const languageCode = pickedCode ?? firstLanguageOf(languages);
  return (
    <section aria-label={t('views.languages')} className="flex max-w-[860px] flex-col gap-6">
      <p className="m-0 text-ink-muted">{t('byLanguage.intro')}</p>
      {failure !== null && <Notice tone="error">{t(`failures.${failure}`)}</Notice>}
      {languageCode !== null && (
        <>
          <Select
            id="names-language"
            label={t('byLanguage.language')}
            isLabelVisible
            value={languageCode}
            options={languages.map((language) => ({
              value: language.code,
              label: languageMenuName(language.code, i18n.language),
            }))}
            onChange={setPickedCode}
          />
          {/* A new key for each language: typed names and the last result belong to one. */}
          <LanguageNames key={languageCode} languageCode={languageCode} />
        </>
      )}
    </section>
  );
}
