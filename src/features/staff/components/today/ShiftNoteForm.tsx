/**
 * ShiftNoteForm: the "Shift note" box on Today, where the person on call leaves up to 1,000
 * characters for the next one, or fixes their own note within the hour (story S1-E11-50
 * criteria 1 and 4).
 *
 * The hint under the field says never to name the reporter of a safeguarding case. The button
 * stays pressable: pressed with the field empty it says so beside the field and puts the focus
 * there (design books item 9, useMissingField).
 * Who shows it: ShiftNoteBox. What it calls: the save it is given (useShiftNote).
 */
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { Textarea } from '@/components/ui/Textarea';
import { useMissingField } from '@/lib/forms/useMissingField';

import { shiftNoteMaximumLength, type ShiftNoteFailure } from '../../api/shiftNotes';

/** What the form needs. */
interface ShiftNoteFormProps {
  /** The text it starts with: empty for a new note, the note for an edit. */
  initialBody: string;
  /** True while editing an existing note. */
  isEditing: boolean;
  isSaving: boolean;
  failure: ShiftNoteFailure | null;
  /** Saves the text; resolves once it is saved. */
  onSave: (body: string) => Promise<void>;
  /** Closes an edit without saving; left out for a new note. */
  onCancel?: () => void;
}

/**
 * Renders the form.
 *
 * @returns the shift note form
 */
export function ShiftNoteForm(props: ShiftNoteFormProps) {
  const { t } = useTranslation('staff');
  const [body, setBody] = useState(props.initialBody);
  const fieldId = 'shift-note-body';
  const missing = useMissingField(body.trim() === '', fieldId);

  /** Step 1: send the note; a refusal shows below and the text stays. */
  async function send(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    try {
      await props.onSave(body);
      if (!props.isEditing) setBody('');
    } catch {
      // Shown from the failure below.
    }
  }

  return (
    <form
      noValidate
      aria-label={t('shiftNote.heading')}
      onSubmit={missing.submitWhenReady((event) => void send(event))}
      className="flex flex-col gap-4"
    >
      {/* Step 2: the field, its counter limit and the safeguarding hint. */}
      <Textarea
        id={fieldId}
        label={t('shiftNote.label')}
        hint={t('shiftNote.hint')}
        rows={4}
        maxLength={shiftNoteMaximumLength}
        value={body}
        errorMessage={missing.isShown ? t('shiftNote.missing') : undefined}
        onChange={(event) => setBody(event.target.value)}
      />
      <p className="m-0 type-meta text-ink-muted">
        {t('shiftNote.counter', { count: body.length, limit: shiftNoteMaximumLength })}
      </p>
      {props.failure !== null && (
        <Notice tone="error">{t(`shiftNote.failures.${props.failure}`)}</Notice>
      )}
      <ButtonRow>
        <Button type="submit" disabled={props.isSaving}>
          {props.isEditing ? t('shiftNote.saveEdit') : t('shiftNote.save')}
        </Button>
        {props.onCancel !== undefined && (
          <Button variant="secondary" onClick={props.onCancel}>
            {t('shiftNote.cancel')}
          </Button>
        )}
      </ButtonRow>
    </form>
  );
}
