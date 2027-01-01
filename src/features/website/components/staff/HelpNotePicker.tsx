/**
 * HelpNotePicker: the three help pages in the yellow note beside the search on Help (S1-E20-04).
 * Staff choose them by hand, from what people ask; nothing about a reader is counted. The choice
 * counts for every language. Three empty fields hide the note.
 * Who shows it: HelpEditor, above the lists, with a key that starts it again after a save.
 * What it calls: Select, useHelpPlaces' setNote() and HelpPlacesFeedback.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Select } from '@/components/ui/Select';

import type { HelpPlacesState } from '../../hooks/useHelpPlaces';

import { HelpPlacesFeedback } from './HelpPlacesFeedback';

/** What the picker needs. */
interface HelpNotePickerProps {
  places: HelpPlacesState;
  /** The live help pages to choose from. */
  pages: { key: string; title: string }[];
}

/**
 * Says whether the note can be saved: three different pages, or none.
 *
 * @param chosen - the three fields, '' for an empty one
 * @returns true when the choice is complete
 */
function isCompleteNote(chosen: readonly string[]): boolean {
  const filled = chosen.filter((key) => key !== '');
  return filled.length === 0 || (filled.length === 3 && new Set(filled).size === 3);
}

/**
 * Renders the three drop-downs and the button.
 *
 * @returns the section
 */
export function HelpNotePicker({ places, pages }: HelpNotePickerProps) {
  const { t } = useTranslation('websiteAdmin');
  const [chosen, setChosen] = useState([0, 1, 2].map((index) => places.note[index] ?? ''));
  const isComplete = isCompleteNote(chosen);
  const options = [
    { value: '', label: t('help.places.note.choose') },
    ...pages.map(({ key, title }) => ({ value: key, label: title })),
  ];
  return (
    <section className="flex flex-col gap-3" aria-labelledby="help-note-heading">
      <h2 id="help-note-heading" className="m-0 type-heading text-ink-heading">
        {t('help.places.note.heading')}
      </h2>
      <p className="m-0 type-body text-ink-muted">{t('help.places.note.line')}</p>
      <div className="flex flex-wrap items-end gap-3">
        {[0, 1, 2].map((index) => (
          <Select
            key={index}
            id={`help-note-${index + 1}`}
            label={t('help.places.note.place', { number: index + 1 })}
            isLabelVisible
            isLabelAbove
            value={chosen[index] ?? ''}
            options={options}
            onChange={(key) => setChosen(chosen.map((old, place) => (place === index ? key : old)))}
          />
        ))}
        <Button
          variant="secondary"
          disabled={places.isSaving || !isComplete}
          onClick={() => void places.setNote(chosen.filter((key) => key !== ''))}
        >
          {t('help.places.note.save')}
        </Button>
      </div>
      {!isComplete && <p className="m-0 type-body">{t('help.places.note.incomplete')}</p>}
      <HelpPlacesFeedback places={places} kind="note" />
    </section>
  );
}
