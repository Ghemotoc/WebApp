/**
 * NamesForm: a field for each tag, genre and mood that has no name in a language yet (story
 * S1-E18-16). Staff fill in some or every field; one button saves what is filled in.
 *
 * Who shows it: NamesByLanguage. What it calls: onSave, which stores the names. A saved name
 * leaves the list, because the list holds only what is missing; a refused one stays in its field.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { TextInput } from '@/components/ui/TextInput';
import { languageAttributes } from '@/lib/text-direction';

import type { NameToWrite, WrittenName } from '../../api/namesToWrite';

/** The longest name of a genre, and of a mood or tag, as the database checks them. */
const longestGenreName = 60;
const longestOtherName = 40;

/** The three kinds, in the order the page lists them. */
const kinds = ['genre', 'mood', 'tag'] as const;

/** What the form needs. */
interface NamesFormProps {
  languageCode: string;
  missing: NameToWrite[];
  isSaving: boolean;
  onSave: (names: WrittenName[]) => void;
}

/** One name's place among the typed ones. */
function fieldIdOf(name: NameToWrite): string {
  return `${name.kind}-${name.key}`;
}

/** What one kind's fields need. */
interface KindFieldsProps {
  kind: (typeof kinds)[number];
  languageCode: string;
  names: NameToWrite[];
  typed: Record<string, string>;
  onType: (fieldId: string, value: string) => void;
}

/**
 * The fields of one kind under its heading; nothing when no name of that kind is missing.
 *
 * @returns the group, or null
 */
function KindFields({ kind, languageCode, names, typed, onType }: KindFieldsProps) {
  const { t } = useTranslation('tagsAdmin');
  if (names.length === 0) return null;
  return (
    <fieldset className="m-0 flex min-w-0 flex-col gap-4 border-0 p-0">
      <legend className="mb-4 p-0 type-subheading text-ink-heading">
        {t(`byLanguage.kinds.${kind}`)}
      </legend>
      <div className="grid gap-4 sm:grid-cols-2">
        {names.map((name) => (
          <TextInput
            key={fieldIdOf(name)}
            id={fieldIdOf(name)}
            label={name.english}
            hint={
              name.isWaiting ? t('byLanguage.waitingHint', { name: name.romanian }) : name.romanian
            }
            {...languageAttributes(languageCode)}
            value={typed[fieldIdOf(name)] ?? ''}
            maxLength={kind === 'genre' ? longestGenreName : longestOtherName}
            onChange={(event) => onType(fieldIdOf(name), event.target.value)}
          />
        ))}
      </div>
    </fieldset>
  );
}

/**
 * Renders the form.
 *
 * @returns the fields by kind and the Save button, or nothing when no name is missing
 */
export function NamesForm({ languageCode, missing, isSaving, onSave }: NamesFormProps) {
  const { t } = useTranslation('tagsAdmin');
  const [typed, setTyped] = useState<Record<string, string>>({});
  if (missing.length === 0) return null;
  const written = missing
    .map(({ kind, key, ...rest }) => ({
      kind,
      key,
      name: (typed[fieldIdOf({ kind, key, ...rest })] ?? '').trim(),
    }))
    .filter((name) => name.name !== '');
  return (
    <form
      className="flex flex-col gap-8"
      onSubmit={(event) => {
        event.preventDefault();
        if (written.length > 0) onSave(written);
      }}
    >
      {kinds.map((kind) => (
        <KindFields
          key={kind}
          kind={kind}
          languageCode={languageCode}
          names={missing.filter((name) => name.kind === kind)}
          typed={typed}
          onType={(fieldId, value) => setTyped({ ...typed, [fieldId]: value })}
        />
      ))}
      <div>
        <Button type="submit" disabled={isSaving || written.length === 0}>
          {t('saveNames')}
        </Button>
      </div>
    </form>
  );
}
