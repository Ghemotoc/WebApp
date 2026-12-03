/**
 * SavedViewNameForm: the small form that names a saved view, for "Save view" and "Rename"
 * (story S1-E11-54, STAFF-6).
 *
 * It is not a dialog: it opens in place under the view tabs, the focus moves to its field, and
 * Save with an empty name says what is missing beside the field instead of greying out the
 * button (design books item 9). Escape or Cancel closes it.
 * Who shows it: SavedViewTabs. What it calls: nothing but the props.
 */
import { useEffect, useRef, useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { TextInput } from '@/components/ui/TextInput';

/** The longest name a view may have (the table refuses more). */
const LONGEST_NAME = 60;

/** What the form needs. */
export interface SavedViewNameFormProps {
  /** The field's starting text: empty for a new view, the old name for Rename. */
  startName: string;
  /** The main button's words ("Save view" or "Rename"). */
  submitLabel: string;
  /** Called with the trimmed name. */
  onSubmit: (name: string) => void;
  onCancel: () => void;
}

/**
 * Renders the form.
 *
 * @returns the name field with its buttons
 */
export function SavedViewNameForm({
  startName,
  submitLabel,
  onSubmit,
  onCancel,
}: SavedViewNameFormProps) {
  const { t } = useTranslation('staff');
  const [name, setName] = useState(startName);
  const [isMissing, setIsMissing] = useState(false);
  const fieldRef = useRef<HTMLFormElement>(null);

  // Step 1: the focus goes to the field as soon as the form opens.
  useEffect(() => {
    fieldRef.current?.querySelector('input')?.focus();
  }, []);

  /** Saves the name, or says it is missing and keeps the focus in the field. */
  function handleSubmit(event: FormEvent) {
    event.preventDefault();
    const trimmed = name.trim();
    if (trimmed === '') {
      setIsMissing(true);
      fieldRef.current?.querySelector('input')?.focus();
      return;
    }
    onSubmit(trimmed);
  }

  return (
    <form ref={fieldRef} onSubmit={handleSubmit} className="flex flex-col gap-3">
      <TextInput
        id="saved-view-name"
        label={t('list.views.nameLabel')}
        value={name}
        maxLength={LONGEST_NAME}
        onChange={(event) => setName(event.target.value)}
        onKeyDown={(event) => {
          // Escape closes the form without saving.
          if (event.key === 'Escape') onCancel();
        }}
        errorMessage={isMissing ? t('list.views.nameMissing') : undefined}
      />
      <ButtonRow>
        <Button type="submit">{submitLabel}</Button>
        <Button type="button" variant="secondary" onClick={onCancel}>
          {t('list.views.cancel')}
        </Button>
      </ButtonRow>
    </form>
  );
}
