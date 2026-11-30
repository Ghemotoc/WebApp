/**
 * StorySeriesLine: "Book 2 of The Salt Mine books" on a story page, linking to the reader's series
 * page (story PREMIUM-2a, board B20: "Each book's story page links here"). Nothing shows when the
 * story is in no series this reader may see.
 * Who uses it: StoryHeader (src/features/reading). What it calls: useStorySeriesLine →
 * story_series_line().
 */
import { Link } from 'react-router';

import { useStorySeriesLine } from '../hooks/useSeries';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/**
 * Renders the line.
 *
 * @param props.storySlug - the story's address
 * @returns the line, or nothing
 */
export function StorySeriesLine({ storySlug }: { storySlug: string }) {
  const { t } = useAtlasTranslation();
  const line = useStorySeriesLine(storySlug);
  if (line === null) return null;
  return (
    <p className="m-0 type-body text-ink-muted">
      {t('series.reader.line', { number: line.bookNumber })}{' '}
      <Link to={`/series/${line.seriesSlug}`} className="text-ink underline">
        {line.seriesName}
      </Link>
    </p>
  );
}
