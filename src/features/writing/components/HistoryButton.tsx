/**
 * HistoryButton: the formatting bar's History button (NEWLOOK-7b, boards D05 and D20): a clock
 * turning back and the word "History", after a thin line at the end of the bar. Pressed (in
 * History itself) it is filled in Revolver with white words, as the board draws it, and a press
 * goes back to writing; there it stands alone, with no line before it. Below 1024 px only the clock shows; the word stays for screen readers.
 * Who uses it: EditorToolbar (opens History) and ChapterHistoryPaper (closes it).
 */
import { ActionIcon } from '@/components/icons/ActionIcon';
import { cn } from '@/lib/utils';

import { useEditorTranslation } from '../registerEditorTranslations';

/** What the button needs. */
export interface HistoryButtonProps {
  isPressed: boolean;
  onClick: () => void;
}

/**
 * Renders the thin line and the button.
 *
 * @returns the two, side by side
 */
export function HistoryButton({ isPressed, onClick }: HistoryButtonProps) {
  const { t } = useEditorTranslation();
  return (
    <>
      {!isPressed && (
        <span aria-hidden="true" className="mx-2 hidden h-6 w-px bg-hairline lg:block" />
      )}
      <button
        type="button"
        aria-pressed={isPressed}
        onClick={onClick}
        className={cn(
          'inline-flex h-10 shrink-0 items-center gap-2 rounded-field px-3 type-label font-semibold lg:h-11',
          isPressed ? 'bg-chip-on text-chip-on-text' : 'text-ink-heading hover:bg-tint',
        )}
      >
        <ActionIcon name="history" size={20} />
        <span className="max-lg:sr-only">{t('history.button')}</span>
      </button>
    </>
  );
}
