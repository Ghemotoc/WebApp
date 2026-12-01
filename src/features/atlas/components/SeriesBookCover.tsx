/**
 * SeriesBookCover: a book's small cover in the series screens (story PREMIUM-2a; boards E39 and
 * E40). The uploaded cover when there is one, otherwise its drawn or automatic cover.
 * The title always sits beside it as text, so the cover is hidden from screen readers.
 * Who uses it: MakeSeriesDialog, SeriesBookRow. What it calls: StoryCoverArt and DrawnCover.
 */
import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import type { MyStory } from '@/features/writing/api/stories';

/**
 * Renders the cover.
 *
 * @param props.story - the writer's story
 * @param props.className - the width (and anything else) the screen gives it
 * @returns the cover
 */
export function SeriesBookCover({ story, className }: { story: MyStory; className: string }) {
  return (
    <StoryCoverArt
      story={story}
      className={className}
      drawn={
        <DrawnCover
          title={story.title}
          choice={resolveCoverChoice(story)}
          size="tile"
          isDecorative
          className={className}
        />
      }
    />
  );
}
