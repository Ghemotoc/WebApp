/**
 * EditorChaptersColumn: the chapter editor's left column from 1024 px (board D05; NEWLOOK-7b).
 *
 * Top to bottom, as the board draws it in its 240 px column: the story's chapters
 * (WritingChapterList, "Chapters" with one row a chapter, the open one in the selected fill),
 * Add chapter as a quiet button the column's width with a plus, then the yellow Today box with
 * the words written today in big Literata ("Today · 412 · words written"). Manage chapters left
 * the column: the bar's back button opens it (docs/board-fixes.md, D05).
 * Each finished save reads the list again, so a new title shows at once (S1-E3-22).
 * Who uses it: ChapterEditorPage. What it calls: WritingChapterList (Story Atlas),
 * NewChapterButton and useWordsToday.
 */
import { useQueryClient } from '@tanstack/react-query';
import { useEffect } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { unitContext, type ChapterUnit } from '@/lib/chapter-kinds';
import { chapterProgressQueryKey } from '@/features/atlas/api/chapterPlans';
import { WritingChapterList } from '@/features/atlas/components/WritingChapterList';
import { useSession } from '@/features/auth/hooks/useSession';

import type { SaveState } from '../hooks/useAutosave';
import { useWordsToday } from '../hooks/useWordsToday';
import { useEditorTranslation } from '../registerEditorTranslations';

import { NewChapterButton } from './NewChapterButton';

/** What the column needs. */
export interface EditorChaptersColumnProps {
  storySlug: string;
  chapterCode: string;
  /** The save's state: each finished save reads today's words again. */
  saveState: SaveState;
  /** "poem" in a book of poems (board D15: "Poems", "Add poem"), else "chapter". */
  unit: ChapterUnit;
}

/** When the last save landed, as a number that changes with each save; -1 before the first. */
function saveMoment(saveState: SaveState): number {
  return saveState.kind === 'saved' ? saveState.at.getTime() : -1;
}

/**
 * Reads the chapter list again after each save: the list names every chapter and counts its words,
 * and a list read when the page opened still said "Untitled" after the title was saved.
 *
 * @param storySlug - the story's address
 * @param savedAt - the last save's moment (saveMoment())
 */
function useListAfterSaves(storySlug: string, savedAt: number) {
  const queryClient = useQueryClient();
  const { userId } = useSession();
  useEffect(() => {
    if (savedAt === -1) return;
    void queryClient.invalidateQueries({ queryKey: chapterProgressQueryKey(userId, storySlug) });
  }, [queryClient, userId, storySlug, savedAt]);
}

/** The yellow Today box: the words written today (kit .edtoday). */
function EditorTodayBox({ saveState }: { saveState: SaveState }) {
  const { t, i18n } = useEditorTranslation();
  const words = useWordsToday(saveMoment(saveState));
  if (words === null) return null;
  return (
    <section
      aria-labelledby="editor-today-heading"
      className="rounded-card bg-card-yellow p-5 text-on-card"
    >
      <h2 id="editor-today-heading" className="eyebrow m-0 text-on-card">
        {t('today.heading')}
      </h2>
      <p className="m-0 mt-1 type-title">{new Intl.NumberFormat(i18n.language).format(words)}</p>
      <p className="m-0 type-body">{t('today.words', { count: words })}</p>
    </section>
  );
}

/**
 * Renders the column.
 *
 * @returns the chapter list with Add chapter, and the Today box
 */
export function EditorChaptersColumn(props: EditorChaptersColumnProps) {
  const { t } = useEditorTranslation();
  useListAfterSaves(props.storySlug, saveMoment(props.saveState));
  return (
    <div className="hidden min-w-0 flex-col gap-4 lg:flex">
      <WritingChapterList
        slug={props.storySlug}
        openChapterCode={props.chapterCode}
        unit={props.unit}
        footer={
          // S1-E17-24: a new chapter from the list is an ordinary draft chapter.
          <NewChapterButton
            slug={props.storySlug}
            label={t('addChapter', unitContext(props.unit))}
            icon={<ActionIcon name="plus" size={16} />}
            variant="secondary"
            className="w-full"
          />
        }
      />
      <EditorTodayBox saveState={props.saveState} />
    </div>
  );
}
