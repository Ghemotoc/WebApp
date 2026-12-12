/**
 * CoverCaption: the title and the writer under a story's cover (canvas V91, Robert, 12 Dec 2026:
 * "we should have those labels back"; kit `.capt`).
 *
 * Every cover that stands for a story shows two lines under it: the title (Inter 600 15/20, or
 * 13/18 under a cover narrower than 110 px) and the writer (13/18, muted): the pen name, else
 * @username, as the database's display_name already gives it, and a classic's author. Both wrap
 * and are never cut. A third muted line only where a board draws one (a finished bookshelf book).
 * The caption sits inside the cover's link, so cover, title and writer are one link.
 * Who uses it: LandingCovers, JoinPromptCovers, BookshelfBook. What it calls: nothing.
 */
import { cn } from '@/lib/utils';

/**
 * Renders the caption.
 *
 * @param props.title - the story's title
 * @param props.writer - the writer's pen name or @username (a classic: the author)
 * @param props.extra - an optional third line, such as "Finished"
 * @param props.isSmall - true under covers narrower than 110 px: the smaller title
 * @returns the two (or three) lines
 */
export function CoverCaption(props: {
  title: string;
  writer: string;
  extra?: string;
  isSmall?: boolean;
}) {
  return (
    <span className="mt-2 block min-w-0 text-left">
      <span
        className={cn(
          'block wrap-anywhere text-ink-heading',
          props.isSmall === true ? 'type-meta font-semibold' : 'type-label',
        )}
      >
        {props.title}
      </span>
      {/* A space between the lines, so the link's name reads "Title @writer", not "Title@writer". */}{' '}
      <span className="block type-meta wrap-anywhere text-ink-muted">{props.writer}</span>{' '}
      {props.extra !== undefined && props.extra !== '' && (
        <span className="block type-meta wrap-anywhere text-ink-muted">{props.extra}</span>
      )}
    </span>
  );
}
