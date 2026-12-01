/**
 * ReaderLayoutSettings: "Reader layout" in Settings › Reading (bundle READSET-1, board
 * J34-SettingsReading), drawn from 768 px only: phones have no side panel to hide.
 *
 * "Side panel when a chapter opens": Shown (the default) or Hidden. Hidden opens the wide reader
 * (WIDE-1, board B18-ReaderWide). It is the same setting as the reader's Side panel button and
 * the Side panel row in Aa (reading_settings.side_panel), so Show and Hide in the reader still
 * work and this choice changes with them: the reader remembers the last choice.
 * Who shows it: ReadingSettingsGroup. What it calls: useReadingSettings and SegmentedControl.
 */
import { SegmentedControl } from '@/components/ui/SegmentedControl';

import { useReadingSettings } from '../../hooks/useReadingSettings';
import { useSettingsReadingTranslation } from '../../registerSettingsReadingTranslations';

/** The two choices; the store keeps a yes or no for "the side panel shows". */
type SidePanelChoice = 'shown' | 'hidden';

/**
 * Renders the section.
 *
 * @returns the "Reader layout" section, hidden on phones
 */
export function ReaderLayoutSettings() {
  const { t } = useSettingsReadingTranslation();
  const { settings, change } = useReadingSettings();
  const options: { value: SidePanelChoice; label: string }[] = [
    { value: 'shown', label: t('layout.shown') },
    { value: 'hidden', label: t('layout.hidden') },
  ];
  return (
    <section
      id="reader-layout"
      aria-labelledby="reader-layout-heading"
      className="hidden scroll-mt-24 flex-col gap-4 border-t border-hairline pt-6 md:flex"
    >
      <h2 id="reader-layout-heading" className="m-0 type-heading text-ink-heading">
        {t('layout.heading')}
      </h2>
      <div className="flex flex-col gap-1">
        <SegmentedControl
          legend={t('layout.sidePanel')}
          name="settings-reading-side-panel"
          options={options}
          value={settings.sidePanel ? 'shown' : 'hidden'}
          onChange={(choice) => change({ sidePanel: choice === 'shown' })}
        />
        <span className="type-meta text-ink-muted">{t('layout.hint')}</span>
      </div>
    </section>
  );
}
