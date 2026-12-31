/**
 * CharacterFieldsSection: "Your character fields" on the at-a-glance page (story S1-E17-10: "when
 * I define a custom field once, then it appears on every character's sheet in that story";
 * "when I remove it, then it is hidden but the values already written are kept, and bringing it
 * back shows them again").
 *
 * The fields with Remove or Bring back, then a box and "Add field", flat under a fine line as board
 * E21 draws it (user stories bundle 6). A plain message says when a change didn't save. Who uses it: AtAGlance. What it calls: useStoryCast's addField and
 * changeField.
 */
import { useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { useWritingLanguage } from '@/lib/writing-language';

import type { CharacterField } from '../api/characters';
import { useStoryCast } from '../hooks/useStoryCast';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasFlatSection } from './AtlasFlatSection';

/** One field's row: its name, and Remove or Bring back. */
function FieldRow({ field, onToggle }: { field: CharacterField; onToggle: () => void }) {
  const { t } = useAtlasTranslation();
  return (
    <li className="flex items-center justify-between gap-3 border-t border-border py-2">
      <span className="min-w-0 type-label font-semibold break-words text-ink-heading">
        {field.name}
        {field.isHidden && (
          <span className="block type-meta font-normal">{t('fieldsSection.removedNote')}</span>
        )}
      </span>
      <Button variant="text" onClick={onToggle}>
        {field.isHidden ? t('fieldsSection.restore') : t('fieldsSection.remove')}
        <span className="sr-only"> {field.name}</span>
      </Button>
    </li>
  );
}

/**
 * The list of fields, or a line saying there are none yet.
 *
 * @param props.fields - the story's character fields
 * @param props.onToggle - called with a field to hide it or bring it back
 * @returns the list or the empty line
 */
function FieldList({
  fields,
  onToggle,
}: {
  fields: CharacterField[];
  onToggle: (field: CharacterField) => void;
}) {
  const { t } = useAtlasTranslation();
  if (fields.length === 0) {
    return <p className="m-0 type-body text-ink-muted">{t('fieldsSection.none')}</p>;
  }
  return (
    <ul className="m-0 flex list-none flex-col p-0">
      {fields.map((field) => (
        <FieldRow key={field.id} field={field} onToggle={() => onToggle(field)} />
      ))}
    </ul>
  );
}

/**
 * Renders the section.
 *
 * @param props.slug - the story's address
 * @returns the flat section with the fields and the add box
 */
export function CharacterFieldsSection({ slug }: { slug: string }) {
  // What is typed here is in the story's language (S1-E3-29).
  const writingLanguage = useWritingLanguage();
  const { t } = useAtlasTranslation();
  const { cast, addField, changeField } = useStoryCast(slug);
  const [newName, setNewName] = useState('');
  const [message, setMessage] = useState<string | null>(null);
  const fields = cast?.fields ?? [];

  /** Adds the typed field, or says why not. */
  async function add() {
    setMessage(null);
    if (newName.trim() === '') return setMessage(t('fieldsSection.nameRequired'));
    await addField(newName)
      .then(() => setNewName(''))
      .catch(() => setMessage(t('fieldsSection.failed')));
  }

  /** Removes or brings back one field. */
  function toggle(field: CharacterField) {
    setMessage(null);
    void changeField(field.id, { is_hidden: !field.isHidden }).catch(() =>
      setMessage(t('fieldsSection.failed')),
    );
  }

  return (
    <AtlasFlatSection headingId="atlas-fields-heading" heading={t('fieldsSection.heading')}>
      <p className="m-0 type-meta">{t('fieldsSection.hint')}</p>
      <FieldList fields={fields} onToggle={toggle} />
      <form
        className="flex items-center gap-3 border-t border-border pt-2"
        onSubmit={(event) => {
          event.preventDefault();
          void add();
        }}
      >
        {/* The label is for screen readers; the box shows an example until the writer types. */}
        <label htmlFor="atlas-new-field" className="sr-only">
          {t('fieldsSection.name')}
        </label>
        <input
          id="atlas-new-field"
          type="text"
          {...writingLanguage}
          maxLength={60}
          placeholder={t('fieldsSection.placeholder')}
          value={newName}
          onChange={(event) => setNewName(event.target.value)}
          className="field-box h-11 min-w-0 flex-1 px-4 font-body type-body"
        />
        <Button type="submit" variant="secondary">
          <ActionIcon name="plus" />
          {t('fieldsSection.add')}
        </Button>
      </form>
      <div aria-live="polite">{message !== null && <Notice tone="error">{message}</Notice>}</div>
    </AtlasFlatSection>
  );
}
