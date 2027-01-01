/**
 * HelpGroupField: the choice of one of the six groups for a help page (S1-E20-04). The group counts
 * for every language, so it is saved at once and isn't part of a draft; a new page gets its group
 * when it is saved for the first time.
 * Who shows it: HelpPageForm. What it calls: Select and HelpPlacesFeedback.
 */
import { useTranslation } from 'react-i18next';

import { Select } from '@/components/ui/Select';
import type { HelpGroupKey } from '@/schemas/websiteContent';

import type { HelpPlacesState } from '../../hooks/useHelpPlaces';

import { HelpPlacesFeedback } from './HelpPlacesFeedback';

/** What the field needs. */
interface HelpGroupFieldProps {
  places: HelpPlacesState;
  /** The language being written; the group's name in it goes into the page. */
  language: string;
  isNewPage: boolean;
  chosen: HelpGroupKey | null;
  /** Called with the group and its name in the language being written. */
  onChoose: (group: HelpGroupKey, name: string) => void;
}

/**
 * Renders the drop-down with its hint.
 *
 * @returns the field
 */
export function HelpGroupField({
  places,
  language,
  isNewPage,
  chosen,
  onChoose,
}: HelpGroupFieldProps) {
  const { t, i18n } = useTranslation('websiteAdmin');
  /** Finds the chosen group and passes its name on; "Choose a group" changes nothing. */
  function choose(key: string) {
    const group = places.groups.find((known) => known.key === key);
    if (group !== undefined) onChoose(group.key, group.names[language] ?? group.names.en ?? '');
  }
  return (
    <div className="flex flex-col gap-2">
      <Select
        id="help-group"
        label={t('help.fields.section')}
        isLabelVisible
        isLabelAbove
        value={chosen ?? ''}
        descriptionId="help-group-hint"
        options={[
          { value: '', label: t('help.places.group.choose'), isDisabled: true },
          // Staff read the names in the language of the staff pages.
          ...places.groups.map(({ key, names }) => ({
            value: key,
            label: names[i18n.language] ?? names.en ?? key,
          })),
        ]}
        onChange={choose}
      />
      <p id="help-group-hint" className="m-0 type-meta">
        {t(isNewPage ? 'help.places.group.hintNew' : 'help.places.group.hint')}
      </p>
      <HelpPlacesFeedback places={places} kind="group" />
    </div>
  );
}
