/**
 * PhoneFold: a part of a page with its heading, which folds into a row that opens under 600 px
 * (S1-E3-28 and S1-E11-129; the approved drawings: "More chevrons, more accordions" on phones,
 * Robert, 31 Dec 2026).
 *
 * Wider windows show the heading and the content plainly, with nothing to press. On a phone it is
 * a native details and summary pair, so it opens with a tap, Enter or Space, and the folded words
 * stay on the page.
 * Who shows it: the pages with names for characters and with writing prompts. What it calls:
 * useIsPhoneWidth.
 */
import type { ReactNode } from 'react';

import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';

import { useIsPhoneWidth } from './useIsPhoneWidth';

/** What the part needs. */
interface PhoneFoldProps {
  heading: string;
  /** The heading's language when it isn't the page's, for screen readers (WCAG 3.1.2). */
  headingLanguage?: string;
  /** The heading's level in the page; 3 when left out. */
  level?: 2 | 3;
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
  const Heading = props.level === 2 ? 'h2' : 'h3';
  const heading = (
    <Heading
      id={props.headingId}
      lang={props.headingLanguage}
      className="m-0 min-w-0 type-subheading wrap-break-word text-ink-heading"
    >
      {props.heading}
    </Heading>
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
    <details open={props.startsOpen} className={props.className}>
      <summary className="flex min-h-14 py-3 cursor-pointer list-none items-center justify-between gap-3 [&::-webkit-details-marker]:hidden">
        <span className="flex min-w-0 items-center gap-3 text-ink">
          {props.picture}
          {heading}
        </span>
        {/* Decoration only: details tells screen readers whether the row is open. The arrow follows
            its own row, because one row can stand inside another. */}
        <ChevronDownIcon
          aria-hidden="true"
          size={20}
          className="shrink-0 text-ink-heading transition-transform [details[open]>summary>&]:rotate-180 motion-reduce:transition-none"
        />
      </summary>
      {props.children}
    </details>
  );
}
