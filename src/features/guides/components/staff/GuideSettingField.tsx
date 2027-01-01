/**
 * GuideSettingField: a setting of a visual block that is the same in every language: a number (the
 * paragraph a block follows, the place of a mark on a picture) or a tick box (a point that stands out)
 * (story S1-E11-125).
 *
 * In a translation it is locked: the value is the English guide's.
 * Who shows it: GuidePartFields. What it calls: the shared TextInput.
 */
import { useTranslation } from 'react-i18next';

import { TextInput } from '@/components/ui/TextInput';

import { guideFieldIdOf } from '../../lib/guideForm';
import type { GuidePart } from '../../lib/guideParts';

/** What the field needs. */
interface GuideSettingFieldProps {
  part: Extract<GuidePart, { kind: 'setting' }>;
  value: unknown;
  /** The field as the database names it. */
  path: string;
  isLocked: boolean;
  problemOf: (path: string) => string | null;
  onChange: (next: unknown) => void;
}

/**
 * The number a field holds.
 *
 * @param typed - what stands in the field
 * @returns the number, or undefined for an empty field, which leaves the setting out
 */
function numberOf(typed: string): number | undefined {
  return typed === '' ? undefined : Number(typed);
}

/**
 * Renders the setting.
 *
 * @returns the number field or the tick box
 */
export function GuideSettingField(props: GuideSettingFieldProps) {
  const { part, value, path, isLocked, problemOf, onChange } = props;
  const { t } = useTranslation('guidesAdmin');
  const { t: tWebsite } = useTranslation('websiteAdmin');
  const label = t(`parts.${part.name}`);
  if (part.type === 'switch') {
    return (
      <label className="flex min-h-6 w-fit items-center gap-2 text-ink-muted">
        <input
          id={guideFieldIdOf(path)}
          type="checkbox"
          className="size-5"
          checked={value === true}
          disabled={isLocked}
          onChange={(event) => onChange(event.target.checked || undefined)}
        />
        {label}
      </label>
    );
  }
  const problem = problemOf(path);
  return (
    <div className="max-w-[320px]">
      <TextInput
        id={guideFieldIdOf(path)}
        type="number"
        min={0}
        step="any"
        label={label}
        hint={t(`partHints.${part.name}`, { defaultValue: '' }) || undefined}
        value={typeof value === 'number' ? String(value) : ''}
        disabled={isLocked}
        errorMessage={
          problem === null
            ? undefined
            : tWebsite(`problems.${problem}`, { defaultValue: tWebsite('problems.invalid') })
        }
        onChange={(event) => onChange(numberOf(event.target.value))}
      />
    </div>
  );
}
