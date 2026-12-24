/**
 * EditedLanguagePicker: "Language beside English" in the landing page editor: which language the
 * fields show next to the English ones, and how many of the page's texts it still misses (story
 * S1-E18-21).
 *
 * Picking a language changes nothing in the page: it joins the page with its first text.
 * Who shows it: LandingEditorForm. What it calls: countMissingTexts() and Select.
 */
import { Select } from '@/components/ui/Select';
import { languageOwnName } from '@/lib/language-names';
import { interfaceLanguageOf, interfaceLanguages } from '@/schemas/interfaceLanguages';
import type { LandingContent, LandingLanguage } from '@/schemas/landingPages';

import { countMissingTexts } from '../../lib/editedLanguages';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

/** What the picker needs. */
interface EditedLanguagePickerProps {
  content: LandingContent;
  language: LandingLanguage;
  onChange: (language: LandingLanguage) => void;
}

/** The languages that can stand beside English, in the site's own order. */
const languagesBesideEnglish = interfaceLanguages.filter((language) => language !== 'en');

/** The field's id; its hint's id is built from it. */
const fieldId = 'landing-editor-language';

/**
 * Renders the picker.
 *
 * @returns the drop-down with its hint and the count
 */
export function EditedLanguagePicker({ content, language, onChange }: EditedLanguagePickerProps) {
  const { t } = useLandingPageTranslation();
  const missing = countMissingTexts(content, language);
  const name = languageOwnName(language);
  return (
    <div className="flex flex-col items-start gap-2">
      <Select
        id={fieldId}
        label={t('editor.language.label')}
        isLabelAbove
        value={language}
        descriptionId={`${fieldId}-hint`}
        options={languagesBesideEnglish.map((each) => ({
          value: each,
          label: languageOwnName(each),
          lang: each,
        }))}
        onChange={(value) => onChange(interfaceLanguageOf(value))}
      />
      <p id={`${fieldId}-hint`} className="m-0 type-meta text-ink-muted">
        {t('editor.language.hint')}
      </p>
      <p className="m-0 type-body text-ink">
        {missing === 0
          ? t('editor.language.complete', { language: name })
          : t('editor.language.missing', { count: missing, language: name })}
      </p>
    </div>
  );
}
