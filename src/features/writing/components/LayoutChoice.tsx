/**
 * LayoutChoice: "Layout" with Prose, Play and Poem (and Recipe and How-to on Non-fiction) over
 * the editor's paper, below 1024 px; from there EditorBarLayouts does this job in the bar
 * (LAYOUTS-1; boards D14-EditorPlay and D15-EditorPoem: "Layout" beside a three-way choice on the
 * line with "Chapter 16"; it replaces MUST-2's Poem button in the formatting bar).
 *
 * A radio group (SegmentedControl): arrow keys move between the three, a screen reader hears
 * "Layout, Play, 2 of 3", and the hint under it (for screen readers) says what the picked layout
 * does. The word "Layout" beside the track is drawn for sight only; the group's own name is the
 * same word. While a change saves the group is busy; a failed change shows its notice above the
 * paper (ChapterEditorPage).
 * With five layouts on offer the track no longer fits a phone ("How-to" broke over two lines), so
 * they become a small drop-down like Kind beside it (COOK-QA).
 * Who uses it: EditorPaper (the state comes from useChapterLayout, through ChapterEditorPage).
 * What it calls: SegmentedControl or Select.
 */
import { useId } from 'react';

import { SegmentedControl } from '@/components/ui/SegmentedControl';
import { Select } from '@/components/ui/Select';

import type { ChapterLayout } from '../api/chapters';
import { MAXIMUM_SIDE_BY_SIDE_LAYOUTS, type ChapterLayoutState } from '../hooks/useChapterLayout';
import { useEditorTranslation } from '../registerEditorTranslations';

/**
 * Renders the choice.
 *
 * @param props - useChapterLayout's answer
 * @returns the visible "Layout" word with the choice, and its hint for screen readers
 */
export function LayoutChoice({ layout, offered, change, isSaving }: ChapterLayoutState) {
  const { t } = useEditorTranslation();
  const id = useId();
  const options = offered.map((value) => ({ value, label: t(`layout.options.${value}`) }));
  return (
    <div className="flex flex-wrap items-center gap-2" aria-busy={isSaving}>
      {offered.length > MAXIMUM_SIDE_BY_SIDE_LAYOUTS ? (
        <Select
          id={`chapter-layout-${id}`}
          label={t('layout.label')}
          isLabelVisible
          size="sm"
          options={options}
          value={layout}
          onChange={(value) => change(value as ChapterLayout)}
        />
      ) : (
        <>
          <span aria-hidden="true" className="type-meta text-ink-muted">
            {t('layout.label')}
          </span>
          <SegmentedControl<ChapterLayout>
            legend={t('layout.label')}
            isLegendVisible={false}
            name={`chapter-layout-${id}`}
            options={options}
            value={layout}
            onChange={change}
          />
        </>
      )}
      <span className="sr-only" aria-live="polite">
        {t(`layout.hints.${layout}`)}
      </span>
    </div>
  );
}
