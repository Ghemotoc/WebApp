/**
 * TextKeyEditor: one interface text key, its languages side by side (story S1-E11-18 criteria 2
 * and 11). Legal wording gets the reminder that it must match the legal documents.
 * Who shows it: InterfaceTextTab and EmailTemplatesTab.
 * Beside the two languages every text exists in, staff can pick one more, to correct or finish its
 * translation (S1-E18-01).
 * What it calls: useInterfaceTextEditor(key), then one LocaleTextPanel per language.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import { Select } from '@/components/ui/Select';
import { romaniaDateOf } from '@/features/website/lib/versionState';
import { interfaceLanguages, writtenLanguages } from '@/schemas/interfaceLanguages';

import { useInterfaceTextEditor } from '../hooks/useInterfaceTextEditor';
import { isLegalWording, type CatalogueEntry } from '../lib/localeCatalogue';
import { sortLocaleVersions } from '../lib/textVersionState';

import { LocaleTextPanel } from './LocaleTextPanel';

/** The languages edited one at a time beside Romanian and English (S1-E18-01). */
const otherLocales = interfaceLanguages.filter(
  (code) => !(writtenLanguages as readonly string[]).includes(code),
);

/**
 * The drop-down for a third language.
 *
 * @returns the drop-down; "None" first
 */
function OtherLanguagePicker(props: { value: string; onChange: (locale: string) => void }) {
  const { t } = useTranslation('websiteAdmin');
  return (
    <Select
      id="text-other-language"
      label={t('interfaceText.otherLanguage')}
      isLabelVisible
      placement="form"
      value={props.value}
      onChange={props.onChange}
      options={[
        { value: '', label: t('interfaceText.noOtherLanguage') },
        ...otherLocales.map((code) => ({ value: code, label: t(`languages.${code}`), lang: code })),
      ]}
    />
  );
}

/**
 * Renders the editor for one key.
 *
 * @returns the editor
 */
export function TextKeyEditor({ entry }: { entry: CatalogueEntry }) {
  const { t } = useTranslation('websiteAdmin');
  const state = useInterfaceTextEditor(entry.textKey);
  const today = romaniaDateOf(new Date());
  const [otherLocale, setOtherLocale] = useState('');
  // Romanian and English side by side, Romanian first (decided 17 Oct 2026, 11:48), then the third.
  const editedLocales: string[] = [...writtenLanguages, otherLocale].filter((code) => code !== '');
  // Emails go out in Romanian and English only, until S1-E18-03 translates them.
  const hasOtherLanguages = entry.namespace !== 'email';
  if (state.isLoading) return <p className="m-0 text-ink-muted">{t('loading')}</p>;
  return (
    <div className="flex flex-col gap-4">
      <h2 className="m-0 font-mono type-body break-all text-ink-heading">{entry.textKey}</h2>
      {isLegalWording(entry) && <Notice tone="warning">{t('legal.reminder')}</Notice>}
      {hasOtherLanguages && <OtherLanguagePicker value={otherLocale} onChange={setOtherLocale} />}
      <div className="grid gap-6 lg:grid-cols-2">
        {editedLocales.map((locale) => {
          const versions = sortLocaleVersions(state.versions, locale, today);
          return (
            <LocaleTextPanel
              // A new version from the server starts the panel afresh.
              key={`${locale}-${versions.draft?.updatedAt ?? ''}-${versions.live?.id ?? ''}`}
              textKey={entry.textKey}
              locale={locale}
              // A text that isn't translated yet starts from the English one, which readers see.
              fileText={entry.fileTexts[locale] ?? entry.fileTexts.en ?? ''}
              versions={versions}
              today={today}
              state={state}
            />
          );
        })}
      </div>
    </div>
  );
}
