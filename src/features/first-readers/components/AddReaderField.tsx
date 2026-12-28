/**
 * AddReaderField: "Add by username" with an Add button (story S1-E3-24, board D21).
 *
 * The browser offers the people the writer may add while they type (a plain datalist). A username
 * that doesn't exist and one that can't be added get the same answer, so nobody can find out here
 * that they are blocked or how someone set their messages.
 * Who shows it: StartSharing and SharedChapter. What it calls: onAdd, which asks the database.
 */
import { useEffect, useState } from 'react';

import { Button } from '@/components/ui/Button';
import { TextInput } from '@/components/ui/TextInput';

import type { FirstReaderPerson, FirstReadersError } from '../api/firstReaders';
import { useProblemText } from '../hooks/useProblemText';
import { useFirstReadersTranslation } from '../registerFirstReadersTranslations';

/** The field's id, so the page can put the focus there when nobody was added. */
export const addReaderFieldId = 'first-reader-username';

/** What the field needs. */
export interface AddReaderFieldProps {
  suggestions: FirstReaderPerson[];
  /** Adds the person; answers why not, or null when they were added. */
  onAdd: (handle: string) => Promise<FirstReadersError | null>;
  /** Said under the field after a press on Share with nobody in the list. */
  missingMessage?: string;
  /** True when a press on "Add a person" opened the field: the focus goes straight into it. */
  isFocusedFirst?: boolean;
}

/**
 * What is typed and what became of it.
 *
 * @returns typed; type(words), which also takes the last message away; problem; isAdding; add()
 */
function useTypedReader(onAdd: AddReaderFieldProps['onAdd']) {
  const { t } = useFirstReadersTranslation();
  const problemText = useProblemText();
  const [typed, setTyped] = useState('');
  const [problem, setProblem] = useState<string | undefined>(undefined);
  const [isAdding, setAdding] = useState(false);

  /** Adds the username typed, with or without its @. */
  async function add() {
    const handle = typed.trim().replace(/^@/, '');
    if (handle === '') {
      setProblem(t('who.missing'));
      document.getElementById(addReaderFieldId)?.focus();
      return;
    }
    setAdding(true);
    const refusal = await onAdd(handle);
    setAdding(false);
    setProblem(refusal === null ? undefined : problemText(refusal));
    if (refusal === null) setTyped('');
  }

  /** Follows the field. */
  function type(words: string) {
    setProblem(undefined);
    setTyped(words);
  }

  return { typed, type, problem, isAdding, add };
}

/**
 * Renders the field.
 *
 * @returns a small form of its own, so Enter adds the person
 */
export function AddReaderField({
  suggestions,
  onAdd,
  missingMessage,
  isFocusedFirst = false,
}: AddReaderFieldProps) {
  const { t } = useFirstReadersTranslation();
  const { typed, type, problem, isAdding, add } = useTypedReader(onAdd);

  useEffect(() => {
    if (isFocusedFirst) document.getElementById(addReaderFieldId)?.focus();
  }, [isFocusedFirst]);

  return (
    <form
      noValidate
      className="flex max-w-[640px] flex-wrap items-start gap-3"
      onSubmit={(event) => {
        event.preventDefault();
        void add();
      }}
    >
      <div className="min-w-0 flex-1 basis-60">
        <TextInput
          id={addReaderFieldId}
          label={t('who.add')}
          placeholder={t('who.placeholder')}
          hint={t('who.rules')}
          list="first-reader-suggestions"
          value={typed}
          autoComplete="off"
          autoCapitalize="none"
          spellCheck={false}
          errorMessage={problem ?? missingMessage}
          onChange={(event) => type(event.target.value)}
        />
        <datalist id="first-reader-suggestions">
          {suggestions.map((person) => (
            <option key={person.handle} value={person.handle}>
              {person.displayName}
            </option>
          ))}
        </datalist>
      </div>
      {/* 28 px down: the button sits beside the field, not beside the label over it. */}
      <div className="pt-5">
        <Button type="submit" variant="secondary" disabled={isAdding} className="mt-2 h-12">
          {t('who.addButton')}
        </Button>
      </div>
    </form>
  );
}
