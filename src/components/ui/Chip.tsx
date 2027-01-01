/**
 * Chip: a choice the reader can switch on and off, such as a filter (story S1-E1-03; DoD pill
 * system).
 *
 * The rule (the new look, NEWLOOK-1a, Rules › Components; kit .chip): a 12 px rounded
 * rectangle 36 px tall with a 44 px touch target, the white field fill (button-glass) with the
 * 3:1 control edge, Inter 600 13/18; selected, it turns Revolver with white words (violet #7F319A
 * at night) and shows a tick, with aria-pressed, never colour alone. A visible focus ring for the
 * keyboard. The words are ink by day and white at night, as on the quiet button (S1-E18-57).
 * Who uses it: filters on Discover and Search, tabs in the admin site.
 */
import type { ReactNode } from 'react';

import { CheckIcon } from '@/components/icons/CheckIcon';

import { chipClassName } from './chipStyles';

/** What a Chip needs. */
export interface ChipProps {
  isPressed: boolean;
  onPressedChange: (isPressed: boolean) => void;
  children: ReactNode;
  /** Can't be switched for now (CMS-1g: a fourth rank badge); shown faded. */
  isDisabled?: boolean;
  /**
   * A fuller name for screen readers when several chips share the same words ("Add to quotes:
   * post 3", FORUMS-1c). It must start with the visible words (WCAG 2.5.3, label in name).
   */
  accessibleName?: string;
}

/**
 * Renders a toggle chip. Its ::after layer stretches the touch target to 44 px without changing
 * how big it looks (DoD: 44 px touch target).
 *
 * @returns the chip button
 */
export function Chip({
  isPressed,
  onPressedChange,
  children,
  isDisabled = false,
  accessibleName,
}: ChipProps) {
  return (
    <button
      type="button"
      aria-pressed={isPressed}
      aria-label={accessibleName}
      disabled={isDisabled}
      onClick={() => onPressedChange(!isPressed)}
      className={chipClassName(isPressed, isDisabled ? 'cursor-not-allowed opacity-60' : undefined)}
    >
      {isPressed && <CheckIcon />}
      <span className="min-w-0 truncate py-1">{children}</span>
    </button>
  );
}
