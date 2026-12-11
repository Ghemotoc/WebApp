/**
 * SegmentedControl: a few choices side by side on a white track with the control edge, the picked
 * one filled Revolver (violet at night) with white words, the fill sliding to it (bundle G3
 * COMPONENTS; handoff "Segmented control": nav, genre bars, font picker, view switches, rating
 * picker; motion 280 ms ease-out; drawn as the new look's kit .seg since NEWLOOK-8b).
 *
 * It is a radio group (handoff accessibility rules): each segment is a real radio button, hidden,
 * inside a visible label, so arrow keys move between segments, Space picks, and a screen reader
 * hears the group's name and "2 of 3". The picked segment sits on a filled box, so the choice
 * shows by shape, not colour alone (WCAG 1.4.1). Every segment is 36 px tall in Inter 600 13/18,
 * like a chip (boards E25 and E28).
 * On a narrow screen the segments share the width in equal columns and may wrap their words; the
 * bubble follows the picked segment wherever it is. Reduce motion makes the slide instant
 * (index.css). The bubble is measured from the picked label, again whenever the control resizes.
 * Who uses it: Settings › Appearance (Mode) and, from later bundles, the other places the
 * handoff lists. What it calls: nothing; it reports the pick upwards.
 */
import { useLayoutEffect, useRef, useState, type CSSProperties } from 'react';

import { cn } from '@/lib/utils';
import { languageAttributes } from '@/lib/text-direction';

/** One choice. */
export interface SegmentedOption<Value extends string> {
  value: Value;
  label: string;
  /** The label's own language, when it differs from the page's ("Română" on an English page), so
   * screen readers say it right (WCAG 3.1.2). */
  lang?: string;
}

/** What the control needs. */
export interface SegmentedControlProps<Value extends string> {
  /** The group's name, read by screen readers, and shown above unless isLegendVisible is false. */
  legend: string;
  isLegendVisible?: boolean;
  /** The radio buttons' shared name; unique on the page. */
  name: string;
  options: readonly SegmentedOption<Value>[];
  value: Value;
  onChange: (value: Value) => void;
  /** Equal columns at every width; otherwise equal columns on a phone and natural widths from
   * 640 px. */
  isFullWidth?: boolean;
  /** A fixed number of columns at every width, the track only as wide as its segments: four
   * choices as two lines of two, as Reading settings draws Paper and Typeface (board
   * B04-ReaderSettings, BOOKS B04). Left out, every choice gets its own column. */
  columns?: number;
}

/** Where the bubble sits inside the track, in pixels. */
type BubbleBox = Pick<CSSProperties, 'left' | 'top' | 'width' | 'height'>;

/**
 * Measures the picked segment so the bubble can sit under it, now and whenever the track
 * resizes (a narrow screen, a longer translation).
 *
 * @returns a ref for the track and the bubble's box (null until measured)
 */
function useBubbleBox(pickedIndex: number) {
  const trackRef = useRef<HTMLDivElement>(null);
  const [box, setBox] = useState<BubbleBox | null>(null);

  useLayoutEffect(() => {
    const track = trackRef.current;
    if (track === null) return undefined;
    // Step 1: read the picked label's place inside the track.
    const measure = () => {
      const picked = track.querySelectorAll<HTMLElement>('[data-segment]')[pickedIndex];
      if (picked === undefined) return;
      setBox({
        left: picked.offsetLeft,
        top: picked.offsetTop,
        width: picked.offsetWidth,
        height: picked.offsetHeight,
      });
    };
    measure();
    // Step 2: measure again when the track changes size (browsers without ResizeObserver skip it).
    if (typeof ResizeObserver === 'undefined') return undefined;
    const observer = new ResizeObserver(measure);
    observer.observe(track);
    return () => observer.disconnect();
  }, [pickedIndex]);

  return { trackRef, box };
}

/** The white bubble behind the picked option: a 12 px rounded rectangle (NEWLOOK-1a). */
const bubbleClass = 'segmented-bubble absolute rounded-field';

/**
 * How the track lays out its segments.
 *
 * @param isFullWidth - equal columns filling the width at every size
 * @param hasFixedColumns - a set number of columns, the track as wide as its segments
 * @returns the layout classes
 */
function trackLayoutClass(isFullWidth: boolean, hasFixedColumns: boolean): string {
  if (hasFixedColumns) return 'inline-grid self-start';
  if (isFullWidth) return 'grid';
  return 'grid sm:inline-flex sm:self-start';
}

/**
 * The track's columns: equal widths, as many as asked for (all options on one line by default).
 *
 * @param count - how many columns
 * @returns the inline style
 */
function gridColumnsStyle(count: number) {
  return { gridTemplateColumns: `repeat(${count}, minmax(0, 1fr))` };
}

/**
 * Renders the control.
 *
 * @returns the fieldset
 */
export function SegmentedControl<Value extends string>({
  legend,
  isLegendVisible = true,
  name,
  options,
  value,
  onChange,
  isFullWidth = false,
  columns,
}: SegmentedControlProps<Value>) {
  const pickedIndex = options.findIndex((option) => option.value === value);
  const { trackRef, box } = useBubbleBox(pickedIndex);
  const hasFixedColumns = columns !== undefined;
  const gridColumns = gridColumnsStyle(columns ?? options.length);
  return (
    <fieldset className="m-0 flex min-w-0 flex-col gap-2 border-0 p-0">
      <legend className={isLegendVisible ? 'mb-2 p-0 type-body font-semibold text-ink' : 'sr-only'}>
        {legend}
      </legend>
      <div
        ref={trackRef}
        style={gridColumns}
        className={cn(
          // overflow-visible: the track never scrolls or shows a scrollbar (canvas v38; CALM-1b).
          'segmented-track relative gap-1 overflow-visible rounded-field p-1',
          trackLayoutClass(isFullWidth, hasFixedColumns),
        )}
      >
        {box !== null && pickedIndex >= 0 && (
          <span aria-hidden="true" className={bubbleClass} style={box} />
        )}
        {options.map((option) => {
          const isPicked = option.value === value;
          return (
            <label
              key={option.value}
              {...languageAttributes(option.lang)}
              data-segment
              className={cn(
                'relative z-[1] inline-flex min-h-9 cursor-pointer items-center justify-center rounded-field px-3 text-center type-meta font-semibold',
                'has-[:focus-visible]:outline-2 has-[:focus-visible]:outline-offset-2 has-[:focus-visible]:outline-(--focus-ring)',
                // The picked segment sits on the Revolver fill (violet at night) in white; the
                // others are ink on the white track (the kit's .seg; NEWLOOK-8b).
                isPicked ? 'text-(--quiet-pressed-text)' : 'text-ink-heading',
              )}
            >
              <input
                type="radio"
                name={name}
                value={option.value}
                checked={isPicked}
                onChange={() => onChange(option.value)}
                className="sr-only"
              />
              {option.label}
            </label>
          );
        })}
      </div>
    </fieldset>
  );
}
