/**
 * TimerButton: "Timer" on the formatting bar, right after History (story S1-E3-30; boards D29 and
 * D30).
 *
 * It opens the panel that sets a timer: under the button from 1024 px, a sheet from the bottom
 * below that. While a timer runs it takes the focus to the timer's row instead of opening a second
 * panel. Below 1024 px only the stopwatch icon shows, as History does, unless the button stands
 * alone over a recipe or a how-to guide (`isAlone`).
 * Who uses it: ChapterEditorPage, on the formatting bar. What it calls: TimerPanel.
 */
import { useCallback, useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Sheet } from '@/components/ui/Sheet';
import { useIsWideEditor } from '@/features/writing/hooks/useIsWideEditor';
import { useKeyboardInset } from '@/features/writing/hooks/useKeyboardInset';
import { cn } from '@/lib/utils';

import type { TimerSettings } from '../lib/timerClock';
import { timerButtonId, timerRowId } from '../lib/timerIds';
import { useTimer } from '../lib/writingTimerContext';
import { useTimerTranslation } from '../registerWritingTimerTranslations';

import { TimerPanel } from './TimerPanel';
import { TimerPopover } from './TimerPopover';

/** What the button needs. */
export interface TimerButtonProps {
  /** True over a recipe or a how-to, where the word shows at every width. */
  isAlone?: boolean;
  /**
   * True on the full bar of an audio drama or a film script (boards D35, D36): only the icon shows
   * and the word is its tip.
   */
  isIconOnly?: boolean;
  /** Puts the cursor back in the chapter's text. */
  focusText: () => void;
}

/** What both kinds of panel need. */
interface OpenPanelProps {
  isOpen: boolean;
  onClose: () => void;
  onStart: (settings: TimerSettings) => void;
}

/** Below 1024 px: the panel as a sheet, its content held above the on-screen keyboard. */
function PanelSheet({ isOpen, onClose, onStart }: OpenPanelProps) {
  const { t } = useTimerTranslation();
  const keyboardInset = useKeyboardInset();
  return (
    <Sheet isOpen={isOpen} onClose={onClose} title={t('button')}>
      {isOpen && (
        <div style={{ paddingBottom: keyboardInset }}>
          <TimerPanel onStart={onStart} />
        </div>
      )}
    </Sheet>
  );
}

/** From 1024 px: the panel under the button. */
function PanelUnderButton({ isOpen, onClose, onStart }: OpenPanelProps) {
  const { t } = useTimerTranslation();
  if (!isOpen) return null;
  return (
    <TimerPopover label={t('button')} onClose={onClose}>
      <TimerPanel onStart={onStart} />
    </TimerPopover>
  );
}

/**
 * Renders the button and its panel.
 *
 * @returns both
 */
export function TimerButton({ isAlone = false, isIconOnly = false, focusText }: TimerButtonProps) {
  const { t } = useTimerTranslation();
  const timer = useTimer();
  const isWide = useIsWideEditor();
  const [isOpen, setOpen] = useState(false);
  const close = useCallback(() => setOpen(false), []);

  /** Opens or closes the panel; while a timer runs, goes to its row. */
  function press() {
    if (timer.isCounting) document.getElementById(timerRowId)?.focus();
    else setOpen(!isOpen);
  }

  /** Closes the panel, starts the timer and goes back to the text. */
  function start(settings: TimerSettings) {
    setOpen(false);
    timer.start(settings);
    // After the sheet has closed, which gives the focus back to this button first.
    setTimeout(focusText, 0);
  }

  const Panel = isWide ? PanelUnderButton : PanelSheet;
  return (
    <div className="relative inline-flex shrink-0">
      <button
        id={timerButtonId}
        type="button"
        aria-haspopup={timer.isCounting ? undefined : 'dialog'}
        aria-expanded={timer.isCounting ? undefined : isOpen}
        title={isIconOnly ? t('button') : undefined}
        onClick={press}
        className={cn(
          'inline-flex h-10 shrink-0 items-center gap-2 rounded-field px-3 type-label font-semibold lg:h-11',
          isOpen ? 'bg-chip-on text-chip-on-text' : 'text-ink-heading hover:bg-tint',
        )}
      >
        <ActionIcon name="timer" size={20} />
        <span className={cn(!isAlone && 'max-lg:sr-only', isIconOnly && 'sr-only')}>
          {t('button')}
        </span>
      </button>
      <Panel isOpen={isOpen} onClose={close} onStart={start} />
    </div>
  );
}
