/**
 * useReportOpening: what opens and closes the report dialog, wherever its "Report" stands: a button
 * of its own or a line in a menu (S1-E10-01; the menu since S1-E4-16).
 *
 * It also keeps the text that was selected on the page, because a press can clear the selection
 * before the click lands. That text goes with a copied-work report (S1-E10-08).
 * Who calls it: ReportButton and the reader's ChapterBarMenu, which hand it to ReportDialogPlace.
 * What it calls: nothing outside the browser.
 */
import { useRef, useState } from 'react';

/** The longest passage the database keeps (reports_copy_field_lengths). */
const longestPassage = 4000;

/** What the hook gives back. */
export interface ReportOpening {
  /** True while the dialog is open. */
  isOpen: boolean;
  /** True from the first opening on, so the dialog's file is fetched once and then kept. */
  hasOpened: boolean;
  /** The text selected when Report was pressed, or null. */
  selectedPassage: string | null;
  /** Keeps the selected text; call it on pointer down, before the press clears it. */
  rememberPassage: () => void;
  open: () => void;
  close: () => void;
}

/**
 * The text selected on the page, if any.
 *
 * @returns the selection, trimmed and cut to 4,000 characters, or null when nothing is selected
 */
function readSelectedPassage(): string | null {
  const text = window.getSelection()?.toString().trim() ?? '';
  return text === '' ? null : text.slice(0, longestPassage);
}

/**
 * Keeps whether the report dialog is open, and the text that was selected when it opened.
 *
 * @returns the state, and what opens and closes the dialog
 */
export function useReportOpening(): ReportOpening {
  const [isOpen, setIsOpen] = useState(false);
  const [hasOpened, setHasOpened] = useState(false);
  const [selectedPassage, setSelectedPassage] = useState<string | null>(null);
  const passageAtPointerDown = useRef<string | null>(null);

  return {
    isOpen,
    hasOpened,
    selectedPassage,
    rememberPassage: () => {
      passageAtPointerDown.current = readSelectedPassage();
    },
    open: () => {
      // Read now, before the dialog takes the focus.
      setSelectedPassage(readSelectedPassage() ?? passageAtPointerDown.current);
      passageAtPointerDown.current = null;
      setHasOpened(true);
      setIsOpen(true);
    },
    close: () => setIsOpen(false),
  };
}
