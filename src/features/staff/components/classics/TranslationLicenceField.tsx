/**
 * TranslationLicenceField: the link of a translation's open license (story S1-E5-40). The license's
 * name comes from the link, so staff paste only the address of the license's own page.
 *
 * Who shows it: ClassicSourceFields and ClassicEditionForm, only when the rights are "Open license".
 * What it calls: onChange with the typed link. The database refuses any other address
 * (check_open_licence_details(): translation_licence_missing).
 */
import { useTranslation } from 'react-i18next';

import { TextInput } from '@/components/ui/TextInput';

/** What the field needs. */
export interface TranslationLicenceFieldProps {
  id: string;
  value: string;
  onChange: (value: string) => void;
}

/**
 * Renders the field with its hint.
 *
 * @returns the labelled link field
 */
export function TranslationLicenceField({ id, value, onChange }: TranslationLicenceFieldProps) {
  const { t } = useTranslation('staff');
  return (
    <TextInput
      id={id}
      type="url"
      label={t('classics.editions.form.licenceUrl')}
      hint={t('classics.editions.form.licenceUrlHint')}
      value={value}
      onChange={(event) => onChange(event.target.value)}
    />
  );
}
