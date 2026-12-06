/**
 * ReadingSettingsGroup: Settings › Reading, at /settings#reading (bundle READSET-1, board
 * J34-SettingsReading; Robert, 28 Nov 2026: one place to set how chapters look before opening a
 * book). It sits after Appearance in the settings list.
 *
 * Five sections, in the board's order: How chapters look (the same choices and store as Aa),
 * Reader layout (the side panel when a chapter opens; from 768 px), Reading days (target,
 * reminder and delete, moved from the Library), Writing days (the weekly target, the month's
 * goal and the streak from 18; NEWLOOK-3c, after Reading days, where "Change target" on Home and
 * the Writers' hub leads) and Offline reading (a note until the apps).
 * Who shows it: SettingsGroupPanel, for the "reading" group. What it calls: ChapterLookSettings,
 * ReaderLayoutSettings, ReadingDaysSettings, WritingDaysSettings and OfflineReadingNote.
 */
import { WritingDaysSettings } from '@/features/hub/components/WritingDaysSettings';
import { ReadingDaysSettings } from '@/features/reading-habit/components/ReadingDaysSettings';

import { ChapterLookSettings } from './ChapterLookSettings';
import { OfflineReadingNote } from './OfflineReadingNote';
import { ReaderLayoutSettings } from './ReaderLayoutSettings';

/**
 * Renders the group.
 *
 * @returns the five sections
 */
export function ReadingSettingsGroup() {
  return (
    <div className="flex flex-col gap-12">
      <ChapterLookSettings />
      <ReaderLayoutSettings />
      <ReadingDaysSettings />
      <WritingDaysSettings />
      <OfflineReadingNote />
    </div>
  );
}
