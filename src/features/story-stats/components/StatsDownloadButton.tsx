/**
 * StatsDownloadButton: "Download CSV" at the top of Story stats (story PREMIUM-4; board D22). The
 * file is made in the browser from the numbers on screen, so it holds the same totals and no
 * user ID, and nothing is uploaded or kept.
 * Who uses it: StoryStatsPage. What it calls: lib/statsCsv and lib/statsNames.
 */
import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';

import type { StoryStats } from '../api/storyStats';
import { saveCsvOnDevice, statsCsvText, type StatsCsvWords } from '../lib/statsCsv';
import type { StatsDays } from '../lib/statsPeriods';
import { countryName, ownLanguageName } from '../lib/statsNames';
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';

/** The file's words: a name for each section and item key the CSV uses. */
function useCsvWords(): StatsCsvWords {
  const { t, i18n } = useStoryStatsTranslation();
  const label = (key: string): string => {
    const [kind = '', item = ''] = key.split('.');
    if (kind === 'section') return t(`csv.${item}`);
    if (kind === 'total') return t(`totals.${item}`);
    if (kind === 'chapter') return t('chapters.chapterNumber', { position: item });
    if (kind === 'country')
      return item === 'other' ? t('countries.other') : countryName(item, i18n.language);
    if (kind === 'language') return ownLanguageName(item);
    if (kind === 'source') return t(`sources.names.${item}`);
    return t(`saves.${item}`);
  };
  return {
    headings: [t('csv.section'), t('csv.item'), t('csv.value')],
    fewerThanFive: t('fewerThanFive'),
    label,
  };
}

/** What the button needs. */
interface StatsDownloadButtonProps {
  stats: StoryStats | null | undefined;
  /** The story's title, or "Every story", for the file's name. */
  title: string;
  days: StatsDays | null;
}

/**
 * Renders the button; it waits quietly until there are numbers to save.
 *
 * @returns the button
 */
export function StatsDownloadButton({ stats, title, days }: StatsDownloadButtonProps) {
  const { t } = useStoryStatsTranslation();
  const words = useCsvWords();
  const save = () => {
    if (stats === null || stats === undefined || days === null) return;
    const fileName = t('fileName', { title, first: days.firstDay, last: days.lastDay });
    saveCsvOnDevice(statsCsvText(stats, words), fileName.replace(/[\\/:*?"<>|]+/g, ' '));
  };
  return (
    <button
      type="button"
      className={buttonClassName({ variant: 'secondary' }, 'self-start')}
      aria-disabled={stats === null || stats === undefined || days === null}
      onClick={save}
    >
      <ActionIcon name="table" />
      {t('download')}
    </button>
  );
}
