/**
 * PlanSegmentField: a Story Atlas choice drawn as segments that saves as soon as the writer picks
 * (NEWLOOK-8a; board E21 draws the story's rating this way, the kit's .seg).
 *
 * The shared SegmentedControl (radio buttons in a fieldset, so screen readers say the group and
 * the pick), and the save note under it. A pick is saved at once: there is nothing to type.
 * Who uses it: StoryDetailsSection (Rating). What it calls: useAutosaveField with the save it is
 * given.
 */
import { SegmentedControl, type SegmentedOption } from '@/components/ui/SegmentedControl';

import { useAutosaveField } from '../hooks/useAutosaveField';

import { SaveNote } from './SaveNote';

/** What the field needs. */
export interface PlanSegmentFieldProps {
  id: string;
  label: string;
  options: readonly SegmentedOption<string>[];
  savedValue: string;
  /** Saves the picked value; throws when it can't. */
  save: (value: string) => Promise<void>;
  /** False hides the label (screen readers still read it), for a group beside its field. */
  isLabelVisible?: boolean;
}

/**
 * Renders the segments and their save note.
 *
 * @returns the labelled group, saving on every pick
 */
export function PlanSegmentField({
  id,
  label,
  options,
  savedValue,
  save,
  isLabelVisible = true,
}: PlanSegmentFieldProps) {
  const field = useAutosaveField({ savedValue, save });

  /** Takes the pick and saves it straight away. */
  function pick(value: string) {
    field.change(value);
    void field.flush();
  }

  return (
    <div className="flex min-w-0 flex-col gap-1">
      <SegmentedControl
        legend={label}
        isLegendVisible={isLabelVisible}
        name={id}
        options={options}
        value={field.value}
        onChange={pick}
      />
      <SaveNote id={`${id}-save`} status={field.status} />
    </div>
  );
}
