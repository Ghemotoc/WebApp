/**
 * PromptLanguageFields: a prompt's words and its short name (the tag its stories carry,
 * S1-E11-105) on the staff form: English, which is needed, and one
 * other language at a time, picked from a drop-down (S1-E11-104). A language left empty reads the
 * English words on the site, so none of the others is needed.
 *
 * Who shows it: PromptForm. What it calls: the onChange it is given.
 */
import { useState } from 'react';

import { Select } from '@/components/ui/Select';
import { TextInput } from '@/components/ui/TextInput';
import { Textarea } from '@/components/ui/Textarea';
import { languageOwnName } from '@/lib/language-names';
import {
  interfaceLanguageOf,
  interfaceLanguages,
  type InterfaceLanguage,
} from '@/schemas/interfaceLanguages';

import { promptLimit, promptTagLimit, type PromptDraft } from '../../api/hubPrompts';
import { useHubTranslation } from '../../registerHubTranslations';

/** What the fields need. */
interface PromptLanguageFieldsProps {
  /** The start of each field's id, one per open form. */
  idPrefix: string;
  draft: PromptDraft;
  onChange: (draft: PromptDraft) => void;
}

/** The languages that can stand beside English, in the site's own order. */
const languagesBesideEnglish = interfaceLanguages.filter((language) => language !== 'en');

/**
 * The words and the short name in one language.
 *
 * @param props.ids - the ids of the two fields
 * @param props.labels - their labels, and the hint under the short name when there is one
 * @returns the two fields
 */
function OneLanguageFields(props: {
  ids: { words: string; tagName: string };
  labels: { words: string; tagName: string; tagNameHint?: string };
  language: InterfaceLanguage;
  draft: PromptDraft;
  onChange: (draft: PromptDraft) => void;
}) {
  const { ids, labels, language, draft, onChange } = props;
  const { words, tagNames } = draft;
  return (
    <>
      <Textarea
        id={ids.words}
        label={labels.words}
        lang={language}
        rows={3}
        maxLength={promptLimit}
        value={words[language] ?? ''}
        onChange={(event) =>
          onChange({ ...draft, words: { ...words, [language]: event.target.value } })
        }
      />
      <TextInput
        id={ids.tagName}
        label={labels.tagName}
        hint={labels.tagNameHint}
        lang={language}
        maxLength={promptTagLimit}
        value={tagNames[language] ?? ''}
        onChange={(event) =>
          onChange({ ...draft, tagNames: { ...tagNames, [language]: event.target.value } })
        }
      />
    </>
  );
}

/**
 * Renders the English fields, the drop-down and the fields of the picked language.
 *
 * @returns the fields
 */
export function PromptLanguageFields({ idPrefix, draft, onChange }: PromptLanguageFieldsProps) {
  const { t } = useHubTranslation();
  const [language, setLanguage] = useState<InterfaceLanguage>('ro');
  const missing = languagesBesideEnglish.filter((each) => (draft.words[each] ?? '').trim() === '');
  return (
    <>
      <OneLanguageFields
        ids={{ words: `${idPrefix}-en`, tagName: `${idPrefix}-tag-en` }}
        labels={{
          words: t('hubStaff.prompts.enLabel'),
          tagName: t('hubStaff.prompts.tagEnLabel'),
          tagNameHint: t('hubStaff.prompts.tagHint'),
        }}
        language="en"
        draft={draft}
        onChange={onChange}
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
      <OneLanguageFields
        ids={{ words: `${idPrefix}-words`, tagName: `${idPrefix}-tag` }}
        labels={{
          words: t('hubStaff.prompts.wordsLabel', { language: languageOwnName(language) }),
          tagName: t('hubStaff.prompts.tagLabel', { language: languageOwnName(language) }),
        }}
        language={language}
        draft={draft}
        onChange={onChange}
      />
    </>
  );
}
