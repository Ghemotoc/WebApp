/**
 * KindChoice: "Kind" with a drop-down of what the chapter is, at the top of the editor's paper
 * beside Layout (bundle CHAPTER-KINDS; Robert, 30 Nov 2026: "Add them all and let people choose on
 * the side what they want this to be").
 *
 * Chapter is the only numbered kind; a Prologue, an Epilogue, a Foreword and the rest are named
 * instead, and chapter one stays chapter one after them. The drop-down is the shared Select, so a
 * keyboard and a screen reader work as usual; while a change saves the choice is busy, and a failed
 * change shows its notice above the paper (ChapterEditorPage). A chapter of a translation follows
 * its original, so the choice isn't drawn there (the translation editor has its own page).
 * Who uses it: EditorPaper (the state comes from useChapterKind, through ChapterEditorPage).
 * What it calls: Select, and chapterKindName() in src/lib/chapter-kinds.ts.
 */
import { useId } from 'react';

import { Select } from '@/components/ui/Select';
import { chapterKindName, chapterKindOf, chapterKinds } from '@/lib/chapter-kinds';

import type { ChapterKindState } from '../hooks/useChapterKind';
import { useEditorTranslation } from '../registerEditorTranslations';

/**
 * Renders the choice.
 *
 * @param props - useChapterKind's answer, and whether the label sits above
 * @returns the labelled drop-down
 */
export function KindChoice({
  kind,
  change,
  isSaving,
  isStacked = false,
}: ChapterKindState & {
  /** True in Chapter settings (board D05): the label above a full-size drop-down. */
  isStacked?: boolean;
}) {
  const { t } = useEditorTranslation();
  const id = useId();
  const options = chapterKinds.map((value) => ({ value, label: chapterKindName(t, value) }));
  return (
    <div className="flex items-center gap-2" aria-busy={isSaving}>
      <Select
        id={`chapter-kind-${id}`}
        label={t('kind.label')}
        isLabelVisible
        isLabelAbove={isStacked}
        size={isStacked ? undefined : 'sm'}
        options={options}
        value={kind}
        onChange={(value) => change(chapterKindOf(value))}
      />
    </div>
  );
}
