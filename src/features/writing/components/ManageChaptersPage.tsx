/**
 * ManageChaptersPage: one story's chapters, to open, reorder, rename, preview, schedule,
 * unpublish, publish again, copy the link of, delete and undo (story S1-E3-04; user story 5.3,
 * "Chapters of a story"; redrawn as board D03 of the website new look, NEWLOOK-7a).
 *
 * Who shows it: the router, at /write/s/:storySlug/chapters; Chapters on Writing and the story
 * link in the editor's breadcrumb lead here.
 * What it shows (board D03): the breadcrumb (Writing / the story), the story's title, the lead
 * line ("Ongoing · Young Adult · 3 chapters out, chapter 4 in draft"), New chapter (the one main button:
 * an empty chapter after the last one), Import (S1-E3-31), Download, Story settings and Open the plan; the chapter
 * list (ChapterList) with each row's numbers; Recently deleted; ChaptersSide (readers waiting and
 * the plan) beside it from 1200 px; and the delete or move question on top when asked.
 * Download opens "Download <title>" (StoryDownloadDialog, board D19).
 * Chapter numbers follow the reading order, so a move that gives a published chapter a new
 * number asks first ("Change the order readers see?", MoveChapterDialog); drafts and scheduled
 * chapters move straight away. Taking the last-chapter mark off when a chapter moves, is
 * unpublished or deleted is the database's job (CALM-6, check_last_chapter_mark()).
 * What it calls: useMyStories (the story's title, status and rating), useManageChapters (the list
 * and every change), useWriterDashboard (each chapter's all-time numbers), lib/chapterStats.ts
 * (the lead) and lib/chapterMoves.ts (which moves ask first). After a delete or an undo, focus
 * goes to the list's heading, because the row the writer was on has moved.
 */
import { useRef, useState } from 'react';
import { Link, useParams } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { atlasEntryAddress } from '@/features/atlas/lib/atlasSections';
import { StoryDownloadDialog } from '@/features/data-export/components/StoryDownloadDialog';
import { ImportDoneNotice } from '@/features/manuscript-import/components/ImportDoneNotice';
import { ImportLink } from '@/features/manuscript-import/components/ImportLink';
import { chapterHeading, unitContext } from '@/lib/chapter-kinds';
import { SignInRedirect } from '@/features/auth/components/SignInRedirect';
import { WritingLanguageContext } from '@/lib/writing-language';

import type { ManagedChapter } from '../api/manageChapters';
import type { MyStory } from '../api/stories';
import { useManageChapters, type ChapterChange } from '../hooks/useManageChapters';
import { useMyStories } from '../hooks/useMyStories';
import { useWriterDashboard } from '../hooks/useWriterDashboard';
import { chapterMoveOf, needsMoveQuestion } from '../lib/chapterMoves';
import { chapterCounts, chaptersLeadPart } from '../lib/chapterStats';

import { ChapterList } from './ChapterList';
import { ChaptersSide } from './ChaptersSide';
import { DeleteChapterDialog } from './DeleteChapterDialog';
import { MoveChapterDialog } from './MoveChapterDialog';
import { NewChapterButton } from './NewChapterButton';
import { RecentlyDeletedChapters } from './RecentlyDeletedChapters';
import { WritingBreadcrumb } from './WritingBreadcrumb';
import { useManageChaptersTranslation } from '../registerManageChaptersTranslations';

/** A move waiting for the writer's answer, with what the question says. */
interface PendingMove {
  change: ChapterChange;
  title: string;
  newNumber: number;
}

/**
 * The header (board D03): the breadcrumb (Writing / the story), the story's title in display
 * type, the lead line ("Ongoing · Young Adult · 3 chapters out, chapter 4 in draft") and the buttons at
 * the left: New chapter (the one main button), Download, Story settings, Open the plan and, once a
 * chapter is out, the story page as readers see it (S1-E3-19). A book
 * of poems (board D18) says "A book of poems · Everyone · 6 poems out, poem 7 in draft", New poem
 * and Book settings.
 */
function ManageChaptersHeader({ story, chapters }: { story: MyStory; chapters: ManagedChapter[] }) {
  const { t } = useManageChaptersTranslation();
  // Download opens "Download <title>" (board D19) over the page.
  const [isDownloadOpen, setIsDownloadOpen] = useState(false);
  const slug = story.slug;
  // The lead: the story's state (a book of poems says so instead, board D18), its rating, then
  // the chapters (or poems) out and the one in draft.
  const isPoetry = story.categorySlug === 'poetry';
  const lead = [
    isPoetry ? t('manageChapters:bookOfPoems') : t(`status.${story.completionStatus}`),
    t(`rating.${story.rating}`),
    chaptersLeadPart(t, chapterCounts(chapters), isPoetry),
  ].join(' · ');
  return (
    <header className="flex flex-col items-start gap-3">
      <WritingBreadcrumb
        crumbs={[{ label: t('breadcrumb.writing'), to: '/write' }, { label: story.title }]}
      />
      <h1 className="m-0 type-display text-ink-heading">{story.title}</h1>
      <p className="m-0 type-lead text-ink">{lead}</p>
      <div className="mt-1 flex flex-wrap items-center gap-3">
        <NewChapterButton
          slug={slug}
          icon={<ActionIcon name="plus" size={20} />}
          label={t(isPoetry ? 'manageChapters:newPoem' : 'manageChapters:newChapter')}
        />
        <ImportLink storySlug={slug} />
        <Button type="button" variant="secondary" onClick={() => setIsDownloadOpen(true)}>
          <ActionIcon name="download" size={20} />
          {t('manageChapters:download')}
        </Button>
        <Link
          to={`/write/s/${slug}/settings`}
          className={buttonClassName({ variant: 'secondary' })}
        >
          <ActionIcon name="sliders" size={20} />
          {isPoetry ? t('manageChapters:bookSettings') : t('storyCard.settings')}
        </Link>
        <Link to={atlasEntryAddress(slug)} className={buttonClassName({ variant: 'secondary' })}>
          <ActionIcon name="map" size={20} />
          {t('manageChapters:openPlan')}
        </Link>
        {/* The way to what readers see, once a chapter is out (S1-E3-19). */}
        {story.firstPublishedAt !== null && (
          <Link to={`/s/${slug}`} className={buttonClassName({ variant: 'secondary' })}>
            <ActionIcon name="openBook" size={20} />
            {t('manageChapters:storyPage', unitContext(isPoetry ? 'poem' : 'chapter'))}
          </Link>
        )}
      </div>
      <ChaptersDownload
        story={story}
        chapters={chapters}
        isOpen={isDownloadOpen}
        onClose={() => setIsDownloadOpen(false)}
      />
    </header>
  );
}

/**
 * "Download <title>" (board D19) for this story, its chapters named as the list names them
 * ("Chapter 3: Oranges", "Prologue: The storm").
 */
function ChaptersDownload(props: {
  story: MyStory;
  chapters: ManagedChapter[];
  isOpen: boolean;
  onClose: () => void;
}) {
  const { t } = useManageChaptersTranslation();
  const choices = props.chapters.map((chapter) => ({
    position: chapter.position,
    label: t('manageChapters:namedRowTitle', {
      kind: chapterHeading(t, chapter),
      title: chapter.title || t('manageChapters:untitled'),
    }),
  }));
  return (
    <StoryDownloadDialog
      isOpen={props.isOpen}
      onClose={props.onClose}
      story={{ id: props.story.id, title: props.story.title }}
      chapters={choices}
    />
  );
}

/**
 * The questions the page asks before a change, and where focus goes after one: a move that
 * renumbers a published chapter waits for its answer; a delete or an undo sends focus to the
 * list's heading.
 *
 * @param chapters - the list and its change function, from useManageChapters
 * @returns the delete and move questions, the change functions and the heading's ref
 */
function useChapterQuestions(chapters: ReturnType<typeof useManageChapters>) {
  const { t } = useManageChaptersTranslation();
  const [toDelete, setToDelete] = useState<ManagedChapter | null>(null);
  // A move of a published chapter waits here until the writer answers the question.
  const [pendingMove, setPendingMove] = useState<PendingMove | null>(null);
  const listHeadingRef = useRef<HTMLHeadingElement>(null);

  /** Moves that renumber a published chapter ask first; every other change goes straight on. */
  function askOrChange(change: ChapterChange) {
    const move = chapterMoveOf(change, chapters.live);
    if (needsMoveQuestion(move)) {
      setPendingMove({
        change,
        title: move.chapter.title || t('manageChapters:untitled'),
        newNumber: move.newNumber,
      });
      return;
    }
    chapters.change(change);
  }

  /** Delete and undo move the row away, so focus goes to the list's heading. */
  function changeAndRefocus(change: ChapterChange) {
    chapters.change(change);
    listHeadingRef.current?.focus();
  }

  return {
    toDelete,
    setToDelete,
    pendingMove,
    setPendingMove,
    listHeadingRef,
    askOrChange,
    changeAndRefocus,
  };
}

/**
 * The page once the story is known (board D03): the header, the list and Recently deleted in the
 * main column, ChaptersSide beside it from 1200 px, and the delete or move question on top.
 */
function ManageChaptersBody({ story }: { story: MyStory }) {
  const { t } = useManageChaptersTranslation();
  const slug = story.slug;
  const chapters = useManageChapters(slug);
  // All-time numbers from the writer dashboard: each chapter's reads, likes and comments.
  const { dashboard } = useWriterDashboard('all');
  const dashboardChapters = dashboard?.chapters ?? [];
  const { toDelete, setToDelete, pendingMove, setPendingMove, ...questions } =
    useChapterQuestions(chapters);

  return (
    <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
      <div className="flex min-w-0 flex-col gap-10">
        <ManageChaptersHeader story={story} chapters={chapters.live} />
        {/* After an import (S1-E3-31): how many chapters came in. */}
        <ImportDoneNotice />
        {chapters.loadFailed && <Notice tone="error">{t('errors.loadFailed')}</Notice>}
        {chapters.isKnown && !chapters.loadFailed && (
          <>
            {/* A new name is typed in the story's language (S1-E3-29). */}
            <WritingLanguageContext value={story.languageCode}>
              <ChapterList
                slug={slug}
                chapters={chapters.live}
                dashboardChapters={dashboardChapters}
                problem={chapters.problem}
                isBusy={chapters.isBusy}
                headingRef={questions.listHeadingRef}
                onChange={questions.askOrChange}
                onAskDelete={setToDelete}
              />
            </WritingLanguageContext>
            <RecentlyDeletedChapters
              chapters={chapters.deleted}
              isBusy={chapters.isBusy}
              onChange={questions.changeAndRefocus}
            />
          </>
        )}
      </div>
      <ChaptersSide slug={slug} draftNumber={chapterCounts(chapters.live).firstDraftNumber} />
      <DeleteChapterDialog
        title={toDelete === null ? null : toDelete.title || t('manageChapters:untitled')}
        onClose={() => setToDelete(null)}
        onConfirm={() => {
          if (toDelete !== null)
            questions.changeAndRefocus({ kind: 'delete', code: toDelete.code });
          setToDelete(null);
        }}
      />
      <MoveChapterDialog
        move={pendingMove}
        onClose={() => setPendingMove(null)}
        onConfirm={() => {
          if (pendingMove !== null) chapters.change(pendingMove.change);
          setPendingMove(null);
        }}
      />
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the screen, a wait, or a plain message
 */
export function ManageChaptersPage() {
  const { t } = useManageChaptersTranslation();
  const { storySlug = '' } = useParams();
  const writing = useMyStories();
  const story = writing.stories.find((candidate) => candidate.slug === storySlug);
  // A visitor goes straight to log in and comes back here (Robert, 12 Dec 2026).
  if (writing.isKnown && !writing.isSignedIn) return <SignInRedirect />;

  return (
    <PageContainer className="tmc-rise flex flex-col gap-8 pt-8 pb-12">
      {/* FOOTER-SEO-1: the tab names the story as soon as it is known. */}
      <title>
        {story === undefined
          ? t('manageChapters:documentTitleLoading')
          : t('manageChapters:documentTitle', { title: story.title })}
      </title>
      {writing.isKnown && story === undefined && (
        <Notice tone="error">{t('settings.notFound')}</Notice>
      )}
      {story !== undefined && <ManageChaptersBody story={story} />}
    </PageContainer>
  );
}
