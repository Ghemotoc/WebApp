/**
 * GuideSelectField: a labelled drop-down in the guide editor, with the problem the database named
 * under it (story GUIDES-4: an area or author that isn't live is "unknown").
 *
 * Who shows it: GuideBasicsFields and GuideExtrasFields. What it calls: the shared Select.
 */
import { useTranslation } from 'react-i18next';

import { FieldProblem } from '@/components/ui/FieldProblem';
import { Select, type SelectOption } from '@/components/ui/Select';

/** What the field needs. */
export interface GuideSelectFieldProps {
  id: string;
  label: string;
  options: SelectOption[];
  value: string;
  onChange: (value: string) => void;
  /** A problem word from the database ("unknown", "empty"), or null. */
  problem: string | null;
}

/**
 * Renders the drop-down and its problem line.
 *
 * @returns the field
 */
export function GuideSelectField({
  id,
  label,
  options,
  value,
  onChange,
  problem,
}: GuideSelectFieldProps) {
  const { t } = useTranslation('websiteAdmin');
  return (
    <div className="flex min-w-0 flex-col gap-1">
      <Select
        id={id}
        label={label}
        isLabelAbove
        options={options}
        value={value}
        onChange={onChange}
        isInvalid={problem !== null}
        descriptionId={problem === null ? undefined : `${id}-error`}
      />
      <FieldProblem id={`${id}-error`} isShown={problem !== null}>
        {t(`problems.${problem ?? 'invalid'}`, { defaultValue: t('problems.invalid') })}
      </FieldProblem>
    </div>
  );
}
