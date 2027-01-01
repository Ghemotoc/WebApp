/**
 * PlanTextField: a Story Atlas text box that saves by itself (Story Atlas principle: "Every change
 * saves by itself. There is no Save button to forget"; stories S1-E17-03 and S1-E17-04).
 *
 * One line, or several (`isMultiline`) that grow with the text (S1-E17-09's rule, used here for
 * the logline). The note under it says Saving, Saved, or a plain message (SaveNote).
 * Who uses it: StoryDetailsSection, LinkedProjectSection and MarketingFields. What it calls: useAutosaveField with
 * the save function it is given.
 */
import type { ReactNode } from 'react';

import { TextInput } from '@/components/ui/TextInput';
import { Textarea } from '@/components/ui/Textarea';

import { useAutosaveField } from '../hooks/useAutosaveField';

import { SaveNote } from './SaveNote';

/** What the field needs. */
export interface PlanTextFieldProps {
  id: string;
  label: string;
  /**
   * The line under the box; a function gets the text as it stands, for a live count (board E32:
   * "102 of 500 characters").
   */
  hint?: string | ((value: string) => string);
  /** Words shown in the empty box (board E32's query pitch). */
  placeholder?: string;
  /** The saved value. */
  savedValue: string;
  /** A value chosen on another page, which stands in the box until the writer leaves it. */
  suggestedValue?: string;
  /** A small link right under the box, on the line of the save note (S1-E21-10). */
  link?: ReactNode;
  /** Saves a new value; throws when it can't. */
  save: (value: string) => Promise<void>;
  /** A rule the value must follow before it is sent (the linked project's address). */
  isValid?: (value: string) => boolean;
  invalidMessage?: string;
  isMultiline?: boolean;
  maxLength?: number;
  /** 'url' for a web address, so phones offer the right keyboard. */
  type?: 'text' | 'url';
}

/**
 * Renders the field and its save note.
 *
 * @returns the label, the box and the note
 */
export function PlanTextField({
  id,
  label,
  hint,
  placeholder,
  savedValue,
  suggestedValue,
  link,
  save,
  isValid,
  invalidMessage,
  isMultiline = false,
  maxLength,
  type = 'text',
}: PlanTextFieldProps) {
  const field = useAutosaveField({ savedValue, suggestedValue, save, isValid });
  const noteId = `${id}-save`;
  // The hint as it stands now; an empty one counts as none.
  const shownHint = typeof hint === 'function' ? hint(field.value) : hint;
  const hasHint = shownHint !== undefined && shownHint !== '';
  // The box points at its hint (when there is one) and at the save note.
  const describedBy = hasHint ? `${id}-hint ${noteId}` : noteId;
  const shared = {
    id,
    label,
    hint: hasHint ? shownHint : undefined,
    placeholder,
    value: field.value,
    maxLength,
    'aria-describedby': describedBy,
    onBlur: () => void field.flush(),
  };
  return (
    <div className="flex min-w-0 flex-col gap-1">
      {isMultiline ? (
        <Textarea
          {...shared}
          rows={3}
          className="[field-sizing:content] min-h-24"
          onChange={(event) => field.change(event.target.value)}
        />
      ) : (
        <TextInput {...shared} type={type} onChange={(event) => field.change(event.target.value)} />
      )}
      <div className="flex flex-wrap items-center gap-x-4">
        {link}
        <SaveNote id={noteId} status={field.status} invalidMessage={invalidMessage} />
      </div>
    </div>
  );
}
