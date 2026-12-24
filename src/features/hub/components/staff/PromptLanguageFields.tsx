/**
 * PromptLanguageFields: a prompt's words on the staff form: English, which is needed, and one
 * other language at a time, picked from a drop-down (S1-E11-104). A language left empty reads the
 * English words on the site, so none of the others is needed.
 *
 * Who shows it: PromptForm. What it calls: the onChange it is given.
 */
import { useState } from 'react';

import { Select } from '@/components/ui/Select';
import { Textarea } from '@/components/ui/Textarea';
import { languageOwnName } from '@/lib/language-names';
import {
  interfaceLanguageOf,
  interfaceLanguages,
  type InterfaceLanguage,
} from '@/schemas/interfaceLanguages';

import { promptLimit, type PromptWords } from '../../api/hubPrompts';
import { useHubTranslation } from '../../registerHubTranslations';

/** What the fields need. */
interface PromptLanguageFieldsProps {
  /** The start of each field's id, one per open form. */
  idPrefix: string;
  words: PromptWords;
  onChange: (words: PromptWords) => void;
}

/** The languages that can stand beside English, in the site's own order. */
const languagesBesideEnglish = interfaceLanguages.filter((language) => language !== 'en');

/**
 * Renders the English field, the drop-down and the field of the picked language.
 *
 * @returns the fields
 */
export function PromptLanguageFields({ idPrefix, words, onChange }: PromptLanguageFieldsProps) {
  const { t } = useHubTranslation();
  const [language, setLanguage] = useState<InterfaceLanguage>('ro');
  const missing = languagesBesideEnglish.filter((each) => (words[each] ?? '').trim() === '');
  return (
    <>
      <Textarea
        id={`${idPrefix}-en`}
        label={t('hubStaff.prompts.enLabel')}
        lang="en"
        rows={3}
        maxLength={promptLimit}
        value={words.en ?? ''}
        onChange={(event) => onChange({ ...words, en: event.target.value })}
      />
      <div className="flex flex-col items-start gap-2">
        <Select
          id={`${idPrefix}-language`}
          label={t('hubStaff.prompts.languageLabel')}
          isLabelAbove
          value={language}
          descriptionId={`${idPrefix}-language-hint`}
          options={languagesBesideEnglish.map((each) => ({
            value: each,
            label: languageOwnName(each),
            lang: each,
          }))}
          onChange={(value) => setLanguage(interfaceLanguageOf(value))}
        />
        <p id={`${idPrefix}-language-hint`} className="m-0 type-meta text-ink-muted">
          {missing.length === 0
            ? t('hubStaff.prompts.languagesComplete')
            : t('hubStaff.prompts.languagesMissing', {
                languages: missing.map(languageOwnName).join(', '),
              })}
        </p>
      </div>
      <Textarea
        id={`${idPrefix}-words`}
        label={t('hubStaff.prompts.wordsLabel', { language: languageOwnName(language) })}
        lang={language}
        rows={3}
        maxLength={promptLimit}
        value={words[language] ?? ''}
        onChange={(event) => onChange({ ...words, [language]: event.target.value })}
      />
    </>
  );
}
