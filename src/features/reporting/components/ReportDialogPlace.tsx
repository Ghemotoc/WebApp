/**
 * ReportDialogPlace: the report dialog, fetched the first time somebody presses Report (split out
 * in S1-E6-03, so the chapter reader stays inside its script budget).
 *
 * Who shows it: ReportButton, and ChapterBarMenu in the reader, whose Report is a line in a menu.
 * What it loads: LoadedReportDialog, with the reporting texts.
 */
import { lazy, Suspense } from 'react';

import type { ReportableType } from '../api/reports';
import type { ReportOpening } from '../hooks/useReportOpening';

/** The dialog with its texts, in its own file. */
const LoadedReportDialog = lazy(async () => {
  const module = await import('./LoadedReportDialog');
  return { default: module.LoadedReportDialog };
});

/** What the dialog needs. */
export interface ReportDialogPlaceProps {
  /** From useReportOpening(). */
  opening: ReportOpening;
  itemType: ReportableType;
  itemReference: string;
  itemLabel: string;
  /** Called after the dialog closes, for a screen that changes then (First readers, S1-E3-24). */
  onClosed?: (() => void) | undefined;
}

/**
 * Renders the dialog once it was opened.
 *
 * @param props - what is reported, and whether the dialog is open
 * @returns the dialog, or nothing before the first press
 */
export function ReportDialogPlace({ opening, onClosed, ...item }: ReportDialogPlaceProps) {
  if (!opening.hasOpened) return null;
  return (
    <Suspense fallback={null}>
      <LoadedReportDialog
        {...item}
        isOpen={opening.isOpen}
        onClose={() => {
          opening.close();
          onClosed?.();
        }}
        selectedPassage={opening.selectedPassage}
      />
    </Suspense>
  );
}
