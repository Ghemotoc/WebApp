/**
 * PhoneFold: a part of a page with its heading, which folds into a row that opens under 600 px
 * (S1-E3-28; the approved drawing: "More chevrons, more accordions" on phones, Robert,
 * 31 Dec 2026).
 *
 * Wider windows show the heading and the content plainly, with nothing to press. On a phone it is
 * a native details and summary pair, so it opens with a tap, Enter or Space, and the folded words
 * stay on the page.
 * Who shows it: NamesByLanguage, LetterLinks and NameTips. What it calls: useIsPhoneWidth.
 */
import type { ReactNode } from 'react';

import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import { cn } from '@/lib/utils';

import { useIsPhoneWidth } from '../hooks/useIsPhoneWidth';

/** What the part needs. */
interface PhoneFoldProps {
  heading: string;
  /** A small picture before the heading on a phone and above it in wider windows; decoration only. */
  picture?: ReactNode;
  /** The heading's ID, for the navigation it names. */
  headingId?: string;
  /** On a phone, whether the row starts open (the first of a group does). */
  startsOpen?: boolean;
  /** The box around it, at every width. */
  className?: string;
  children: ReactNode;
}

/**
 * Renders the part.
 *
 * @returns the heading and the content, folded on a phone
 */
export function PhoneFold(props: PhoneFoldProps) {
  const isPhone = useIsPhoneWidth();
  const heading = (
    <h3 id={props.headingId} className="m-0 type-subheading text-ink-heading">
      {props.heading}
    </h3>
  );
  if (!isPhone) {
    return (
      <div className={props.className}>
        {props.picture !== undefined && <div className="mb-3 text-ink">{props.picture}</div>}
        {heading}
        {props.children}
      </div>
    );
  }
  return (
    <details open={props.startsOpen} className={cn('group', props.className)}>
      <summary className="flex min-h-14 py-3 cursor-pointer list-none items-center justify-between gap-3 [&::-webkit-details-marker]:hidden">
        <span className="flex items-center gap-3 text-ink">
          {props.picture}
          {heading}
        </span>
        {/* Decoration only: details tells screen readers whether the row is open. */}
        <ChevronDownIcon
          aria-hidden="true"
          size={20}
          className="shrink-0 text-ink-heading transition-transform group-open:rotate-180 motion-reduce:transition-none"
        />
      </summary>
      {props.children}
    </details>
  );
}
