/**
 * ReaderLevelProgressBar: how far the reader is from the next level (bundle G7a; the Profile board,
 * under the reading ladder). The same bar as the writing rank's: 8 px on the tint. On their own
 * profile a member also reads what is left, "Finish 23 more stories to reach the next level."
 * (S1-E20-23); another person sees the bar without that line. A Story devourer gets "<name> has
 * reached the top reading level." instead.
 * Who uses it: ProfileLevelsBox on the profile (board C04, NEWLOOK-6). What it calls: progressToNextReaderLevel() in ../lib/readerLevels.
 */
import type { ProfileReaderLevel } from '../api/readerLevel';
import { progressToNextReaderLevel } from '../lib/readerLevels';
import { usePeopleTranslation } from '../registerPeopleTranslations';

/** What the bar needs. */
export interface ReaderLevelProgressBarProps {
  reading: ProfileReaderLevel;
  /** The profile's display name, for the top-level line. */
  name: string;
}

/**
 * Renders the bar and its words.
 *
 * @returns the progress bar, or the top-level line
 */
export function ReaderLevelProgressBar({ reading, name }: ReaderLevelProgressBarProps) {
  const { t } = usePeopleTranslation();
  const progress = progressToNextReaderLevel(
    reading.level,
    reading.chaptersRead,
    reading.storiesFinished,
  );
  if (progress === null) {
    return <p className="m-0 type-meta text-ink-muted">{t('readerLevel.top', { name })}</p>;
  }
  // Step 1: the share done, capped at 100 so a bar never overflows.
  const percent = Math.min(100, Math.floor((progress.have / progress.need) * 100));
  const nextName = t(`readerLevel.names.${progress.nextLevel}`);
  // Step 2: what is left. At least one, because the level can come a moment after the last chapter.
  const left = Math.max(1, progress.need - progress.have);
  const wordsKey =
    progress.unit === 'stories' ? 'readerLevel.progressStories' : 'readerLevel.progressChapters';
  return (
    <div className="flex flex-col gap-2">
      <div
        role="progressbar"
        aria-label={t('readerLevel.progressLabel', { level: nextName, percent })}
        aria-valuenow={percent}
        aria-valuemin={0}
        aria-valuemax={100}
        className="h-2 overflow-hidden rounded-full bg-hairline"
      >
        <div className="h-full rounded-full bg-plum-to" style={{ width: `${percent}%` }} />
      </div>
      {/* The line speaks to the member, so nobody else reads it. */}
      {reading.isOwn && (
        <p className="m-0 type-meta text-ink-muted">{t(wordsKey, { count: left })}</p>
      )}
    </div>
  );
}
