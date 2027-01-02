/**
 * EditorBarLayouts: the chapter's layout in the editor's bar, from 1024 px (board D05; LAYOUTS-1,
 * COOK-2a, COOK-QA; moved out of EditorBar in COOK-QA). Below 1024 px LayoutChoice does this job.
 *
 * Who uses it: EditorBar. What it calls: CompactSegments and Select; a pick goes to
 * useChapterLayout, which saves it.
 */
import { CompactSegments } from '@/components/ui/CompactSegments';
import { Select } from '@/components/ui/Select';
import { cn } from '@/lib/utils';

import type { ChapterLayout } from '../api/chapters';
import { MAXIMUM_SIDE_BY_SIDE_LAYOUTS, type ChapterLayoutState } from '../hooks/useChapterLayout';
import { useEditorTranslation } from '../registerEditorTranslations';

/** The written layouts in the boards' order: Prose, Poem, Play, Script (boards D05, D36). */
const barLayoutOrder: ChapterLayout[] = ['prose', 'poem', 'play', 'script'];

/**
 * The bar's layouts: the boards' four, then any other the chapter is offered (Recipe on
 * Non-fiction while the flag is on, COOK-2a), in the order offered.
 *
 * @param offered - the layouts the chapter may switch to (useChapterLayout)
 * @returns the layouts in the bar's order
 */
function barLayouts(offered: readonly ChapterLayout[]): ChapterLayout[] {
  const written = barLayoutOrder.filter((value) => offered.includes(value));
  const others = offered.filter((value) => !barLayoutOrder.includes(value));
  return [...written, ...others];
}

/**
 * Prose, Poem, Play and Script as the bar's small segmented track (boards D05, D36; LAYOUTS-1,
 * S1-E3-25). More than three names don't fit a small laptop, so under 1440 px they become one
 * drop-down (COOK-QA); CSS shows one of the two, and the other is hidden from everyone.
 *
 * @param props.layout - the chapter's layout and the ones it may switch to (useChapterLayout)
 * @returns the track, or the drop-down while the names don't fit
 */
export function EditorBarLayouts({ layout }: { layout: ChapterLayoutState }) {
  const { t } = useEditorTranslation();
  const options = barLayouts(layout.offered).map((value) => ({
    value,
    label: t(`layout.options.${value}`),
  }));
  const isTooManyForSmallLaptops = options.length > MAXIMUM_SIDE_BY_SIDE_LAYOUTS;
  return (
    <div className="shrink-0" aria-busy={layout.isSaving}>
      {isTooManyForSmallLaptops && (
        <div className="min-[1440px]:hidden">
          <Select
            id="chapter-layout-select"
            label={t('layout.label')}
            options={options}
            value={layout.layout}
            onChange={(value) => layout.change(value as ChapterLayout)}
          />
        </div>
      )}
      <div className={cn(isTooManyForSmallLaptops && 'hidden min-[1440px]:block')}>
        <CompactSegments<ChapterLayout>
          legend={t('layout.label')}
          name="chapter-layout"
          options={options}
          value={layout.layout}
          onChange={layout.change}
        />
      </div>
      {/* What the picked layout does, said once it changes (the bar shows no hint). */}
      <span className="sr-only" aria-live="polite">
        {t(`layout.hints.${layout.layout}`)}
      </span>
    </div>
  );
}
