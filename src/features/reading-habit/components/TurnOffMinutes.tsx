/**
 * TurnOffMinutes: "Turn off and delete the minutes" in Settings › Reading (bundle READSET-1, board
 * J34-SettingsReading, where it is a red underlined text button; moved from the Library). It asks
 * once before deleting the target, the reminder and the minutes counted so far (IDEAS-1, part b).
 * Who shows it: ReadingDaysSettings. What it calls: the stop mutation from useReadingHabit.
 */
import { useState } from 'react';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { useLibraryTranslation } from '@/features/library/registerLibraryTranslations';

import type { useReadingHabit } from '../hooks/useReadingHabit';

/**
 * Renders the text button, or the question once it is pressed.
 *
 * @returns the button or the question with Yes and Keep it
 */
export function TurnOffMinutes({ stop }: { stop: ReturnType<typeof useReadingHabit>['stop'] }) {
  const { t } = useLibraryTranslation();
  const [isAsking, setIsAsking] = useState(false);
  if (!isAsking) {
    return (
      <button
        type="button"
        onClick={() => setIsAsking(true)}
        className="inline-flex min-h-11 w-fit items-center type-body font-semibold text-destructive underline"
      >
        {t('habit.turnOff')}
      </button>
    );
  }
  return (
    <div role="group" aria-label={t('habit.turnOff')} className="flex flex-col gap-3">
      <p className="m-0 type-body text-ink-muted">{t('habit.turnOffConfirm')}</p>
      {stop.isError && <Notice tone="error">{t('habit.changeFailed')}</Notice>}
      <ButtonRow>
        <Button variant="destructive" disabled={stop.isPending} onClick={() => stop.mutate()}>
          {t('habit.turnOffYes')}
        </Button>
        <Button variant="secondary" onClick={() => setIsAsking(false)}>
          {t('habit.keepIt')}
        </Button>
      </ButtonRow>
    </div>
  );
}
