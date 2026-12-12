/**
 * ReadingSettingsControl: Aa, the chapter bar's "Reading settings" button (story S1-E4-02; the
 * simplified design, bundle CALM-5; design system FocusBar).
 *
 * A 44 px quiet button that says "Aa" (board B02, NEWLOOK-5b), named "Reading settings" (the "Aa" is hidden from
 * screen readers). It doesn't hold the settings: they open as a second bar under the chapter
 * bar (ReadingSettingsBar, board B04), and the reader page keeps whether they are open (only one
 * of the bar's panels and a paragraph's comments is open at a time; handover Step 4, point 8).
 * While they are open the button takes the selected fill, as the kit draws every open button
 * (.btn[aria-expanded=true]). aria-expanded says whether they are open, and aria-controls names
 * the bar while it is. The button carries a fixed id, so closing the bar can give it focus back.
 * Readers and visitors alike see it: a reader's settings go to the account, a visitor's stay in
 * the browser.
 * Who uses it: ChapterBar. What it calls: nothing; it reports presses upwards.
 */
import { useTranslation } from 'react-i18next';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { cn } from '@/lib/utils';

/** The button's id, which ReadingSettingsBar gives focus back to when the bar closes. */
export const readingSettingsButtonId = 'reading-settings-button';

/** An open bar button: the selected fill, as the kit draws .btn[aria-expanded=true] (board B04). */
export const openButtonClass =
  'border-chip-on bg-chip-on text-chip-on-text hover:bg-chip-on hover:text-chip-on-text';

/** The settings bar's id, which aria-controls names while it is open. */
export const readingSettingsPanelId = 'reading-settings-panel';

/** What the button needs. */
export interface ReadingSettingsControlProps {
  /** True while Reading settings are open. */
  isOpen: boolean;
  /** Opens them, or closes them when they are open. */
  onToggle: () => void;
}

/**
 * Renders the button.
 *
 * @returns Aa
 */
export function ReadingSettingsControl({ isOpen, onToggle }: ReadingSettingsControlProps) {
  const { t } = useTranslation('reading');
  return (
    <button
      id={readingSettingsButtonId}
      type="button"
      aria-label={t('settings.button')}
      aria-expanded={isOpen}
      aria-controls={isOpen ? readingSettingsPanelId : undefined}
      onClick={onToggle}
      className={buttonClassName(
        { variant: 'secondary', size: 'md' },
        cn('shrink-0', isOpen && openButtonClass),
      )}
    >
      {/* Board B02: the quiet button says "Aa"; its name is Reading settings. */}
      <span aria-hidden="true">{t('settings.buttonSample')}</span>
    </button>
  );
}
