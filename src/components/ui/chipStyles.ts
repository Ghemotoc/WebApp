/**
 * chipStyles: the look of a chip, kept apart from Chip.tsx so that a link can share it (S1-E11-129).
 *
 * The rule (the new look, NEWLOOK-1a; kit .chip): a 12 px rounded rectangle 36 px tall with a 44 px
 * touch target. A chosen one turns Revolver with white words and shows a tick, never color alone.
 * Who uses it: Chip and the topics of the writing prompts. What it calls: nothing.
 */
import { cn } from '@/lib/utils';

/**
 * The classes of a chip.
 *
 * @param isOn - whether it is the chosen one
 * @param extraClasses - any classes to add
 * @returns the class string
 */
export function chipClassName(isOn: boolean, extraClasses?: string): string {
  return cn(
    // max-w-full with a truncating span inside: a chip with one very long word shortens with an
    // ellipsis and never pushes the page sideways (rule 21; GAPS-1 break test).
    "relative inline-flex h-9 max-w-full items-center justify-center gap-2 rounded-field border px-4 font-body type-meta leading-none font-semibold whitespace-nowrap no-underline after:absolute after:inset-x-0 after:top-1/2 after:h-11 after:-translate-y-1/2 after:content-['']",
    isOn ? 'border-chip-on bg-chip-on text-chip-on-text' : 'button-glass',
    extraClasses,
  );
}
