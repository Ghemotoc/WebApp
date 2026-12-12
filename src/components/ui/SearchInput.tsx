/**
 * SearchInput: the big search field from the Discover and Search boards (story S1-E1-03).
 *
 * Board values: 52 px tall, the magnifier 20 px from the left. On member pages it is a rounded
 * square with the 12 px field corner, not a pill (Robert, Atlas look-check comment, 26 Nov 2026);
 * staff pages keep the pill. The label is hidden
 * on screen (the field and icon make the purpose clear) but always present for screen readers.
 * Typed or pasted ş and ţ become ș and ț straight away (CLAUDE.md rule 4; S1-E1-04), so a
 * search for "ştiri" finds "știri".
 * The Help centre's band uses the 64 px field (`isLarge`, board J25, kit `.hlsearch`, NEWLOOK-12b).
 * Who uses it: Search (S1-E5-04), the Help centre and the staff Users screen (S1-E11-02).
 */
import type { ChangeEvent, InputHTMLAttributes, Ref } from 'react';

import { SearchIcon } from '@/components/icons/SearchIcon';
import { normaliseTypedText } from '@/lib/romanian-text';
import { cn } from '@/lib/utils';

/** A normal <input>'s attributes plus the hidden label. */
export interface SearchInputProps extends InputHTMLAttributes<HTMLInputElement> {
  id: string;
  label: string;
  /** The field itself, so a "Clear" button can put the focus back in it (S1-E5-04). */
  ref?: Ref<HTMLInputElement>;
  /**
   * True for the 44 px field of a bar (the Story Atlas top bar, boards E21 to E34, NEWLOOK-8a);
   * left out, the 52 px search field of a page.
   */
  isCompact?: boolean;
  /** True to show the label above the field (the Characters filter, board E22); hidden otherwise. */
  isLabelShown?: boolean;
  /** True for the 64 px field of the Help centre's band (board J25, NEWLOOK-12b). */
  isLarge?: boolean;
}

/**
 * The field's height and left padding for its size.
 *
 * @returns the classes
 */
function fieldSizeClasses(isCompact: boolean, isLarge: boolean): string {
  if (isLarge) return 'h-16 pl-14 type-long';
  return isCompact ? 'h-11 pl-12' : 'h-13 pl-12';
}

/**
 * Renders a search field with its icon.
 *
 * @returns the field
 */
export function SearchInput({
  id,
  label,
  onChange,
  ref,
  isCompact = false,
  isLabelShown = false,
  isLarge = false,
  ...inputProps
}: SearchInputProps) {
  /** Corrects Romanian letters, then hands the change to the form. */
  function handleChange(event: ChangeEvent<HTMLInputElement>) {
    normaliseTypedText(event.target);
    onChange?.(event);
  }

  const field = (
    <div className="relative">
      {!isLabelShown && (
        <label htmlFor={id} className="sr-only">
          {label}
        </label>
      )}
      <SearchIcon
        className={cn(
          'pointer-events-none absolute top-1/2 -translate-y-1/2 text-ink-muted',
          isCompact ? 'left-4' : 'left-5',
        )}
      />
      <input
        ref={ref}
        id={id}
        type="search"
        className={cn(
          'w-full rounded-field in-data-[area=staff]:rounded-full border border-control-border bg-field pr-4 font-body type-body text-ink',
          fieldSizeClasses(isCompact, isLarge),
        )}
        {...inputProps}
        onChange={handleChange}
      />
    </div>
  );
  // Step 2: a shown label sits above the field, as every field's label does.
  if (!isLabelShown) return field;
  return (
    <div className="flex flex-col gap-2">
      <label htmlFor={id} className="type-label font-semibold text-ink-heading">
        {label}
      </label>
      {field}
    </div>
  );
}
