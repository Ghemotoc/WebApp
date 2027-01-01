/**
 * TimerPopover: the timer's panel under its button, from 1024 px (story S1-E3-30, board D29).
 *
 * The page behind it stays in use. Opening puts the focus on the first choice; Escape closes it and
 * gives the focus back to the button; a press outside or tabbing out closes it too.
 * Who uses it: TimerButton. What it calls: nothing; it reports the close.
 */
import { useEffect, useRef, type ReactNode } from 'react';

import { timerButtonId } from '../lib/timerIds';

/** What the popover needs. */
export interface TimerPopoverProps {
  label: string;
  onClose: () => void;
  children: ReactNode;
}

/**
 * Renders the popover.
 *
 * @returns the box under the button
 */
export function TimerPopover({ label, onClose, children }: TimerPopoverProps) {
  const boxRef = useRef<HTMLDivElement>(null);

  // Opening: the focus goes to the picked kind, the first thing in the panel.
  useEffect(() => {
    boxRef.current?.querySelector<HTMLInputElement>('input:checked')?.focus();
  }, []);

  // A press outside the panel closes it, and so do tabbing out of it and Escape.
  useEffect(() => {
    /** True outside both the panel and its button, which does its own opening and closing. */
    function isOutside(place: Node | null): boolean {
      const button = document.getElementById(timerButtonId);
      return boxRef.current?.contains(place) !== true && button?.contains(place) !== true;
    }
    function closeOnPress(event: Event) {
      if (isOutside(event.target as Node)) onClose();
    }
    /** Only the Tab key counts: the editor may take the focus by itself while the page loads. */
    function closeOnTabOut(event: KeyboardEvent) {
      if (event.key === 'Tab' && isOutside(document.activeElement)) onClose();
    }
    /** Escape also takes the writer back to the button. */
    function closeOnEscape(event: KeyboardEvent) {
      if (event.key !== 'Escape') return;
      onClose();
      document.getElementById(timerButtonId)?.focus();
    }
    document.addEventListener('pointerdown', closeOnPress);
    document.addEventListener('keyup', closeOnTabOut);
    document.addEventListener('keydown', closeOnEscape);
    return () => {
      document.removeEventListener('pointerdown', closeOnPress);
      document.removeEventListener('keyup', closeOnTabOut);
      document.removeEventListener('keydown', closeOnEscape);
    };
  }, [onClose]);

  return (
    <div
      ref={boxRef}
      role="dialog"
      aria-label={label}
      className="absolute top-13 right-0 z-20 w-[340px] rounded-card border border-border bg-surface p-5 text-left shadow-popover"
    >
      {children}
    </div>
  );
}
