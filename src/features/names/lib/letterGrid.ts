/**
 * letterGrid: how the letters stand: two lines of the same length on a wide window, seven in a row
 * on phones and tablets, and five on the narrowest phones (S1-E3-28).
 *
 * Who uses it: LetterLinks, where each letter is a link, HelpMePick, where each is a button, and
 * ListPageLinks. What it calls: nothing.
 */
import type { CSSProperties } from 'react';

/** The grid of letters, shared with "Help me pick", where each is a button. */
export const letterGridClass =
  'grid grid-cols-5 gap-1 min-[360px]:grid-cols-7 sm:gap-2 lg:grid-cols-[repeat(var(--letters-in-a-line),minmax(0,1fr))]';

/** One letter's box. The chosen one is dark and named as the current page. */
export const letterClass =
  'flex min-h-11 items-center justify-center rounded-field border border-control-border bg-surface-inner font-story type-subheading text-ink-heading no-underline hover:border-ink-heading hover:text-ink-heading aria-[current=page]:border-chip-on aria-[current=page]:bg-chip-on aria-[current=page]:text-chip-on-text sm:min-h-14';

/**
 * A smaller button for a letter's other lists ("Pa", "Pe"), 36 px high, so the names start higher on
 * a phone (the drawing long-letter.html; Sasha, 1 Jan 2027).
 */
export const listPageClass =
  'inline-flex min-h-9 min-w-11 items-center justify-center rounded-field border border-control-border bg-surface-inner px-3 type-label-small text-ink-heading no-underline hover:border-ink-heading hover:text-ink-heading aria-[current=page]:border-chip-on aria-[current=page]:bg-chip-on aria-[current=page]:text-chip-on-text';

/**
 * How many letters make two equal lines.
 *
 * @param letters - the letters
 * @returns the style the grid reads
 */
export function letterLines(letters: readonly string[]): CSSProperties {
  return { '--letters-in-a-line': Math.max(7, Math.ceil(letters.length / 2)) } as CSSProperties;
}
