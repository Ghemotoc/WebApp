/**
 * StaffRowPanel: the 480 px panel at the right of a staff list that shows one row's summary and
 * main actions without leaving the list (story S1-E11-45; staff redesign, approved by Robert,
 * 27 Nov 2026).
 *
 * It is not a dialog: the list stays usable beside it, so nothing is trapped. Staff screens are
 * drawn at desktop width (Robert, 22 Nov 2026); on a narrower window the panel sits above the
 * list at full width, so nothing scrolls sideways (CLAUDE.md rule 21). When it opens, the
 * focus moves to its heading so a screen reader hears which record opened; Escape or Close shuts
 * it and the caller puts the focus back on the row. "Open full page" goes to the record's own
 * page; Back from there returns to the list, the row still open (useOpenRecord).
 * Who shows it: a staff list page, beside its table. What it calls: nothing but the props.
 */
import { useEffect, useId, useRef, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { buttonStyles } from '@/components/ui/buttonStyles';

/** What the panel needs. */
export interface StaffRowPanelProps {
  /** The record's name, the panel's heading (a story's title, a username). */
  title: string;
  /** The record's full page. */
  fullPageHref: string;
  /** Closes the panel; the caller then puts the focus back on the row. */
  onClose: () => void;
  /** The summary and the main actions. */
  children: ReactNode;
}

/**
 * Says whether a key press happened while someone was typing, so Escape there belongs to the
 * field (a drop-down closing, a search being cleared) and not to the panel.
 *
 * @param target - where the key was pressed
 * @returns true inside a text field, a drop-down or an open dialog
 */
function isTypingOrInDialog(target: EventTarget | null): boolean {
  if (!(target instanceof HTMLElement)) return false;
  if (target.closest('input, textarea, select, [contenteditable="true"]') !== null) return true;
  return target.closest('[role="dialog"], dialog') !== null;
}

/**
 * Closes the panel when Escape is pressed anywhere on the page, except while typing or inside a
 * dialog (WCAG 2.1.4: a key never fires while someone types).
 *
 * @param onClose - what Escape does
 */
function useEscapeCloses(onClose: () => void) {
  useEffect(() => {
    /** Escape outside a field or dialog closes the panel. */
    function handleKeyDown(event: KeyboardEvent) {
      if (event.key !== 'Escape' || event.defaultPrevented) return;
      if (isTypingOrInDialog(event.target)) return;
      onClose();
    }
    // The listener follows the latest onClose: it is added again whenever onClose changes.
    document.addEventListener('keydown', handleKeyDown);
    return () => document.removeEventListener('keydown', handleKeyDown);
  }, [onClose]);
}

/**
 * Renders the panel.
 *
 * @returns the panel, beside the list
 */
export function StaffRowPanel({ title, fullPageHref, onClose, children }: StaffRowPanelProps) {
  const { t } = useTranslation('staff');
  const headingId = useId();
  const headingRef = useRef<HTMLHeadingElement>(null);
  useEscapeCloses(onClose);

  // Step 1: each time a different record opens, the focus moves to its heading.
  useEffect(() => {
    headingRef.current?.focus();
  }, [title]);

  return (
    <aside
      aria-labelledby={headingId}
      data-row-panel
      className="order-first flex w-full min-w-0 flex-col gap-4 self-stretch rounded-card border border-border bg-surface p-6 xl:sticky xl:top-24 xl:order-none xl:max-h-[calc(100dvh-8rem)] xl:w-[480px] xl:shrink-0 xl:self-start xl:overflow-y-auto"
    >
      <div className="flex items-start justify-between gap-4">
        <h2
          id={headingId}
          ref={headingRef}
          tabIndex={-1}
          className="m-0 min-w-0 type-heading text-ink-heading focus:outline-none"
        >
          {title}
        </h2>
        <Button variant="text" onClick={onClose}>
          {t('list.close')}
        </Button>
      </div>
      {children}
      <Link to={fullPageHref} className={buttonStyles({ variant: 'secondary' })}>
        {t('list.openFullPage')}
      </Link>
    </aside>
  );
}
