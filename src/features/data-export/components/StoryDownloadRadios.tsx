/**
 * StoryDownloadRadios: one group of radio buttons in "Download <title>" (bundle NEWLOOK-7a, board
 * D19 and the kit's .fset): the legend in the label type, one row per choice with the radio
 * before its words, and a hairline under the group. Anything given as children (the chapter
 * drop-down under "One chapter") sits under the rows, inside the group.
 * Who uses it: StoryDownloadDialog ("What" and "Format"). What it calls: nothing.
 */
import type { ReactNode } from 'react';

/** One choice: its value and its words. */
interface RadioChoice<Value extends string> {
  value: Value;
  label: string;
}

/** What the group needs. */
interface StoryDownloadRadiosProps<Value extends string> {
  /** The radios' shared name, also the start of each row's id. */
  name: string;
  legend: string;
  options: RadioChoice<Value>[];
  value: Value;
  onChange: (value: Value) => void;
  children?: ReactNode;
}

/**
 * Renders the group.
 *
 * @returns a fieldset with its legend and rows
 */
export function StoryDownloadRadios<Value extends string>({
  name,
  legend,
  options,
  value,
  onChange,
  children,
}: StoryDownloadRadiosProps<Value>) {
  return (
    <fieldset className="m-0 flex min-w-0 flex-col gap-3 border-0 border-b border-hairline p-0 pb-4">
      <legend className="mb-3 p-0 type-label font-semibold text-ink-heading">{legend}</legend>
      {options.map((option) => (
        <label
          key={option.value}
          htmlFor={`${name}-${option.value}`}
          className="flex min-h-6 cursor-pointer items-center gap-3 type-body text-ink"
        >
          <input
            id={`${name}-${option.value}`}
            type="radio"
            name={name}
            className="size-5 shrink-0 cursor-pointer accent-ink-heading"
            checked={value === option.value}
            onChange={() => onChange(option.value)}
          />
          {option.label}
        </label>
      ))}
      {children}
    </fieldset>
  );
}
