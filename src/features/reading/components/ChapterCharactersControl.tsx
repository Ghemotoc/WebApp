/**
 * ChapterCharactersControl: Characters, the chapter bar's button for a play (bundle LAYOUTS-3;
 * board B16-ReaderPlay: before Aa in the reader's bar; NEWLOOK-5b).
 *
 * A 44 px quiet button with the two-people icon and the word "Characters", taking the selected
 * fill while the list is open (kit .btn[aria-expanded=true]). Like Contents it only
 * reports presses: the reader page keeps whether the list is open, so one panel is open at a
 * time (useReaderTools). aria-expanded says whether it is open and aria-controls names the panel
 * while it is. The fixed id lets the panel give focus back when it closes (WCAG 2.4.3).
 * Who uses it: ChapterBar, only for a play with a cast. What it calls: nothing; it reports presses.
 */
import { useTranslation } from 'react-i18next';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { cn } from '@/lib/utils';

import { openButtonClass } from './ReadingSettingsControl';

/** The button's id, which ChapterCharactersPlace gives focus back to when the panel closes. */
export const chapterCharactersButtonId = 'chapter-characters-button';

/** The panel's id, which aria-controls names while it is open. */
export const chapterCharactersPanelId = 'chapter-characters-panel';

/** What the button needs. */
export interface ChapterCharactersControlProps {
  /** True while the list is open. */
  isOpen: boolean;
  /** Opens the list, or closes it when it is open. */
  onToggle: () => void;
}

/**
 * Renders the button.
 *
 * @param props - whether the list is open, and what a press does
 * @returns the Characters button
 */
export function ChapterCharactersControl({ isOpen, onToggle }: ChapterCharactersControlProps) {
  const { t } = useTranslation('reading');
  return (
    <button
      id={chapterCharactersButtonId}
      type="button"
      aria-expanded={isOpen}
      aria-controls={isOpen ? chapterCharactersPanelId : undefined}
      onClick={onToggle}
      className={buttonClassName(
        { variant: 'secondary', size: 'md' },
        cn('shrink-0 gap-2', isOpen && openButtonClass),
      )}
    >
      {/* Board B16: a quiet button with the people icon and the word. */}
      <ActionIcon name="people" size={20} />
      {t('play.charactersButton')}
    </button>
  );
}
