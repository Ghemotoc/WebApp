/**
 * FoldingSection: one part of a staff record page that opens and closes from its heading (story
 * S1-E11-48, STAFF-6; staff redesign approved by Robert, 27 Nov 2026).
 *
 * The heading holds one button with aria-expanded and aria-controls (WAI-ARIA disclosure
 * pattern), so a keyboard or screen reader user hears the section's name and whether it is
 * open. A closed section shows a one-line summary under its heading ("3 reports, latest
 * yesterday"), so a moderator knows what is inside without opening it. The body stays on the page
 * when closed, only hidden, so what it loads is ready the moment it opens.
 * Who shows it: RecordPage, once for each section the page defines. What it calls: nothing but
 * the props.
 */
import { useId, type ReactNode } from 'react';

import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';

/** What a section needs. */
export interface FoldingSectionProps {
  /** The section's name, the words on its heading button ("Reported content"). */
  title: string;
  /** One line shown under the heading while the section is closed; nothing when left out. */
  summary?: string;
  /** Whether the section is open. */
  isOpen: boolean;
  /** Opens or closes it. */
  onToggle: () => void;
  /** What the section holds, actions included. */
  children: ReactNode;
}

/**
 * Renders the section.
 *
 * @returns a section with a disclosure heading
 */
export function FoldingSection({
  title,
  summary,
  isOpen,
  onToggle,
  children,
}: FoldingSectionProps) {
  const bodyId = useId();
  const headingId = useId();
  return (
    <section
      aria-labelledby={headingId}
      className="flex flex-col gap-4 border-b border-border pb-6 last:border-b-0"
    >
      {/* Step 1: the heading is a button, so the whole line opens and closes the section. */}
      <h2 id={headingId} className="m-0 type-heading text-ink-heading">
        <button
          type="button"
          aria-expanded={isOpen}
          aria-controls={bodyId}
          onClick={onToggle}
          className="flex min-h-11 w-full items-center justify-between gap-4 rounded-field text-left text-ink-heading"
        >
          <span>{title}</span>
          <ChevronDownIcon size={20} className={isOpen ? 'rotate-180' : undefined} />
        </button>
      </h2>
      {/* Step 2: a closed section says in one line what it holds. */}
      {!isOpen && summary !== undefined && summary !== '' && (
        <p className="m-0 -mt-2 type-meta text-ink-muted">{summary}</p>
      )}
      {/* Step 3: the body stays mounted while closed, hidden from sight and screen readers. */}
      <div id={bodyId} hidden={!isOpen} className="flex flex-col gap-6">
        {children}
      </div>
    </section>
  );
}
