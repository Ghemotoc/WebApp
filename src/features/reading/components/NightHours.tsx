/**
 * NightHours: the two times of "Night by the clock", shown while it is on (bundle IDEAS-1, part
 * a; idea IDEA-20261031-7; moved onto the settings bar's More options line in NEWLOOK-5b).
 *
 * There is no preset hour (Robert, 31 Oct 2026), so the fields start empty and the line under
 * them says nothing changes until both are set. A span past midnight is fine. Both save with the
 * rest of the reading settings, to the reader's account.
 * Who uses it: ReadingSettingsMoreRow. What it calls: TextInput and the settings' change().
 */
import { TextInput } from '@/components/ui/TextInput';

import type { ReadingSettings } from '../api/readingSettings';
import { useReadingSettingsTranslation } from '../registerReadingSettingsTranslations';

/** What the fields need. */
export interface NightHoursProps {
  settings: ReadingSettings;
  change: (changes: Partial<ReadingSettings>) => void;
}

/**
 * Renders the From and Until fields with the line that says what happens next.
 *
 * @returns the fields
 */
export function NightHours({ settings, change }: NightHoursProps) {
  const { t } = useReadingSettingsTranslation();
  const isWaiting = settings.nightFrom === null || settings.nightUntil === null;
  return (
    <div className="flex basis-full flex-col gap-2">
      <div className="flex flex-wrap gap-3">
        <div className="min-w-[160px]">
          <TextInput
            id="reading-night-from"
            type="time"
            label={t('settings.nightFrom')}
            value={settings.nightFrom ?? ''}
            onChange={(event) => change({ nightFrom: event.target.value || null })}
          />
        </div>
        <div className="min-w-[160px]">
          <TextInput
            id="reading-night-until"
            type="time"
            label={t('settings.nightUntil')}
            value={settings.nightUntil ?? ''}
            onChange={(event) => change({ nightUntil: event.target.value || null })}
          />
        </div>
      </div>
      <p className="m-0 type-meta text-ink-muted" aria-live="polite">
        {isWaiting ? t('settings.nightWaiting') : t('settings.nightNextChapter')}
      </p>
    </div>
  );
}
