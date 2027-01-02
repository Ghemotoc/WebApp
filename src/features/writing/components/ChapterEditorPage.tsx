/**
 * ChapterEditorPage: the chapter editor (story S1-E3-02a; board D05, user story 5.5).
 *
 * Who shows it: the router, at /write/s/:storySlug/c/:chapterCode; "Create and write chapter
 * one" (NewStoryPage), Manage chapters and the cards on the Write page lead here.
 * What it shows, as board D05 draws it at 1440 px (NEWLOOK-7b): the editor's own 64 px lilac bar
 * in place of the website's top bar (Back to the chapters with the story's title, "Chapter 4 ·
 * Draft · Saved", the Layout, Focus mode, Compare versions after a conflict, Preview, Schedule and
 * Publish chapter; EditorBar), then three columns on the Isabelline ground: the chapter list with
 * Add chapter and the yellow Today box on the left (EditorChaptersColumn), the white paper with the
 * formatting bar across its top in the middle (EditorPaper, EditorToolbarDock), and Chapter
 * settings, the readers waiting, a play's or a poem's panel and the folded plan on the right
 * (EditorSettingsColumn). Focus mode hides everything but the bar and the paper.
 * Below 1024 px: header A only (Back, the chapter, the save and Publish), no tab bar, the
 * formatting bar floating above the keyboard and the plan as a sheet from the bottom.
 * Publish opens the publish panel (PublishPanel, S1-E3-03; its own design is D06) in a sheet.
 * Deep links: "?preview" opens the preview and "?publish" the publish panel, as Manage chapters'
 * More menu asks (board D03).
 * What it calls: useChapterDraft (the chapter, owner only), useDeviceDraft (the copy kept on this
 * device, S1-E3-02b), useChapterEditor (TipTap; pasted HTML cleaned), useAutosave (half a second
 * after typing stops, on blur, and every 10 seconds after a failure → save_chapter_draft();
 * offline keeps; conflicts), useMyStories (story details), CompareVersionsDialog (after a
 * conflict), useChapterPublishing with PublishPanel and ChapterPreviewDialog (S1-E3-03).
 * Errors: a chapter that isn't the writer's shows "We can't find this chapter on this account"; a
 * failed load shows the plain message; a save the writer must act on shows above the paper
 * (SaveStatus), a failed one says "Not saved yet. Trying again" in the bar and on the paper.
 * The writing timer (S1-E3-30, board D29): its button after History, its row over the text, and
 * WritingTimerProvider around the page; all in src/features/writing-timer/.
 * Story Atlas's writing view (S1-E17-23 to S1-E17-26) gives the chapter list, the plan, the words
 * against the chapter's target with the long-chapter warning under the paper (ChapterWordsLine).
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useParams, useSearchParams } from 'react-router';

import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { Sheet } from '@/components/ui/Sheet';
import { chapterHeading, chapterUnitOf, unitContext, type ChapterUnit } from '@/lib/chapter-kinds';
import { ChapterPlanPanel } from '@/features/atlas/components/ChapterPlanPanel';
import { ChapterWordsLine } from '@/features/atlas/components/ChapterWordsLine';
import { SignInRedirect } from '@/features/auth/components/SignInRedirect';
import { useOnlineStatus } from '@/features/offline/hooks/useOnlineStatus';
import { HintSlot } from '@/features/tips/components/HintSlot';
import { TimerButton } from '@/features/writing-timer/components/TimerButton';
import { TimerRow } from '@/features/writing-timer/components/TimerRow';
import { WritingTimerProvider } from '@/features/writing-timer/components/WritingTimerProvider';
import { useTimedWords } from '@/features/writing-timer/hooks/useTimedWords';

import type { MyChapter } from '../api/chapters';
import type { MyStory } from '../api/stories';
import { useAutosave } from '../hooks/useAutosave';
import { useChapterDraft } from '../hooks/useChapterDraft';
import { useConflictChoices, type ConflictChoices } from '../hooks/useConflictChoices';
import { useChapterKind, type ChapterKindState } from '../hooks/useChapterKind';
import { useChapterEditor } from '../hooks/useChapterEditor';
import { useEditorHistory } from '../hooks/useEditorHistory';
import { useChapterPublishing } from '../hooks/useChapterPublishing';
import { useMissingPartsFocus } from '../hooks/useMissingPartsFocus';
import { useDeviceDraft } from '../hooks/useDeviceDraft';
import { useFootnoteEditing } from '../hooks/useFootnoteEditing';
import { layoutWordsFor } from '@/lib/layout-words';
import { WritingLanguageContext } from '@/lib/writing-language';
import { useMyStories } from '../hooks/useMyStories';
import { usePlayCast } from '../hooks/usePlayCast';
import { usePoemAlignment } from '../hooks/usePoemAlignment';
import { usePoemSettings } from '../hooks/usePoemSettings';
import { usePlayCaret } from '../hooks/usePlayCaret';
import { useScriptCaret } from '../hooks/useScriptCaret';
import { useSongCaret } from '../hooks/useSongCaret';
import { useRememberedCaret } from '../hooks/useRememberedCaret';
import { useShareFirst } from '../hooks/useShareFirst';
import { useFieldLayouts } from '../hooks/useFieldLayouts';
import type { DeviceDraft } from '../lib/draftStore';
import { useEditorTranslation } from '../registerEditorTranslations';

import { ChapterHistoryView } from './ChapterHistoryView';
import { ChapterPreviewDialog } from './ChapterPreviewDialog';
import { CompareVersionsDialog } from './CompareVersionsDialog';
import { useIsWideEditor } from '../hooks/useIsWideEditor';
import { EditorBar } from './EditorBar';
import { EditorChaptersColumn } from './EditorChaptersColumn';
import { EditorPaper } from './EditorPaper';
import { EditorSettingsColumn } from './EditorSettingsColumn';
import { EditorToolbarDock } from './EditorToolbarDock';
import { HistoryButton } from './HistoryButton';
import { LinkDialog } from './LinkDialog';
import { PlayCastPanel } from './PlayCastPanel';
import { PoemPanel } from './PoemPanel';
import { PlayNameBar } from './PlayNameBar';
import { PromptNotSavedNotice } from './PromptNotSavedNotice';
import { PublishPanel } from './PublishPanel';
import { HowToFieldsEditor } from './HowToFieldsEditor';
import { HowToSettingsBox } from './HowToSettingsBox';
import { RecipeFieldsEditor } from './RecipeFieldsEditor';
import { RecipeTicksBox } from './RecipeTicksBox';
import { markdownToPlainText } from '../lib/chapterMarkdown';
import { publishChapterLine } from '../lib/publishChapterLine';
import { writtenInBoxes } from '../lib/writtenInBoxes';
import { SaveStatus } from './SaveStatus';

/** Counts words the way the database does: runs of letters, digits or apostrophes. */
function countWords(text: string): number {
  return text.split(/[^\p{L}\p{N}']+/u).filter((word) => word !== '').length;
}

/** The two lines under the text: the paste note and the rights line. */
function EditorFootnotes() {
  const { t } = useEditorTranslation();
  return (
    <>
      <p className="m-0 type-meta leading-normal text-ink-muted">{t('pasteNote')}</p>
      <p className="m-0 type-meta leading-normal text-ink-muted">
        {t('rights')}{' '}
        <Link to="/legal/terms" className="font-semibold">
          {t('rightsLink')}
        </Link>
      </p>
    </>
  );
}

/** Where the editor starts: the server's draft, or the newer copy kept on this device. */
interface EditorStart {
  title: string;
  body: string;
  /** The server version that text is based on. */
  version: number;
  /** True when the text came from the device copy and still needs saving. */
  hasUnsavedText: boolean;
}

/**
 * Picks the starting text: a device copy wins, because it holds words the server never got
 * (S1-E3-02b). Its version may be older than the server's; the first save then reports the
 * conflict and the writer chooses.
 *
 * @param chapter - the server's draft
 * @param deviceDraft - the device copy, or null
 * @returns where to start
 */
function editorStartFor(chapter: MyChapter, deviceDraft: DeviceDraft | null): EditorStart {
  if (deviceDraft === null) {
    return {
      title: chapter.draftTitle,
      body: chapter.draftBody,
      version: chapter.draftVersion,
      hasUnsavedText: false,
    };
  }
  return {
    title: deviceDraft.title,
    body: deviceDraft.body,
    version: deviceDraft.baseVersion,
    hasUnsavedText: true,
  };
}

/** Saved text that replaces what is on screen, with the draft's version and word count. */
interface ReplacingText {
  title: string;
  body: string;
  wordCount: number;
  version: number;
  /** The boxes of a Recipe or a How-to; null in a written chapter. */
  layoutFields: unknown;
}

/**
 * A poem's settings in the "This poem" box: its alignment (LAYOUTS-4) and its line numbers for
 * readers and own rating (NEWLOOK-7b), all from board D15.
 *
 * @param chapter - the chapter being edited
 * @returns poemAlignment and poemSettings
 */
function usePoemBox(chapter: MyChapter) {
  return { poemAlignment: usePoemAlignment(chapter), poemSettings: usePoemSettings(chapter) };
}

/**
 * The helpers around the chapter text: the remembered caret (design books item 17), the
 * footnotes (BOOKS-D05b, board D13), a play's cast and caret (LAYOUTS-2, board D14), a script's
 * caret (S1-E3-25) and a poem's
 * "This poem" box (board D15).
 *
 * @param chapter - the chapter being edited
 * @param editor - the TipTap editor (null until it starts)
 * @param layout - the chapter's Layout, so the play caret runs only in a play
 * @returns footnotes, playCast, playCaret, scriptCaret, song (null for a poem that isn't one) and
 *   poemBox
 */
function useTextHelpers(
  chapter: MyChapter,
  editor: ReturnType<typeof useChapterEditor>['editor'],
  layout: string,
) {
  // The caret comes back where the writer left it in this story.
  useRememberedCaret(editor, chapter.story.slug, chapter.code);
  const footnotes = useFootnoteEditing(editor);
  // The Characters panel and the suggested names.
  const playCast = usePlayCast(chapter.story.slug, editor);
  const playCaret = usePlayCaret(editor, layout === 'play');
  const scriptCaret = useScriptCaret(editor, layout === 'script');
  // A song's buttons: the words they write, and the part the caret is in.
  const songCaret = useSongCaret(editor, layout === 'poem');
  const { words } = useStoryWriting(chapter);
  const song = songCaret.isSong ? { words, kind: songCaret.kind } : null;
  // Alignment, line numbers for readers and own rating.
  const poemBox = usePoemBox(chapter);
  return { footnotes, playCast, playCaret, scriptCaret, song, ...poemBox };
}

/**
 * The words and characters of the text on screen.
 *
 * @returns wordCount and characterCount (for the long-chapter warning, S1-E17-23; the start is
 *   close enough), countText (both, from plain text), countWordsOf (words only) and setWordCount
 */
function useTextCounts(chapter: MyChapter, start: EditorStart) {
  const [wordCount, setWordCount] = useState(chapter.wordCount);
  const [characterCount, setCharacterCount] = useState(start.body.length);
  const countWordsOf = (text: string) => setWordCount(countWords(text));
  /** Counts what the writer just typed. */
  function countText(text: string) {
    countWordsOf(text);
    setCharacterCount(text.length);
  }
  return { wordCount, characterCount, countText, countWordsOf, setWordCount };
}

/**
 * What the story's genre and language mean for its text: a song or an audio drama, and the words
 * that the buttons write, in the story's language, else the page's, else English.
 *
 * @param chapter - the chapter being edited
 * @returns the two genres and the words
 */
function useStoryWriting({ story }: MyChapter) {
  const { i18n } = useEditorTranslation();
  return {
    isSong: story.genreSlugs.includes('song_lyrics'),
    isAudioDrama: story.genreSlugs.includes('audio_drama'),
    words: layoutWordsFor(story.languageCode, i18n.language),
  };
}

/** The loaded editor's state: the title, the word count, the TipTap editor and the autosave. */
function useLoadedEditor(chapter: MyChapter, start: EditorStart) {
  const { t } = useEditorTranslation();
  const { isOnline } = useOnlineStatus();
  const [title, setTitle] = useState(start.title);
  const counts = useTextCounts(chapter, start);
  const autosave = useAutosave({
    chapterCode: chapter.code,
    initialVersion: start.version,
    startsWithChanges: start.hasUnsavedText,
    readDraft: () => readDraft(),
    readLayoutFields: () => fields.active()?.readFields() ?? null,
    isOnline,
  });
  // The words as they are saved: a Recipe's or a How-to's boxes, else the editor's text.
  const readBody = () => fields.active()?.readMarkdown() ?? editing.readBody();
  const readDraft = () => ({ title, body: readBody() });
  // The Layout (LAYOUTS-1) and the boxes of a Recipe (COOK-2a, K04) or a How-to (COOK-3a, K02).
  const fields = useFieldLayouts(chapter, {
    markChanged: () => autosave.markChanged(),
    readEditing: () => editing,
    showWordsOf: counts.countWordsOf,
  });
  const editing = useChapterEditor({
    initialBody: start.body,
    label: t('bodyLabel'),
    namePlaceholder: t('play.namePlaceholder'),
    layout: fields.layout.layout,
    storyWriting: useStoryWriting(chapter),
    onChange: () => {
      autosave.markChanged();
      counts.countText(editing.editor?.getText() ?? '');
    },
    // Leaving the text saves at once (board 4.3: "when you click away from the text").
    onBlur: () => void autosave.saveNow(),
  });
  const textHelpers = useTextHelpers(chapter, editing.editor, fields.layout.layout);
  /** A title change: keep it and mark the draft as changed. */
  const changeTitle = (value: string) => {
    setTitle(value);
    autosave.markChanged();
  };
  /** Text the server already has replaces what is on screen: "Keep the other version" after a
   *  conflict, and History's restore (board D20). */
  function replaceText(saved: ReplacingText) {
    setTitle(saved.title);
    editing.loadBody(saved.body);
    fields.active()?.load(saved.layoutFields);
    counts.setWordCount(saved.wordCount);
    autosave.acceptOther(saved.version);
  }
  return {
    title,
    changeTitle,
    ...counts,
    autosave,
    editing,
    readDraft,
    replaceText,
    layout: fields.layout,
    kind: useChapterKind(chapter), // CHAPTER-KINDS: only a Chapter is numbered.
    recipe: fields.recipe,
    howTo: fields.howTo,
    fields,
    ...textHelpers,
  };
}

/** This device's words without their formatting, from the boxes or from the editor. */
function plainTextOnScreen({ fields, editing }: ReturnType<typeof useLoadedEditor>): string {
  const boxes = fields.active();
  if (boxes !== null) return markdownToPlainText(boxes.readMarkdown());
  return editing.editor?.getText({ blockSeparator: '\n\n' }) ?? '';
}

/** Lets the timer count the words on the page, whatever the last save holds (S1-E3-30). */
function useTimedChapter(chapter: MyChapter, loaded: ReturnType<typeof useLoadedEditor>) {
  useTimedWords(chapter.code, () => {
    // In boxes only what the writer typed counts, not the headings the chapter's text adds.
    const boxes = loaded.fields.active();
    if (boxes !== null) return countWords(writtenInBoxes(boxes.readFields()));
    return loaded.editing.editor === null ? null : countWords(plainTextOnScreen(loaded));
  });
}

/** Puts the cursor back in the text, or in the title over a recipe's or a how-to's boxes. */
function focusTextOf({ fields, editing }: ReturnType<typeof useLoadedEditor>) {
  if (fields.active() === null) editing.editor?.commands.focus();
  else document.getElementById('chapter-title')?.focus();
}

/** The link dialog and the compare dialog, which sit outside the page's flow. */
function EditorDialogs(props: {
  chapterCode: string;
  loaded: ReturnType<typeof useLoadedEditor>;
  conflict: ConflictChoices;
}) {
  const { editing, title } = props.loaded;
  return (
    <>
      {editing.editor !== null && (
        <LinkDialog
          editor={editing.editor}
          isOpen={editing.isLinkDialogOpen}
          onClose={editing.closeLinkDialog}
        />
      )}
      <CompareVersionsDialog
        isOpen={props.conflict.isComparing}
        chapterCode={props.chapterCode}
        thisDevice={{
          title,
          text: plainTextOnScreen(props.loaded),
          savedAt: null,
        }}
        onKeepThisDevice={props.conflict.keepMine}
        onKeepOther={props.conflict.keepOther}
        onClose={props.conflict.closeCompare}
        isPicking={props.conflict.isPicking}
        hasKeepFailed={props.conflict.hasKeepFailed}
      />
    </>
  );
}

/** The conflict's choices, wired to the loaded editor. */
function useLoadedConflict(chapterCode: string, loaded: ReturnType<typeof useLoadedEditor>) {
  return useConflictChoices({
    chapterCode,
    saveState: loaded.autosave.state,
    readDraft: () => ({
      ...loaded.readDraft(),
      layoutFields: loaded.fields.active()?.readFields() ?? null,
    }),
    keepMine: loaded.autosave.keepMine,
    replaceText: loaded.replaceText,
  });
}

/** The editor's open panels: preview, publish, the plan (beside or as a sheet) and focus mode. */
function usePanels() {
  // Manage chapters' More menu opens the preview or the publish panel straight away (board D03).
  const [searchParams] = useSearchParams();
  const [isPreviewOpen, setPreviewOpen] = useState(searchParams.has('preview'));
  const [isPublishOpen, setPublishOpen] = useState(searchParams.has('publish'));
  // "?publish=later" (the Schedule item) and the bar's Schedule open the dialog on Later.
  const [startsLater, setStartsLater] = useState(searchParams.get('publish') === 'later');
  // The dialog stays on the page while closed, so each opening gets a number: a new one starts its
  // choices again, and Schedule opens on Later after an earlier Publish (S1-E3-22).
  const [publishOpening, setPublishOpening] = useState(0);
  // Board D05 leaves the plan out of the first screen, so it starts folded to its button.
  const [isPlanOpen, setPlanOpen] = useState(false);
  const [isPlanSheetOpen, setPlanSheetOpen] = useState(false);
  const [isFocusMode, setFocusMode] = useState(false);
  return {
    isPreviewOpen,
    setPreviewOpen,
    isPublishOpen,
    startsLater,
    publishOpening,
    /** Opens the publish dialog, on Now or on Later. */
    openPublish: (isLater: boolean) => {
      setStartsLater(isLater);
      setPublishOpening((opening) => opening + 1);
      setPublishOpen(true);
    },
    closePublish: () => setPublishOpen(false),
    isPlanOpen,
    setPlanOpen,
    isPlanSheetOpen,
    setPlanSheetOpen,
    isFocusMode,
    setFocusMode,
  };
}

/**
 * The paper's boxes in place of the text for a Recipe (COOK-2a, board K04) or a How-to (COOK-3a,
 * board K02), or nothing for the written layouts.
 */
function FieldBoxes({ loaded }: { loaded: ReturnType<typeof useLoadedEditor> }) {
  if (loaded.layout.layout === 'recipe') return <RecipeFieldsEditor recipe={loaded.recipe} />;
  if (loaded.layout.layout === 'how_to') return <HowToFieldsEditor howTo={loaded.howTo} />;
  return null;
}

/**
 * The layout's own box: a play's Characters (board D14), a poem's "This poem" (board D15), a
 * recipe's "This recipe" (board K04), a how-to's "This guide" (board K02), or nothing for prose.
 */
function LayoutPanel({
  loaded,
  story,
}: {
  loaded: ReturnType<typeof useLoadedEditor>;
  story: MyStory | null;
}) {
  const editor = loaded.editing.editor;
  // COOK-2a: a recipe's "This recipe" box, its allergens and diets (board K04).
  if (loaded.layout.layout === 'recipe') return <RecipeTicksBox recipe={loaded.recipe} />;
  // COOK-3a: a how-to's "This guide" box, the risky-work switch (board K02).
  if (loaded.layout.layout === 'how_to') return <HowToSettingsBox howTo={loaded.howTo} />;
  if (loaded.layout.layout === 'play') {
    return <PlayCastPanel editor={editor} cast={loaded.playCast} caret={loaded.playCaret} />;
  }
  if (loaded.layout.layout !== 'poem') return null;
  return (
    <PoemPanel
      editor={editor}
      alignment={loaded.poemAlignment}
      settings={loaded.poemSettings}
      bookRating={story?.rating ?? null}
      wordCount={loaded.wordCount}
    />
  );
}

/**
 * The two choices of a conflict, and the plain line when History couldn't keep the version that
 * loses, so nothing changed (S1-E3-16).
 */
function ConflictButtons({ conflict }: { conflict: ConflictChoices }) {
  const { t } = useEditorTranslation();
  return (
    <>
      {conflict.hasKeepFailed && <Notice tone="error">{t('conflict.keepFailed')}</Notice>}
      <ButtonRow>
        <Button onClick={conflict.keepMine} isLoading={conflict.isPicking}>
          {t('conflict.keepMine')}
        </Button>
        <Button variant="secondary" onClick={conflict.openCompare} disabled={conflict.isPicking}>
          {t('conflict.compare')}
        </Button>
      </ButtonRow>
    </>
  );
}

/** What shows above the paper: a save the writer must act on, and a failed layout change. */
function AboveThePaper(props: {
  loaded: ReturnType<typeof useLoadedEditor>;
  conflict: ConflictChoices;
  /** "The version from Yesterday, 21:40 is back in the draft" after History's restore. */
  restoredNotice: string | null;
}) {
  const { t } = useEditorTranslation();
  const { autosave, layout } = props.loaded;
  return (
    <>
      <SaveStatus state={autosave.state} />
      {props.restoredNotice !== null && <Notice tone="success">{props.restoredNotice}</Notice>}
      {/* A refused save tries again every 10 seconds; Retry saves at once (design books item 13). */}
      {autosave.state.kind === 'failed' && (
        <ButtonRow>
          <Button variant="secondary" onClick={() => void autosave.saveNow()}>
            {t('saving.retry')}
          </Button>
        </ButtonRow>
      )}
      {autosave.state.kind === 'conflict' && <ConflictButtons conflict={props.conflict} />}
      {layout.hasFailed && <Notice tone="error">{t('layout.failed')}</Notice>}
      {props.loaded.kind.hasFailed && <Notice tone="error">{t('kind.failed')}</Notice>}
      {props.loaded.poemAlignment.hasFailed && (
        <Notice tone="error">{t('poem.alignmentFailed')}</Notice>
      )}
      {props.loaded.poemSettings.failed === 'lineNumbers' && (
        <Notice tone="error">{t('poem.lineNumbersFailed')}</Notice>
      )}
      {props.loaded.poemSettings.failed === 'rating' && (
        <Notice tone="error">{t('poem.ratingFailed')}</Notice>
      )}
    </>
  );
}

/** The formatting bar: across the top of the paper from 1024 px, floating on phones. */
function PaperToolbar(props: {
  chapter: MyChapter;
  loaded: ReturnType<typeof useLoadedEditor>;
  onOpenPlan: () => void;
  onOpenHistory: () => void;
}) {
  const { chapter, loaded } = props;
  const editor = loaded.editing.editor;
  if (editor === null) return null;
  return (
    <EditorToolbarDock
      editor={editor}
      onLink={loaded.editing.openLinkDialog}
      onFootnote={loaded.footnotes.insert}
      isFootnoteOpen={loaded.footnotes.openNote !== null}
      chapterId={chapter.id}
      onOpenPlan={props.onOpenPlan}
      onOpenHistory={props.onOpenHistory}
      isPlay={loaded.layout.layout === 'play'}
      playKind={loaded.playCaret.kind}
      isScript={loaded.layout.layout === 'script'}
      scriptKind={loaded.scriptCaret.kind}
      timerButton={
        <TimerButton
          // An audio drama and a film script have more buttons, so the word goes to keep one line.
          isIconOnly={loaded.playCaret.hasSound || loaded.layout.layout === 'script'}
          focusText={() => focusTextOf(loaded)}
        />
      }
      hasSound={loaded.playCaret.hasSound}
      song={loaded.song}
      poemAlignment={loaded.layout.layout === 'poem' ? loaded.poemAlignment : null}
      nameBar={
        loaded.layout.layout === 'play' && <PlayNameBar editor={editor} caret={loaded.playCaret} />
      }
    />
  );
}

/**
 * The top of a recipe's or a how-to's paper: only the History button, in the place it keeps while
 * History is open (ChapterHistoryPaper), and the timer, because plain boxes have no formatting
 * (S1-E3-18, S1-E3-30).
 */
function BoxesToolbar(props: { onOpenHistory: () => void; focusText: () => void }) {
  return (
    <div className="flex items-center justify-center gap-1 p-2 lg:border-b lg:border-hairline">
      <HistoryButton isPressed={false} isAlone onClick={props.onOpenHistory} />
      <TimerButton isAlone focusText={props.focusText} />
    </div>
  );
}

/** The carets of a play and of a script, for the paper's tags and counts. */
function caretsOf({ playCaret, scriptCaret }: ReturnType<typeof useLoadedEditor>) {
  return { playCaret, scriptCaret };
}

/** The middle column: what needs the writer, the paper with its bar, and the lines under it. */
function PaperColumn(props: {
  chapter: MyChapter;
  loaded: ReturnType<typeof useLoadedEditor>;
  conflict: ConflictChoices;
  onOpenPlan: () => void;
  onOpenHistory: () => void;
  restoredNotice: string | null;
  /** The story's language, which the title and the text are written in (RTL-1). */
  language: string;
  /** True once the chapter is published: the hint for new members has done its job (A16, H4). */
  isPublished: boolean;
  unit: ChapterUnit;
}) {
  const { chapter, loaded, conflict, restoredNotice } = props;
  // Under 1024 px the paper carries the heading, Kind and Layout itself (board D05, header A).
  const isWide = useIsWideEditor();
  const focusText = () => focusTextOf(loaded);
  return (
    <div className="flex min-w-0 flex-col gap-4">
      {/* Board A16, H4: the hint for new members under the top bar, until a chapter is out. */}
      <HintSlot hintKey="editor_drafts" controlId="chapter-title" isDone={props.isPublished} />
      <AboveThePaper loaded={loaded} conflict={conflict} restoredNotice={restoredNotice} />
      <EditorPaper
        chapterId={chapter.id}
        unit={props.unit}
        title={loaded.title}
        onTitleChange={loaded.changeTitle}
        onTitleBlur={() => void loaded.autosave.saveNow()}
        editor={loaded.editing.editor}
        layout={loaded.layout}
        kind={loaded.kind}
        poemAlignment={loaded.poemAlignment.alignment}
        wordCount={loaded.wordCount}
        // A recipe or a how-to has no formatting bar, only History: its boxes are plain fields
        // (COOK-2a, COOK-3a, S1-E3-18).
        recipeEditor={loaded.fields.active() === null ? null : <FieldBoxes loaded={loaded} />}
        toolbar={
          loaded.fields.active() === null ? (
            <PaperToolbar
              chapter={chapter}
              loaded={loaded}
              onOpenPlan={props.onOpenPlan}
              onOpenHistory={props.onOpenHistory}
            />
          ) : (
            <BoxesToolbar onOpenHistory={props.onOpenHistory} focusText={focusText} />
          )
        }
        timerRow={<TimerRow focusText={focusText} />}
        hasChoices={!isWide}
        footnotes={loaded.footnotes}
        {...caretsOf(loaded)}
        language={props.language}
      />
      {/* Words against the chapter's target and the long-chapter warning (S1-E17-23, S1-E17-26). */}
      <ChapterWordsLine
        slug={chapter.story.slug}
        chapterCode={chapter.code}
        wordCount={loaded.wordCount}
        characterCount={loaded.characterCount}
      />
      <EditorFootnotes />
    </div>
  );
}

/**
 * Tablets and phones: the plan rises from the bottom (board D05), a play's Characters first
 * (board D14).
 */
function PlanSheet(props: {
  chapter: MyChapter;
  loaded: ReturnType<typeof useLoadedEditor>;
  panels: ReturnType<typeof usePanels>;
  story: MyStory | null;
}) {
  const { t } = useEditorTranslation();
  const { chapter, loaded, panels } = props;
  const isWide = useIsWideEditor();
  return (
    <Sheet
      isOpen={panels.isPlanSheetOpen}
      onClose={() => panels.setPlanSheetOpen(false)}
      title={t('plan.open')}
    >
      {/* A play's characters come first, as beside the paper (LAYOUTS-2, board D14). */}
      {panels.isPlanSheetOpen && !isWide && <LayoutPanel loaded={loaded} story={props.story} />}
      {/* Only while open, and only under 1024 px: the side panel uses the same field ids. */}
      {panels.isPlanSheetOpen && !isWide && (
        <ChapterPlanPanel
          slug={chapter.story.slug}
          chapterCode={chapter.code}
          wordCount={loaded.wordCount}
          variant="sheet"
        />
      )}
    </Sheet>
  );
}

/**
 * The Publish dialog's heading and the line under it (board D06): "Publish chapter 4", then
 * "Between floors · 1,240 words · Young Adult".
 */
function usePublishHeading(props: {
  loaded: ReturnType<typeof useLoadedEditor>;
  publishing: ReturnType<typeof useChapterPublishing>;
  story: MyStory | null;
  unit: ChapterUnit;
}) {
  const { t, i18n } = useEditorTranslation();
  const { t: tWriting } = useTranslation('writing');
  const number = props.publishing.lastState?.number ?? null;
  // Once it is out, the heading says so instead of asking to publish it again (S1-E3-19).
  const isOut = props.publishing.state.status === 'published';
  const numberedKey = isOut ? 'publish.headingOut' : 'publish.headingNumbered';
  const poem = unitContext(props.unit);
  const words = new Intl.NumberFormat(i18n.language).format(props.loaded.wordCount);
  return {
    publishHeading:
      number === null ? t('publish.heading', poem) : t(numberedKey, { number, ...poem }),
    publishLine: publishChapterLine({
      title: props.loaded.title,
      words: t('paper.words', { count: props.loaded.wordCount, formatted: words }),
      rating: props.story === null ? null : tWriting(`rating.${props.story.rating}`),
    }),
  };
}

/** The sheets and dialogs that sit outside the columns: preview, publish and the phone plan. */
function EditorSheets(props: {
  chapter: MyChapter;
  loaded: ReturnType<typeof useLoadedEditor>;
  conflict: ConflictChoices;
  publishing: ReturnType<typeof useChapterPublishing>;
  panels: ReturnType<typeof usePanels>;
  language: string;
  story: MyStory | null;
  unit: ChapterUnit;
}) {
  const { chapter, loaded, panels, publishing } = props;
  const { publishHeading, publishLine } = usePublishHeading(props);
  const shareFirst = useShareFirst(
    chapter,
    loaded.layout.layout,
    loaded.autosave,
    panels.closePublish,
  );
  return (
    <>
      <EditorDialogs chapterCode={chapter.code} loaded={loaded} conflict={props.conflict} />
      <ChapterPreviewDialog
        isOpen={panels.isPreviewOpen}
        title={loaded.title}
        markdown={panels.isPreviewOpen ? loaded.editing.readBody() : ''}
        isPoem={loaded.layout.layout === 'poem'}
        isCentredPoem={loaded.poemAlignment.alignment === 'centre'}
        hasLineNumbers={loaded.poemSettings.showLineNumbers}
        isPlay={loaded.layout.layout === 'play'}
        isScript={loaded.layout.layout === 'script'}
        language={props.language}
        onClose={() => panels.setPreviewOpen(false)}
      />
      {/* Board D06: a dialog in the middle of the screen, the chapter named under its heading. */}
      <Sheet
        isOpen={panels.isPublishOpen}
        onClose={panels.closePublish}
        title={publishHeading}
        subtitle={publishLine}
        placement="centre"
      >
        <PublishPanel
          key={panels.publishOpening}
          {...publishing}
          onAction={publishing.run}
          onPreview={() => panels.setPreviewOpen(true)}
          onSaveDraft={() => {
            // Board D06: "Save draft" saves at once and closes the dialog.
            void loaded.autosave.saveNow();
            panels.closePublish();
          }}
          onShareFirst={shareFirst}
          startsLater={panels.startsLater}
          readerPath={`/s/${chapter.story.slug}/${chapter.code}`}
          unit={props.unit}
        />
      </Sheet>
      <PlanSheet chapter={chapter} loaded={loaded} panels={panels} story={props.story} />
    </>
  );
}

/**
 * The chapter's heading in the editor: "Chapter 3", or the kind's name for a prologue, an epilogue
 * and the other unnumbered kinds (CHAPTER-KINDS).
 *
 * @param kind - the chapter's kind as chosen now (useChapterKind)
 * @param unit - "poem" in a book of poems ("Poem 7", board D15), else "chapter"
 * @returns the heading
 */
function useKindHeading(kind: ChapterKindState, unit: ChapterUnit): string {
  const { t } = useEditorTranslation();
  return chapterHeading(t, { kind: kind.kind, kindNumber: kind.numberAsChapter }, unit);
}

/**
 * The three columns from 1024 px on the Isabelline ground (board D05: 240 | paper | 300, 32 px
 * apart, 24 px under the bar and 32 px in from each side); focus mode keeps only the paper.
 */
const columnClasses = {
  all: 'flex flex-col gap-6 lg:grid lg:grid-cols-[200px_minmax(0,1fr)_240px] lg:items-start lg:gap-6 xl:grid-cols-[240px_minmax(0,1fr)_300px] xl:gap-8',
  focus: 'mx-auto flex w-full max-w-[800px] flex-col gap-6',
};

/** The browser tab's title ("Editing Chapter title · Story", FOOTER-SEO-1) and the page's hidden h1. */
function EditorDocumentTitle(props: { chapter: MyChapter; title: string; heading: string }) {
  const { chapter, title, heading } = props;
  const { t } = useEditorTranslation();
  const chapterName = title === '' ? heading : title;
  return (
    <>
      <title>{t('documentTitle', { chapter: chapterName, story: chapter.story.title })}</title>
      <h1 className="sr-only">{t('pageHeading')}</h1>
    </>
  );
}

/** The chapter's story in the writer's list (its language, rating and comments), once loaded. */
function useStoryOfChapter(chapter: MyChapter): MyStory | null {
  const writing = useMyStories();
  return writing.stories.find((candidate) => candidate.slug === chapter.story.slug) ?? null;
}

/** The two side columns, or nothing in focus mode: chapters on the left, settings on the right. */
function SideColumns(props: {
  side: 'left' | 'right';
  chapter: MyChapter;
  story: MyStory | null;
  heading: string;
  loaded: ReturnType<typeof useLoadedEditor>;
  panels: ReturnType<typeof usePanels>;
  publishing: ReturnType<typeof useChapterPublishing>;
  unit: ChapterUnit;
}) {
  const { chapter, loaded, panels } = props;
  // The plan's fields and Kind carry fixed ids, so the right column is drawn only from 1024 px.
  const isWide = useIsWideEditor();
  if (panels.isFocusMode) return null;
  if (props.side === 'left') {
    return (
      <EditorChaptersColumn
        storySlug={chapter.story.slug}
        chapterCode={chapter.code}
        saveState={loaded.autosave.state}
        unit={props.unit}
      />
    );
  }
  if (!isWide) return null;
  return (
    <EditorSettingsColumn
      storySlug={chapter.story.slug}
      chapterCode={chapter.code}
      chapterStatus={props.publishing.state.status}
      chapterHeading={props.heading}
      kind={loaded.kind}
      title={loaded.title}
      onTitleChange={loaded.changeTitle}
      onTitleBlur={() => void loaded.autosave.saveNow()}
      story={props.story}
      followersToTell={props.publishing.followersToTell}
      wordCount={loaded.wordCount}
      layoutPanel={<LayoutPanel loaded={loaded} story={props.story} />}
      isPlanOpen={panels.isPlanOpen}
      onPlanOpenChange={panels.setPlanOpen}
      layout={loaded.layout.layout}
      unit={props.unit}
    />
  );
}

/** The editor's history (board D20), wired to the loaded editor's text and save. */
function useLoadedHistory(chapter: MyChapter, loaded: ReturnType<typeof useLoadedEditor>) {
  return useEditorHistory({
    chapterCode: chapter.code,
    readBody: () => loaded.readDraft().body,
    saveNow: loaded.autosave.saveNow,
    isAllSaved: loaded.autosave.isAllSaved,
    readVersion: loaded.autosave.readVersion,
    applyRestored: loaded.replaceText,
  });
}

/** Everything the three columns read. */
interface EditorColumnsProps {
  chapter: MyChapter;
  story: MyStory | null;
  heading: string;
  loaded: ReturnType<typeof useLoadedEditor>;
  conflict: ConflictChoices;
  panels: ReturnType<typeof usePanels>;
  publishing: ReturnType<typeof useChapterPublishing>;
  unit: ChapterUnit;
  editorHistory: ReturnType<typeof useLoadedHistory>;
  language: string;
}

/**
 * The three columns: the chapters, the paper and the settings; or History (board D20) in the
 * same columns. The editor stays on the page while History shows, hidden, so going back finds
 * the text and the caret as they were.
 */
function EditorColumns(props: EditorColumnsProps) {
  const { chapter, loaded, panels, editorHistory } = props;
  const history = editorHistory.history;
  const sides = { ...props };
  return (
    <>
      {history.isOpen && (
        <ChapterHistoryView
          history={history}
          nowTitle={loaded.title}
          nowText={editorHistory.nowText}
          wordCount={loaded.wordCount}
          language={props.language}
          layout={loaded.layout.layout}
          isPublished={props.publishing.state.status === 'published'}
          isRestoring={editorHistory.restoring.isRestoring}
          restoreProblem={editorHistory.restoring.problem}
          onRestore={editorHistory.restoring.restore}
          columnClassName={columnClasses.all}
        />
      )}
      <div
        hidden={history.isOpen}
        className={panels.isFocusMode ? columnClasses.focus : columnClasses.all}
      >
        <SideColumns side="left" {...sides} />
        <PaperColumn
          unit={props.unit}
          chapter={chapter}
          loaded={loaded}
          conflict={props.conflict}
          onOpenPlan={() => panels.setPlanSheetOpen(true)}
          onOpenHistory={editorHistory.openHistory}
          restoredNotice={editorHistory.restoredNotice}
          language={props.language}
          isPublished={props.publishing.state.status === 'published'}
        />
        <SideColumns side="right" {...sides} />
      </div>
    </>
  );
}

/**
 * The editor itself, once the chapter is loaded: the bar, the three columns and the sheets.
 */
function LoadedEditor({ chapter, start }: { chapter: MyChapter; start: EditorStart }) {
  const loaded = useLoadedEditor(chapter, start);
  const conflict = useLoadedConflict(chapter.code, loaded);
  useTimedChapter(chapter, loaded);
  const panels = usePanels();
  // A recipe or a how-to checks its own fields before going live; a refused publish closes the
  // dialog and lands on the list of what is missing (COOK-2a, COOK-3a, COOK-QA).
  const publishing = useChapterPublishing(chapter, loaded.autosave, {
    isReadyToGoLive: loaded.fields.isReadyToGoLive,
    onIncomplete: useMissingPartsFocus(panels.closePublish),
  });
  const story = useStoryOfChapter(chapter);
  const editorHistory = useLoadedHistory(chapter, loaded);
  // The story's language, which its words are written in (the reader's default until it loads).
  const storyLanguage = story?.languageCode ?? 'ro';
  // A book of poems calls its parts poems (board D15); the rest call them chapters.
  const unit = chapterUnitOf(story?.categorySlug ?? '');
  // "Chapter 3", "Poem 7", or "Prologue" for a prologue (CHAPTER-KINDS).
  const heading = useKindHeading(loaded.kind, unit);
  const columns = { chapter, story, heading, loaded, conflict, panels, publishing, unit };
  return (
    // Every box of the page, the dialogs too, carries the story's language (S1-E3-29).
    <WritingLanguageContext value={story?.languageCode ?? null}>
      <EditorDocumentTitle chapter={chapter} title={loaded.title} heading={heading} />
      <EditorBar
        storySlug={chapter.story.slug}
        storyTitle={chapter.story.title}
        storyLanguage={storyLanguage}
        unit={unit}
        chapterHeading={heading}
        chapterStatus={publishing.state.status}
        wordCount={loaded.wordCount}
        saveState={loaded.autosave.state}
        layout={loaded.layout}
        isFocusMode={panels.isFocusMode}
        onFocusModeChange={panels.setFocusMode}
        canCompare={loaded.autosave.state.kind === 'conflict'}
        onCompare={conflict.openCompare}
        onPreview={() => panels.setPreviewOpen(true)}
        onSchedule={() => panels.openPublish(true)}
        onPublish={() => panels.openPublish(false)}
        history={
          editorHistory.history.isOpen
            ? { comparingWith: editorHistory.comparingWith, onBack: editorHistory.history.close }
            : null
        }
      />
      {/* Below 1024 px the formatting bar floats at the bottom, so the page keeps room for it. */}
      <div className="px-3 pt-3 pb-20 sm:px-6 lg:px-8 lg:pt-6 lg:pb-8">
        <PromptNotSavedNotice />
        <EditorColumns {...columns} editorHistory={editorHistory} language={storyLanguage} />
      </div>
      <EditorSheets
        chapter={chapter}
        loaded={loaded}
        conflict={conflict}
        publishing={publishing}
        panels={panels}
        language={storyLanguage}
        story={story}
        unit={unit}
      />
    </WritingLanguageContext>
  );
}

/** The screens shown instead of the editor. */
type PageMessageKind = 'signedOut' | 'loadFailed' | 'loading' | 'notFound';

/**
 * Which message to show instead of the editor, if any.
 *
 * @returns the message, or null when the editor can start
 */
function pageMessage(
  draft: ReturnType<typeof useChapterDraft>,
  isDeviceRead: boolean,
  chapter: MyChapter | null,
): PageMessageKind | null {
  if (draft.isKnown && !draft.isSignedIn) return 'signedOut';
  if (draft.loadFailed) return 'loadFailed';
  if (!draft.isKnown || !isDeviceRead) return 'loading';
  if (chapter === null) return 'notFound';
  return null;
}

/**
 * The page while the editor can't show: a failed load, loading or not found; signed out sends
 * the visitor to log in.
 */
function EditorPageMessage({ kind }: { kind: PageMessageKind }) {
  const { t } = useEditorTranslation();
  if (kind === 'loading') return <PagePlaceholder shape="text" />;
  // A visitor goes straight to log in and comes back to this chapter (Robert, 12 Dec 2026).
  if (kind === 'signedOut') return <SignInRedirect />;
  if (kind === 'loadFailed') {
    return (
      <PageContainer className="tmc-rise pt-12 pb-6">
        <Notice tone="error">{t('errors.loadFailed')}</Notice>
      </PageContainer>
    );
  }
  return (
    <PageContainer className="tmc-rise flex flex-col gap-3 pt-12 pb-6">
      <p className="m-0 text-ink-muted">{t('notFound')}</p>
      <Link to="/write" className="font-semibold">
        {t('back')}
      </Link>
    </PageContainer>
  );
}

/**
 * The open chapter.
 *
 * @returns the editor screen, a plain message while loading or not found, or the log-in page
 *   for a visitor
 */
function OpenChapter() {
  const { storySlug = '', chapterCode = '' } = useParams();
  const draft = useChapterDraft(chapterCode);
  // The device copy (S1-E3-02b) is read before the editor starts, so unsaved words show at once.
  const device = useDeviceDraft(chapterCode);
  const chapter =
    draft.chapter !== null && draft.chapter.story.slug === storySlug ? draft.chapter : null;

  const message = pageMessage(draft, device.isRead, chapter);
  if (message !== null || chapter === null)
    return <EditorPageMessage kind={message ?? 'loading'} />;
  return (
    // Board D05: the whole editor sits on the Isabelline ground, the paper white on it.
    // -mb-24 takes the tint down to the footer, over the footer's own 96 px gap (S1-E17-36).
    <div className="tmc-rise -mb-24 min-h-dvh bg-editor-page">
      <LoadedEditor
        key={chapter.code}
        chapter={chapter}
        start={editorStartFor(chapter, device.deviceDraft)}
      />
    </div>
  );
}

/**
 * Renders the page: the open chapter, with the writing timer around it, so the timer goes on from
 * chapter to chapter and ends with the page or with another story (S1-E3-30).
 *
 * @returns the page
 */
export function ChapterEditorPage() {
  const { storySlug } = useParams();
  return (
    <WritingTimerProvider key={storySlug}>
      <OpenChapter />
    </WritingTimerProvider>
  );
}
