/**
 * SidePanelControl: the chapter bar's Side panel button, beside Aa (bundle WIDE-1; board
 * B18-ReaderWide, approved by Robert, 27 Nov 2026, 17:47 UTC).
 *
 * A round 44 px quiet icon button named "Hide the side panel", as the board draws it. It is a
 * toggle: aria-pressed is true while the side column is hidden (the button then takes the pressed
 * quiet button's reversed fill, tmc-side-panel-toggle in index.css), and a press hides or shows
 * it. The choice is the same
 * one as the "Side panel" row in Reading settings, kept on the account (or in this browser for a
 * visitor) by useReadingSettings, so it holds on every chapter and device. It shows only from
 * 1280 px, where there is a side column: ChapterBar leaves it out below that.
 * Who uses it: ChapterBar. What it calls: nothing; it reports presses upwards.
 */
import { cn } from '@/lib/utils';

import { useReaderWideTranslation } from '../registerReaderWideTranslations';

import { SidePanelIcon } from './ReaderIcons';

/** What the button needs. */
export interface SidePanelControlProps {
  /** True while the side column shows beside the paper. */
  isShown: boolean;
  /** Hides the side column, or shows it when it is hidden. */
  onToggle: () => void;
}

/**
 * Renders the button.
 *
 * @returns the Side panel toggle
 */
export function SidePanelControl({ isShown, onToggle }: SidePanelControlProps) {
  // Its text is in the readerWide namespace, which only wide windows fetch (script budget).
  const { t } = useReaderWideTranslation();
  return (
    <button
      type="button"
      aria-label={t('sidePanel.button')}
      // Pressed means hidden: "Hide the side panel" is on (board B18).
      aria-pressed={!isShown}
      onClick={onToggle}
      className={cn(
        'tmc-side-panel-toggle inline-flex size-11 shrink-0 items-center justify-center rounded-full',
        'text-ink-heading hover:bg-tint',
      )}
    >
      <SidePanelIcon />
    </button>
  );
}
