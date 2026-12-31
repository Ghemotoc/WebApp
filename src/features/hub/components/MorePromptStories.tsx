/**
 * MorePromptStories: the rest of this week's stories, in one row under the box, once "See 9 more"
 * was pressed (S1-E11-121, board A21c).
 *
 * "9 more stories" at the left, Previous and Next at the right while the row is wider than its
 * place, then the covers in the size of every other row. Phones don't have it.
 * Who shows it: WeekPromptSection. What it calls: ShelfRow, ShelfArrows and useShelfScroll.
 */
import { useRef } from 'react';

import type { ShelfItem } from '@/components/ui/Shelf';
import { ShelfArrows } from '@/components/ui/ShelfArrows';
import { ShelfRow } from '@/components/ui/ShelfRow';
import { useShelfScroll } from '@/components/ui/useShelfScroll';

import { usePromptBoxTranslation } from '../registerPromptBoxTranslations';

/**
 * Renders the row.
 *
 * @param props.promptName - the prompt's name, for the names of the row and its arrows
 * @param props.items - the cards the box doesn't show, newest first
 * @returns the line and the covers
 */
export function MorePromptStories(props: { promptName: string; items: ShelfItem[] }) {
  const { promptName, items } = props;
  const { t } = usePromptBoxTranslation();
  const rowRef = useRef<HTMLDivElement>(null);
  const { state, scrollByPage } = useShelfScroll(rowRef);
  return (
    <div className="flex min-w-0 flex-col gap-3">
      <div className="flex min-h-9 items-center justify-between gap-3">
        <p className="m-0 type-meta text-ink-muted">{t('moreStories', { count: items.length })}</p>
        {state.overflows && (
          <ShelfArrows
            rowTitle={promptName}
            isBackDisabled={state.atStart}
            isForwardDisabled={state.atEnd}
            onScroll={scrollByPage}
          />
        )}
      </div>
      <ShelfRow rowRef={rowRef} title={promptName} items={items} />
    </div>
  );
}
