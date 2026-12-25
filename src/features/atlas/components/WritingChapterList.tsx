/**
 * WritingChapterList: the story's chapters on the left of the chapter editor (stories S1-E17-23:
 * "the chapter list on the left, the chapter on the right"; S1-E17-26: each chapter's progress
 * shows in the chapter list; board D05, NEWLOOK-7b).
 *
 * As board D05 draws it: "Chapters" in the eyebrow type, then one row a chapter, "4 · Between
 * floors" (a prologue, an interlude or an epilogue is named instead of numbered: "Prologue ·
 * Before"), each row a link to its editor, 44 px tall with a 12 px corner. The open one takes the
 * selected fill (Revolver by day) and is marked aria-current. A chapter with a target adds its
 * words against it under its name ("240 / 1,500 words", S1-E17-26; the board's chapters have no
 * target, docs/board-fixes.md). A small tag at the row's end says what sets a chapter apart:
 * "Play" or "Poem" for a chapter laid out that way (board D14: "5 · Two voices  Play"), else
 * "Draft" for a draft that isn't the open one (board D15: "Poem 8 · Untitled  Draft"); the open
 * row and the published ones carry none (board D05). The caller adds Add chapter underneath. No card around it: the
 * list sits on the page. Hidden in focus mode and below 1024 px.
 * Who uses it: ChapterEditorPage (src/features/writing). What it calls: useChapterProgress.
 */
import type { ReactNode } from 'react';
import { Link } from 'react-router';

import { unitContext, type ChapterUnit } from '@/lib/chapter-kinds';
import { cn } from '@/lib/utils';

import type { ChapterProgress } from '../api/chapterPlans';
import { useChapterProgress } from '../hooks/useChapterProgress';
import { chapterNumbers } from '../lib/boardColumns';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** What the list needs. */
export interface WritingChapterListProps {
  slug: string;
  openChapterCode: string;
  /** What sits under the list (Add chapter), from the writing feature. */
  footer: ReactNode;
  /** "poem" in a book of poems (board D15: "Poems", "Poem 7 · Radiator hymn"), else "chapter". */
  unit?: ChapterUnit;
}

/**
 * The small tag at a row's end: the layout for a play or a poem, else "Draft" for a draft that
 * isn't open, else none (boards D05, D14, D15).
 *
 * @returns the tag's key in atlas.json, or null
 */
function rowTagKey(chapter: ChapterProgress, isOpen: boolean, unit: ChapterUnit): string | null {
  // In a book of poems every part is a poem, so only a play stands out (board D15).
  const isPoemOfAPoemBook = chapter.layout === 'poem' && unit === 'poem';
  if ((chapter.layout === 'play' || chapter.layout === 'poem') && !isPoemOfAPoemBook) {
    return `chapterPlan.rowTags.${chapter.layout}`;
  }
  if (chapter.status === 'draft' && !isOpen) return 'chapterPlan.rowTags.draft';
  return null;
}

/** The tag itself, white on the open row and muted on the others; nothing when there is none. */
function RowTag({ tagKey, isOpen }: { tagKey: string | null; isOpen: boolean }) {
  const { t } = useAtlasTranslation();
  if (tagKey === null) return null;
  return (
    <span
      className={cn(
        'shrink-0 type-meta font-normal',
        // The open row is dark, and type-meta brings its own grey, so it names its white.
        isOpen ? 'text-chip-on-text' : 'text-ink-muted',
      )}
    >
      {t(tagKey)}
    </span>
  );
}

/** One chapter's row: "4 · Between floors", with its words against its target when it has one. */
function ChapterLine({
  slug,
  chapter,
  number,
  isOpen,
  unit,
}: {
  slug: string;
  chapter: ChapterProgress;
  unit: ChapterUnit;
  /** Its number among the story's chapters of the type "chapter" (lib/boardColumns.ts). */
  number: number | undefined;
  isOpen: boolean;
}) {
  const { t, i18n } = useAtlasTranslation();
  const numbers = new Intl.NumberFormat(i18n.language);
  const name = chapter.title === '' ? t('chapterPlan.untitled') : chapter.title;
  // Step 1: the lead, the chapter's number or its kind's name (CHAPTER-KINDS).
  const lead = t(`chapterPlan.rowKinds.${chapter.kind}`, {
    number: number ?? chapter.position,
    defaultValue: String(number ?? chapter.position),
    ...unitContext(unit),
  });
  // Step 2: the words against the target, only for a chapter that has one (S1-E17-26).
  const wordsLine =
    chapter.wordTarget === null
      ? null
      : t('chapterPlan.wordsOfTarget', {
          words: numbers.format(chapter.wordCount),
          target: numbers.format(chapter.wordTarget),
        });
  const tagKey = rowTagKey(chapter, isOpen, unit);
  return (
    <li>
      <Link
        to={`/write/s/${slug}/c/${chapter.code}`}
        aria-current={isOpen ? 'page' : undefined}
        className={cn(
          'flex min-h-11 flex-col justify-center rounded-field px-3 py-2 type-body text-ink no-underline',
          isOpen ? 'bg-chip-on font-semibold text-chip-on-text' : 'hover:bg-tint',
        )}
      >
        <span className="flex items-baseline gap-2">
          <span className="min-w-0 flex-1 break-words">
            {t('chapterPlan.rowName', { lead, name })}
          </span>
          <RowTag tagKey={tagKey} isOpen={isOpen} />
        </span>
        {wordsLine !== null && (
          <span
            className={cn('type-meta font-normal', isOpen ? 'text-chip-on-text' : 'text-ink-muted')}
          >
            {wordsLine}
          </span>
        )}
      </Link>
    </li>
  );
}

/**
 * Renders the list.
 *
 * @returns the labelled navigation with every chapter and the footer
 */
export function WritingChapterList({
  slug,
  openChapterCode,
  footer,
  unit = 'chapter',
}: WritingChapterListProps) {
  const { t } = useAtlasTranslation();
  const { chapters } = useChapterProgress(slug);
  // Only chapters of the type "chapter" are numbered, as on the storyline board (S1-E17-19).
  const numbers = chapterNumbers(chapters ?? []);
  return (
    <nav aria-label={t('chapterPlan.listLabel')} className="flex min-w-0 flex-col">
      <h2 className="eyebrow m-0">{t('chapterPlan.listHeading', unitContext(unit))}</h2>
      <ol className="m-0 mt-2 mb-3 flex list-none flex-col p-0">
        {(chapters ?? []).map((chapter) => (
          <ChapterLine
            key={chapter.code}
            slug={slug}
            chapter={chapter}
            number={numbers.get(chapter.code)}
            isOpen={chapter.code === openChapterCode}
            unit={unit}
          />
        ))}
      </ol>
      {footer}
    </nav>
  );
}
