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
    <section aria-labelledby={headingId} className="flex flex-col rounded-card bg-surface">
      {/* Step 1: the heading is a button, so the whole line opens and closes the section. */}
      {/* Board S03 (NEWLOOK-14): an Isabelline box whose 64 px heading row holds the title in
          Literata 20 and, while closed, the one-line summary beside it in meta text. */}
      <h2 id={headingId} className="m-0 type-subheading text-ink-heading">
        <button
          type="button"
          aria-expanded={isOpen}
          aria-controls={bodyId}
          onClick={onToggle}
          className="flex min-h-16 w-full flex-wrap items-center gap-x-3 gap-y-1 rounded-card px-6 py-4 text-left text-ink-heading"
        >
          <span>{title}</span>
          {/* Step 2: a closed section says in one line what it holds. */}
          {!isOpen && summary !== undefined && summary !== '' && (
            <span className="flex-1 type-meta text-ink-muted">{summary}</span>
          )}
          <ChevronDownIcon size={20} className={`ml-auto ${isOpen ? 'rotate-180' : ''}`} />
        </button>
      </h2>
      {/* Step 3: the body stays mounted while closed, hidden from sight and screen readers. */}
      <div id={bodyId} hidden={!isOpen} className="flex flex-col gap-6 px-6 pb-6">
        {children}
      </div>
    </section>
  );
}
