/**
 * buttonStyles: the classes of every button variant and size (bundle G3 COMPONENTS), kept apart
 * from Button.tsx so links and other elements drawn as buttons can share the exact look.
 * Look: the simplified design's three kinds (bundle CALM-2): main, quiet and text.
 * Who uses it: Button and any link drawn as a button (buttonClassName). What it calls: the
 * button-main and button-glass utilities in src/styles/index.css.
 */
import { cva, type VariantProps } from 'class-variance-authority';

import { cn } from '@/lib/utils';

/**
 * The classes for each variant and size. A label stays on one line from 600 px; below that it may
 * wrap to a second line inside the button (centred, never wider than its row) rather than push
 * the page sideways (size and fit rules, Robert, 11 Dec 2026: a call to action wraps, never
 * shrinks; rule 21: nothing scrolls sideways). A short label never wraps, so most buttons look
 * the same at every width.
 */
export const buttonStyles = cva(
  'inline-flex max-w-full items-center justify-center gap-2 rounded-field text-center font-body font-semibold whitespace-normal no-underline min-[600px]:whitespace-nowrap disabled:cursor-not-allowed disabled:opacity-50 aria-disabled:cursor-not-allowed aria-disabled:opacity-50',
  {
    variants: {
      variant: {
        primary: 'button-main',
        secondary: 'button-glass',
        // The text button (CALM-2; the new look's btn-text, NEWLOOK-1a): the link colour
        // (raspberry by day, #FF6B9A at night), underlined 1 px with a 3 px offset, 2 px on hover,
        // for tertiary actions inside bars and lists. The colour stays put on hover.
        text: 'h-11 bg-transparent px-0 text-link underline decoration-1 underline-offset-[3px] hover:text-link hover:decoration-2',
        destructive: 'button-glass border-destructive text-destructive',
        // The footer's small buttons on the dark band (NEWLOOK-2; kit .btn-foot): no fill, a 1 px
        // white edge and white words, underlined on hover.
        onFooter: 'border border-on-footer bg-transparent text-on-footer hover:underline',
        // The plum button (NEWLOOK-2; kit .btn-plum, board J31's Send): the selected colour,
        // Revolver by day and violet at night, with white words, for a send inside a panel that
        // sits over a page whose raspberry main button stays the one main action.
        plum: 'border border-chip-on bg-chip-on text-chip-on-text hover:underline',
      },
      // The new look's five button heights (NEWLOOK-1a, Rules › Components; kit btn, btn-l,
      // btn-s, btn-xs): 44 px for every ordinary button, 52 px for a hero's main button, 36 px
      // for a small one in a row or card, 24 px for a tiny one beside meta text, and the
      // footer's 32 px (sm: the Night mode button, Robert, 27 Nov 2026). Labels are Inter 600:
      // 15/20 at 44 and 52 px, 13/18 below. Both label styles leave the colour to the variant,
      // because the gray of type-meta makes a button look switched off (S1-E18-57). lg and xl are
      // kept as 44 px names so older calls keep working. Every height stays above WCAG 2.2's
      // 24 px minimum target.
      size: {
        tiny: 'h-6 px-3 type-label-small',
        sm: 'h-8 px-3 type-label-small',
        small: 'h-9 px-4 type-label-small',
        md: 'h-11 px-5 type-label',
        lg: 'h-11 px-6 type-label',
        xl: 'h-11 px-6 type-label',
        // Under 360 px a hero button has less room at its sides, so its words stay on one line (S1-E20-22).
        hero: 'h-13 px-8 type-label max-[359px]:px-4',
      },
    },
    // A text button sits flush with the text around it: the size's side padding would otherwise
    // win (it comes later in the class list), indenting every text link by 20 px (bundle G6).
    compoundVariants: [{ variant: 'text', class: 'px-0' }],
    defaultVariants: { variant: 'primary', size: 'md' },
  },
);

/** The variant and size a button-shaped element can take. */
export type ButtonLook = VariantProps<typeof buttonStyles>;

/**
 * The classes of a button, for a link (or another element) drawn as one.
 *
 * @param look - the variant and size (primary and md by default)
 * @param extraClasses - any classes to add, such as self-start
 * @returns the class string
 */
export function buttonClassName(look: ButtonLook = {}, extraClasses?: string): string {
  return cn(buttonStyles(look), extraClasses);
}
