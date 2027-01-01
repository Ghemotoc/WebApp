/**
 * ProfileLevelsBox: "Writing rank and reading level" in the profile's side column (board C04,
 * kit `.lbox` with `.lvl` and `.meter`; NEWLOOK-6). It replaces the two cards with their ladders
 * (RankPanel and ReaderLevelPanel, S1-E8-09 and G7a).
 *
 * As drawn: the heading, then for each the name and its place in bold ("Storyteller · 3 of 4"),
 * the raspberry meter and the words to the next step ("41,200 of 100,000 words to Novelist"); the
 * reading level says what is left on one's own profile only (S1-E20-23) and ends "Shown because
 * inkwolf turned it on.", or on one's own hidden level the way to Settings. Each half shows only when there is one to show; the box disappears with both.
 * Who uses it: WriterProfilePage. What it calls: useProfileRank → profile_rank(),
 * useProfileReaderLevel → profile_reader_level(), RankProgressBar and ReaderLevelProgressBar.
 */
import { Link } from 'react-router';

import { RankProgressBar } from '@/features/forums/components/RankProgressBar';
import { useProfileRank } from '@/features/forums/hooks/useWriterRank';
import { rankLadder } from '@/features/forums/lib/writerRanks';
import { useForumsTranslation } from '@/features/forums/registerForumsTranslations';

import { showsReaderLevelPanel, type ProfileReaderLevel } from '../api/readerLevel';
import { useProfileReaderLevel } from '../hooks/useReaderLevel';
import { readerLevelLadder } from '../lib/readerLevels';
import { usePeopleTranslation } from '../registerPeopleTranslations';

import { ReaderLevelProgressBar } from './ReaderLevelProgressBar';

/** The writing rank's half: "Storyteller · 3 of 4", the meter and the words to the next rank. */
function RankPart({ handle, name }: { handle: string; name: string }) {
  const { t } = useForumsTranslation();
  const people = usePeopleTranslation();
  const rank = useProfileRank(handle).data ?? null;
  if (rank === null) return null;
  const place = rankLadder.findIndex((rung) => rung.rank === rank.rank) + 1;
  return (
    <div className="flex flex-col gap-2">
      <p className="m-0 type-label font-semibold text-ink-heading">
        {people.t('levels.place', {
          name: t(`rank.names.${rank.rank}`),
          place,
          total: rankLadder.length,
        })}
      </p>
      <RankProgressBar rank={rank} name={name} />
    </div>
  );
}

/** The words after the reading level: why it shows, or where the owner can show it. */
function ReadingNote({ reading, name }: { reading: ProfileReaderLevel; name: string }) {
  const { t } = usePeopleTranslation();
  if (reading.isOwn && !reading.isShown) {
    return (
      <p className="m-0 type-meta text-ink-muted">
        {t('readerLevel.hiddenNote')}{' '}
        <Link to="/settings#privacy" className="font-semibold text-link underline">
          {t('readerLevel.hiddenLink')}
        </Link>
      </p>
    );
  }
  return <p className="m-0 type-meta text-ink-muted">{t('levels.shownBecause', { name })}</p>;
}

/** The reading level's half: "Bookworm · 3 of 4", the meter and the words to the next level. */
function ReadingPart({ reading, name }: { reading: ProfileReaderLevel; name: string }) {
  const { t } = usePeopleTranslation();
  const place = readerLevelLadder.findIndex((level) => level === reading.level) + 1;
  const heading =
    reading.level === null
      ? t('readerLevel.noLevelYet')
      : t('levels.place', {
          name: t(`readerLevel.names.${reading.level}`),
          place,
          total: readerLevelLadder.length,
        });
  return (
    <div className="flex flex-col gap-2">
      <p className="m-0 type-label font-semibold text-ink-heading">{heading}</p>
      <ReaderLevelProgressBar reading={reading} name={name} />
      <ReadingNote reading={reading} name={name} />
    </div>
  );
}

/**
 * Renders the box.
 *
 * @param props.handle - the profile's username
 * @param props.name - the name on the profile
 * @returns the box, or nothing when neither a rank nor a level shows
 */
export function ProfileLevelsBox({ handle, name }: { handle: string; name: string }) {
  const { t } = usePeopleTranslation();
  const hasRank = (useProfileRank(handle).data ?? null) !== null;
  const reading = useProfileReaderLevel(handle).data ?? null;
  const showsReading = reading !== null && showsReaderLevelPanel(reading);
  if (!hasRank && !showsReading) return null;
  return (
    <section
      aria-labelledby="profile-levels-heading"
      className="flex flex-col gap-5 rounded-card border border-hairline bg-paper p-6"
    >
      <h2 id="profile-levels-heading" className="m-0 type-subheading text-ink-heading">
        {t('levels.heading')}
      </h2>
      <RankPart handle={handle} name={name} />
      {showsReading && <ReadingPart reading={reading} name={name} />}
    </section>
  );
}
