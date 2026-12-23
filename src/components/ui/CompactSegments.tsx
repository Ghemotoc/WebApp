/**
 * CompactSegments: a few choices side by side in the new look's small segmented track (kit
 * `.seg`; boards B04-ReaderSettings and B18-ReaderWide, bundle NEWLOOK-5b).
 *
 * The board draws a quiet track with the control edge, 3 px inside, holding 36 px segments in
 * Inter 600 13/18; the picked segment takes the selected fill (Revolver by day, violet at night,
 * the `chip-on` tokens), so it reads by shape and fill, never by colour alone: the picked label is
 * also the checked radio a screen reader announces. Like SegmentedControl it is a radio group:
 * each segment is a real radio button, hidden, inside its label, so the arrow keys move between
 * them, Space picks, and the group's name comes from its (hidden) legend.
 * A segment may carry a small swatch (Paper's colours) or its own font class (a typeface shows in
 * its own letters, as the board draws Literata).
 * Who uses it: ReadingSettingsBar (the reader's second bar) and LandingSketchToolbar (the home
 * page's small editor). What it calls: nothing; it reports
 * the pick upwards.
 */
import type { ReactNode } from 'react';

import { cn } from '@/lib/utils';

/** One choice. */
export interface CompactSegment<Value extends string> {
  value: Value;
  label: string;
  /** Something drawn before the words, such as a paper swatch (decorative). */
  before?: ReactNode;
  /** A class for the words alone, such as the typeface they name. */
  labelClassName?: string;
}

/** What the control needs. */
export interface CompactSegmentsProps<Value extends string> {
  /** The group's name, read by screen readers; the row shows it beside the track itself. */
  legend: string;
  /** The radio buttons' shared name; unique on the page. */
  name: string;
  options: readonly CompactSegment<Value>[];
  value: Value;
  onChange: (value: Value) => void;
  /** True draws narrower segments under 600 px, so five fit one line on a phone (S1-E11-85). */
  isTightOnPhones?: boolean;
}

/** A segment: 36 px tall, 12 px corner, Inter 600 13/18; picked, the selected fill (kit .seg). */
const segmentClass = cn(
  'relative inline-flex h-9 cursor-pointer items-center gap-2 rounded-field px-3 type-meta font-semibold whitespace-nowrap text-ink-heading',
  'hover:bg-tint has-[:checked]:bg-chip-on has-[:checked]:text-chip-on-text',
  'has-[:focus-visible]:outline-2 has-[:focus-visible]:outline-offset-2 has-[:focus-visible]:outline-(--focus-ring)',
);

/**
 * Renders the control.
 *
 * @returns the fieldset with its track
 */
export function CompactSegments<Value extends string>({
  legend,
  name,
  options,
  value,
  onChange,
  isTightOnPhones = false,
}: CompactSegmentsProps<Value>) {
  return (
    <fieldset className="m-0 min-w-0 border-0 p-0">
      <legend className="sr-only">{legend}</legend>
      {/* The track: the quiet fill with the control edge, 4 px inside (kit .seg, 3 px drawn). */}
      <div
        className={cn(
          'inline-flex flex-wrap gap-1 rounded-field border border-control-border bg-field p-1',
          isTightOnPhones && 'max-[599px]:gap-0',
        )}
      >
        {options.map((option) => (
          <label
            key={option.value}
            className={cn(segmentClass, isTightOnPhones && 'max-[599px]:px-2')}
          >
            <input
              type="radio"
              name={name}
              value={option.value}
              checked={option.value === value}
              onChange={() => onChange(option.value)}
              // The radio lies over its whole segment, unseen, so a click anywhere on the segment
              // (or straight on the radio, as tests do) picks it.
              className="absolute inset-0 m-0 size-full cursor-pointer appearance-none opacity-0"
            />
            {option.before}
            <span className={option.labelClassName}>{option.label}</span>
          </label>
        ))}
      </div>
    </fieldset>
  );
}
