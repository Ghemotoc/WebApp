/**
 * OfflineReadingNote: "Offline reading" in Settings › Reading (bundle READSET-1, board
 * J34-SettingsReading): a note only, until the apps for computers and phones arrive after the
 * March 2027 test (decided 17 Oct 2026: March is web only). Downloads, the space they may use and
 * Wi-Fi only will be set here then.
 * Who shows it: ReadingSettingsGroup. What it calls: nothing.
 */
import { useSettingsReadingTranslation } from '../../registerSettingsReadingTranslations';

/**
 * Renders the note.
 *
 * @returns the "Offline reading" section
 */
export function OfflineReadingNote() {
  const { t } = useSettingsReadingTranslation();
  return (
    <section
      id="offline-reading"
      aria-labelledby="offline-reading-heading"
      className="flex scroll-mt-24 flex-col gap-2 border-t border-hairline pt-6"
    >
      <h2 id="offline-reading-heading" className="m-0 type-heading text-ink-heading">
        {t('offline.heading')}
      </h2>
      <p className="m-0 type-label font-semibold text-ink-heading">{t('offline.label')}</p>
      <p className="m-0 type-body text-ink-muted">{t('offline.body')}</p>
    </section>
  );
}
