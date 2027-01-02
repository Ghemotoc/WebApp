/**
 * EditorPaper: the white paper the writer types on (board D05, user story 5.5; NEWLOOK-7b).
 *
 * Top to bottom, as the board draws it (kit .edpaper): the formatting bar across the top over a
 * hairline (passed in as `toolbar`), then the chapter's title in Literata 600 48/52 (its label
 * "Chapter title" is for screen readers only), the text 24 px below in Literata 20/34, and the
 * foot over a hairline: "1,240 words · 6 min read" at the left and the paper's type, "Literata ·
 * 20 px", at the right. The paper is white with the line edge and a 16 px corner, at least 888 px
 * tall from 1024 px, 48 px above and 96 px beside the words inside (32 and 16 below 1024 px); at
 * night it is #141416 (--editor-paper). Poems keep their lines and stanzas through `.tmc-poem`
 * (MUST-2). The save shows in the editor's bar (EditorBar).
 * Below 1024 px "Chapter 16", Kind and Layout sit over the title (`hasChoices`); from 1024 px
 * Layout is in the bar and Kind in Chapter settings (EditorSettingsColumn).
 * Footnotes (BOOKS-D05b, board D13): the open note's box sits in the text area, under its number,
 * the chapter's notes are listed under the text ("Notes"), and the foot counts them ("1 note";
 * their words stay out of the word count).
 * A play (LAYOUTS-2, board D14): the text takes the play's look (`.tmc-play`: names beside their
 * lines, stacked on phones), the block with the caret has its tag in the margin (PlayBlockTag),
 * names are suggested under the name being typed (PlayNameSuggestions), and the foot counts lines
 * and directions too ("412 words · 7 lines · 2 directions").
 * A poem (LAYOUTS-4, board D15): a faint dashed line marks each gap between stanzas while writing
 * (`.tmc-chapter-text--editor.tmc-poem`), a centred poem is centred on the paper too
 * (`tmc-poem--centre`), and the foot counts lines and stanzas ("84 words · 11 lines · 3 stanzas").
 * A recipe (COOK-2a, board K04) or a how-to (COOK-3a, board K02): its boxes (`recipeEditor`) take
 * the text's place under the title; the text area stays mounted but hidden, so switching back to Prose loads the words
 * into the same editor.
 * Who uses it: ChapterEditorPage. What it calls: TipTap's EditorContent, minutesForWords,
 * FootnoteNotePanel, EditorFootnoteList, KindChoice, LayoutChoice, PlayBlockTag and
 * PlayNameSuggestions.
 */
import { EditorContent, type Editor } from '@tiptap/react';
import { useRef, type ReactNode, type RefObject } from 'react';

import { minutesForWords } from '@/features/reading/lib/chapterEndLine';
import { chapterHeading, unitContext, type ChapterUnit } from '@/lib/chapter-kinds';
import { languageAttributes } from '@/lib/text-direction';
import { MAXIMUM_CHAPTER_TITLE_LENGTH } from '@/schemas/chapter';
import { TitleLimitLine } from '@/components/ui/TitleLimitLine';

import type { ChapterKindState } from '../hooks/useChapterKind';
import type { ChapterLayoutState } from '../hooks/useChapterLayout';
import { titlePromptKey } from '../lib/chapterTitlePrompt';
import type { FootnoteEditing } from '../hooks/useFootnoteEditing';
import type { PoemAlignment } from '../api/chapters';
import type { PlayCaret } from '../hooks/usePlayCaret';
import type { ScriptCaret } from '../hooks/useScriptCaret';
import type { EditorNode } from '../lib/chapterMarkdown';
import type { ScriptCounts } from '../lib/scriptDocument';
import { EditingChapterContext } from '../lib/editingChapter';
import { poemCounts, type PoemCounts } from '../lib/poemCommands';
import { useEditorTranslation } from '../registerEditorTranslations';

import { EditorFootnoteList } from './EditorFootnoteList';
import { FootnoteNotePanel } from './FootnoteNotePanel';
import { KindChoice } from './KindChoice';
import { LayoutChoice } from './LayoutChoice';
import { PlayBlockTag } from './PlayBlockTag';
import { PlayNameSuggestions } from './PlayNameSuggestions';

/** What the paper needs. */
export interface EditorPaperProps {
  chapterId: string;
  /** "poem" in a book of poems, whose title field says "Poem title" (S1-E3-19). */
  unit: ChapterUnit;
  title: string;
  onTitleChange: (value: string) => void;
  /** Leaving the title saves at once, as leaving the text does. */
  onTitleBlur: () => void;
  editor: Editor | null;
  /** The chapter's layout and its change (useChapterLayout). */
  layout: ChapterLayoutState;
  /** The chapter's kind and its change (useChapterKind, CHAPTER-KINDS). */
  kind: ChapterKindState;
  /** How a poem's lines sit (usePoemAlignment), read only while the layout is Poem. */
  poemAlignment: PoemAlignment;
  wordCount: number;
  /** The formatting bar, drawn across the top of the paper (EditorToolbarDock). */
  toolbar: ReactNode;
  /** The started timer's row between the bar and the text (TimerRow, S1-E3-30). */
  timerRow?: ReactNode;
  /** True below 1024 px: "Chapter 16", Kind and Layout sit over the title. */
  hasChoices: boolean;
  /** The chapter's footnotes and the open note (useFootnoteEditing). */
  footnotes: FootnoteEditing;
  /** The play's caret and counts (usePlayCaret), read only while the layout is Play. */
  playCaret: PlayCaret;
  /** The script's caret and counts (useScriptCaret), read only while the layout is Script. */
  scriptCaret: ScriptCaret;
  /**
   * The story's language: the title and the text carry it, and turn right to left for Hebrew,
   * Yiddish, Arabic or Persian (RTL-1), while the paper's own labels keep the interface's way.
   */
  language: string;
  /** The boxes of a Recipe or How-to (RecipeFieldsEditor, HowToFieldsEditor), or null for text. */
  recipeEditor?: ReactNode;
}

/** What the foot's count line needs. */
interface WordCountLineProps {
  wordCount: number;
  /** The chapter's footnotes, counted on the line (board D13: "1 note"). */
  noteCount: number;
  /** A play's lines and directions, or null for prose and poems. */
  playCounts: { lines: number; directions: number } | null;
  /** A script's scenes and lines, or null for every other layout (S1-E3-25). */
  scriptCounts: ScriptCounts | null;
  /** A poem's lines and stanzas, or null for prose and plays (LAYOUTS-4). */
  poemCounts: PoemCounts | null;
}

/**
 * The foot's count line: the words and the minutes to read (board D05: "1,240 words · 6 min
 * read"), "1 note" while the chapter has notes (board D13), a play's lines and
 * directions (board D14: "412 words · 7 lines · 2 directions") and a poem's lines and stanzas
 * (board D15: "84 words · 11 lines · 3 stanzas").
 */
function WordCountLine(props: WordCountLineProps) {
  const { wordCount, noteCount, playCounts, scriptCounts, poemCounts } = props;
  const { t, i18n } = useEditorTranslation();
  // "1,240 words": the number with the language's own separators.
  const formatted = new Intl.NumberFormat(i18n.language).format(wordCount);
  const parts = [t('paper.words', { count: wordCount, formatted })];
  if (playCounts !== null) {
    parts.push(t('play.lines', { count: playCounts.lines }));
    parts.push(t('play.directions', { count: playCounts.directions }));
  }
  if (scriptCounts !== null) {
    parts.unshift(t('script.count'));
    parts.push(t('script.scenes', { count: scriptCounts.scenes }));
    parts.push(t('script.lines', { count: scriptCounts.lines }));
  }
  if (poemCounts !== null) {
    parts.push(t('poem.lines', { count: poemCounts.lines }));
    parts.push(t('poem.stanzas', { count: poemCounts.stanzas }));
  }
  // Board D05: prose and scripts add the minutes a reader needs, as the reader counts them.
  if (playCounts === null && poemCounts === null) {
    parts.push(t('paper.minutes', { count: minutesForWords(wordCount) }));
  }
  // Board D13: the notes are counted at the end; their words aren't in the word count.
  if (noteCount > 0) parts.push(t('footnote.notes', { count: noteCount }));
  return <span className="type-meta text-ink-muted">{parts.join(' · ')}</span>;
}

/** A script's tag beside the line with the caret, saying what Enter does (S1-E3-25). */
function ScriptTag(props: {
  editor: Editor;
  caret: ScriptCaret;
  containerRef: RefObject<HTMLDivElement | null>;
}) {
  const { t } = useEditorTranslation();
  const words = props.caret.kind === null ? '' : t(`script.tags.${props.caret.kind}`);
  return <PlayBlockTag {...props} words={words} />;
}

/** A play's tag beside the block with the caret and the names suggested under a name. */
function PlayOverlays(props: {
  editor: Editor;
  caret: PlayCaret;
  containerRef: RefObject<HTMLDivElement | null>;
}) {
  const { t } = useEditorTranslation();
  return (
    <>
      <PlayBlockTag
        {...props}
        words={props.caret.kind === null ? '' : t(`play.tags.${props.caret.kind}`)}
      />
      <PlayNameSuggestions {...props} />
    </>
  );
}

/** The text area's classes for the layout: a poem's lines (centred or not), a play's or a script's. */
function layoutClass(props: EditorPaperProps): string {
  const layout = props.layout.layout;
  if (layout === 'poem') {
    return props.poemAlignment === 'centre' ? 'tmc-poem tmc-poem--centre' : 'tmc-poem';
  }
  if (layout === 'play') return 'tmc-play';
  if (layout === 'script') return 'tmc-script';
  return '';
}

/** Below 1024 px: "Chapter 16" with Kind and Layout over the title. */
function PaperChoices(props: EditorPaperProps) {
  const { t } = useEditorTranslation();
  return (
    <div className="mb-4 flex flex-wrap items-center justify-between gap-2">
      <p className="m-0 type-meta text-ink-muted">
        {chapterHeading(t, { kind: props.kind.kind, kindNumber: props.kind.numberAsChapter })}
      </p>
      <div className="flex flex-wrap items-center gap-4">
        <KindChoice {...props.kind} />
        <LayoutChoice {...props.layout} />
      </div>
    </div>
  );
}

/**
 * The chapter's title: a plain field in the story's own language and direction (RTL-1).
 *
 * @returns the hidden label and the title field
 */
function ChapterTitleField(props: EditorPaperProps) {
  const { t } = useEditorTranslation();
  return (
    <>
      <label htmlFor="chapter-title" className="sr-only">
        {t('titleLabel', unitContext(props.unit))}
      </label>
      <input
        id="chapter-title"
        type="text"
        value={props.title}
        maxLength={MAXIMUM_CHAPTER_TITLE_LENGTH}
        autoComplete="off"
        aria-describedby="chapter-title-limit"
        {...languageAttributes(props.language)}
        onChange={(event) => props.onTitleChange(event.target.value)}
        onBlur={props.onTitleBlur}
        // A grey "Chapter title" while it is empty, so a writer sees where the title goes
        // (Robert, 13 Dec 2026); a recipe asks for the dish, a how-to for the project (COOK-4f).
        placeholder={t(titlePromptKey(props.layout.layout), unitContext(props.unit))}
        className="tmc-editor-title min-h-11 w-full border-0 bg-transparent p-0 text-ink-heading placeholder:text-ink-muted"
      />
      {/* TITLES-1: says why the field stopped, only once the title is 200 characters long. */}
      <TitleLimitLine
        id="chapter-title-limit"
        value={props.title}
        maximum={MAXIMUM_CHAPTER_TITLE_LENGTH}
      />
    </>
  );
}

/**
 * The grey prompt behind an empty text, lined up with the text's own column (max 680 px,
 * useChapterEditor). A play draws its own "Name" prompt, so it shows none. It is hidden from
 * screen readers: the field's name already says what goes there.
 *
 * @param props.editor - the chapter's editor, or null while it starts
 * @param props.isPlay - true in a play
 * @returns the prompt, or nothing once there is text
 */
function EmptyTextPrompt({ editor, isPlay }: { editor: Editor | null; isPlay: boolean }) {
  // A script's empty first line is a line with its own tag, so it shows no prose prompt either.
  const { t } = useEditorTranslation();
  if (editor === null || isPlay || !editor.isEmpty) return null;
  return (
    <p
      aria-hidden="true"
      className="pointer-events-none absolute inset-x-0 top-0 m-0 mx-auto max-w-[680px] text-ink-muted"
    >
      {t('bodyPlaceholder')}
    </p>
  );
}

/** What floats over the text: the open footnote's box and a play's or a script's tag. */
function TextOverlays(
  props: EditorPaperProps & { editor: Editor; containerRef: RefObject<HTMLDivElement | null> },
) {
  const { editor, containerRef } = props;
  const layout = props.layout.layout;
  return (
    <>
      <FootnoteNotePanel editor={editor} footnotes={props.footnotes} containerRef={containerRef} />
      {layout === 'play' && (
        <PlayOverlays editor={editor} caret={props.playCaret} containerRef={containerRef} />
      )}
      {layout === 'script' && (
        <ScriptTag editor={editor} caret={props.scriptCaret} containerRef={containerRef} />
      )}
    </>
  );
}

/** The title, the text with its notes and overlays: the paper's middle. */
function PaperText(props: EditorPaperProps) {
  // The text area, where the open note's box is placed under its number.
  const textAreaRef = useRef<HTMLDivElement>(null);
  const isPlay = props.layout.layout === 'play';
  const isScript = props.layout.layout === 'script';
  const isPoem = props.layout.layout === 'poem' && props.editor !== null;
  // COOK-2a: a recipe shows its boxes; the text stays mounted, hidden, for the switch back.
  const recipeEditor = props.recipeEditor ?? null;
  return (
    <div className="flex-1 px-4 py-8 sm:px-8 lg:px-12 lg:pt-12 xl:px-24">
      {props.hasChoices && <PaperChoices {...props} />}
      <ChapterTitleField {...props} />
      {/* A recipe's photos belong to the chapter too (S1-E3-14). */}
      <EditingChapterContext value={props.chapterId}>{recipeEditor}</EditingChapterContext>
      <div
        ref={textAreaRef}
        hidden={recipeEditor !== null}
        // A play's text keeps the board's own type and its 148 px name column (D14), and a poem its
        // 22 px poem titles (D15), so the look check leaves them out, as it leaves out the
        // reader's story text.
        data-story-text={isPlay || isPoem || isScript ? '' : undefined}
        {...languageAttributes(props.language)}
        className={`tmc-chapter-text tmc-chapter-text--editor relative mt-6 ${layoutClass(props)}`}
      >
        {/* The blocks inside the text (pictures, cards) read the chapter from here (GAPS-8). */}
        {/* A grey "Start writing here…" while the text is empty (Robert, 13 Dec 2026). */}
        <EmptyTextPrompt editor={props.editor} isPlay={isPlay || isScript} />
        <EditingChapterContext value={props.chapterId}>
          <EditorContent editor={props.editor} />
        </EditingChapterContext>
        {props.editor !== null && (
          <TextOverlays {...props} editor={props.editor} containerRef={textAreaRef} />
        )}
      </div>
      {recipeEditor === null && <EditorFootnoteList footnotes={props.footnotes} />}
    </div>
  );
}

/**
 * Renders the paper.
 *
 * @returns the paper with the formatting bar, the title, the text and the foot
 */
export function EditorPaper(props: EditorPaperProps) {
  const { t } = useEditorTranslation();
  const isPlay = props.layout.layout === 'play';
  const isScript = props.layout.layout === 'script';
  const isPoem = props.layout.layout === 'poem' && props.editor !== null;
  return (
    <div className="flex flex-col rounded-card border border-border bg-editor-paper text-ink lg:min-h-[888px]">
      {props.toolbar}
      {props.timerRow}
      <PaperText {...props} />
      <div className="flex flex-wrap justify-between gap-4 border-t border-hairline px-6 py-3">
        <WordCountLine
          wordCount={props.wordCount}
          noteCount={props.footnotes.footnotes.length}
          playCounts={isPlay ? props.playCaret.counts : null}
          scriptCounts={isScript ? props.scriptCaret.counts : null}
          poemCounts={isPoem ? poemCounts(props.editor?.getJSON() as EditorNode) : null}
        />
        <span className="type-meta text-ink-muted">{t('paper.typeface')}</span>
      </div>
    </div>
  );
}
