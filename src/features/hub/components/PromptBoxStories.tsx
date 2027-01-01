/**
 * PromptBoxStories: the stories inside the box of this week's prompt (S1-E11-121, boards A21 and
 * A21c).
 *
 * How many stories there are, with "See 9 more" at the other end of the same line, then the covers:
 * the newest three from 600 px. On a phone every story stands in one row that swipes inside the
 * box, so the button isn't there (Sasha, DESIGN, 28 Dec 2026).
 * Who shows it: WeekPromptSection.
 */
import type { ShelfItem } from '@/components/ui/Shelf';
import { cn } from '@/lib/utils';

import { useHubTranslation } from '../registerHubTranslations';
import { usePromptBoxTranslation } from '../registerPromptBoxTranslations';

/** How many covers the box shows from 600 px; the others are in the row under it. */
export const storiesInBox = 3;

/**
 * The covers: one swiping row to the box's right edge on a phone, three equal columns from 600 px.
 * Between a phone and the two columns the covers stay about as wide as those of the rows below.
 */
const rowClasses =
  '-mr-5 flex snap-x list-none gap-4 overflow-x-auto overscroll-x-contain tmc-noscroll p-0 pr-5 min-[600px]:mr-0 min-[600px]:grid min-[600px]:grid-cols-3 min-[600px]:overflow-visible min-[600px]:pr-0';

/** What the stories in the box need. */
interface PromptBoxStoriesProps {
  /** The prompt's name, which names the list. */
  promptName: string;
  /** How many stories there are for this reader. */
  total: number;
  /** The cards that came, newest first. */
  items: ShelfItem[];
  /** True while the row under the box is open. */
  isOpen: boolean;
  /** The id of that row's place. */
  moreId: string;
  /** Opens or closes it. */
  onToggle: () => void;
}

/**
 * "See 9 more", or "Show fewer" while the row is open. It counts the covers the row holds, so it
 * never promises more than it opens.
 *
 * @returns the button, or nothing when the box already shows every story
 */
function SeeMoreButton(
  props: Pick<PromptBoxStoriesProps, 'items' | 'isOpen' | 'moreId' | 'onToggle'>,
) {
  const { t } = usePromptBoxTranslation();
  const moreCount = props.items.length - storiesInBox;
  if (moreCount <= 0) return null;
  return (
    <button
      type="button"
      aria-expanded={props.isOpen}
      aria-controls={props.moreId}
      onClick={props.onToggle}
      className="min-h-6 cursor-pointer type-meta font-semibold text-link underline underline-offset-[3px] hover:decoration-2 max-[599px]:hidden"
    >
      {props.isOpen ? t('showFewer') : t('seeMore', { count: moreCount })}
    </button>
  );
}

/**
 * Renders the line and the covers.
 *
 * @returns the box's second part
 */
export function PromptBoxStories(props: PromptBoxStoriesProps) {
  const { promptName, total, items } = props;
  const { t } = useHubTranslation();
  return (
    <div className="flex min-w-0 flex-col gap-3 min-[600px]:max-w-[520px]">
      <div className="flex min-h-6 items-center justify-between gap-3">
        <p className="m-0 type-meta text-on-card">{t('hub.spotlight.works', { count: total })}</p>
        <SeeMoreButton
          items={items}
          isOpen={props.isOpen}
          moreId={props.moreId}
          onToggle={props.onToggle}
        />
      </div>
      <ul aria-label={promptName} className={cn('m-0 [&_.type-meta]:text-on-card', rowClasses)}>
        {items.map((item, place) => (
          <li
            key={item.key}
            className={cn(
              'relative w-[120px] flex-none snap-start min-[600px]:w-auto min-[600px]:min-w-0',
              place >= storiesInBox && 'min-[600px]:hidden',
            )}
          >
            {item.content}
          </li>
        ))}
      </ul>
    </div>
  );
}
