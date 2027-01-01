/**
 * StoryChapters: which chapter list a story page shows (S1-E3-03; its own file since S1-E20-13).
 *
 * Most stories get StoryChapterList. A classic with missing parts gets ClassicContentsList (board
 * B21), and readers of a cookbook get its recipes as contents (CookbookContents, COOK-4c, board
 * K05), a lazy chunk, so other story pages never load it. A story that opens in the app only says
 * so above the list (GAPS-15).
 * Who uses it: StoryMainColumn. What it calls: useMissingParts and the three lists.
 */
import { lazy, Suspense } from 'react';
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import { chapterUnitOf } from '@/lib/chapter-kinds';

import type { StoryPageData } from '../api/storyPage';
import { useMissingParts } from '../hooks/useMissingParts';
import { cookbookKind } from '../lib/cookbookContents';

import { ClassicContentsList } from './ClassicContentsList';
import { StoryChapterList, type ChapterListEdition } from './StoryChapterList';

/** A cookbook's contents (COOK-4c): a lazy chunk, so ordinary story pages never load it. */
const CookbookContents = lazy(() => import('../recipe/CookbookContents'));

/**
 * What the chapter list needs to know about a story in several languages (TRANSLATE-1b).
 *
 * @param story - the story the page shows
 * @returns the edition on screen, or null for a story in one language
 */
function chapterListEdition(story: StoryPageData): ChapterListEdition | null {
  if (story.editions.length < 2 || story.edition === null) return null;
  return { languageCode: story.languageCode, facts: story.edition };
}

/**
 * The chapter list, after the "In the app only" notice when that applies.
 *
 * @param props.story - the story the page shows
 * @returns the notice and the list
 */
export function StoryChapters({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  // B21: a classic we only partly have lists its missing parts in their place, greyed out.
  const missing = useMissingParts(story.slug, story.writer.classicAuthor !== null);
  if (missing.length > 0 && !story.isOwner) {
    return (
      <ClassicContentsList chapters={story.chapters} storySlug={story.slug} missing={missing} />
    );
  }
  const chapterList = (
    <StoryChapterList
      chapters={story.chapters}
      isOwner={story.isOwner}
      storySlug={story.slug}
      edition={chapterListEdition(story)}
      nextChapter={story.nextChapter}
      unit={chapterUnitOf(story.categorySlug)}
    />
  );
  // COOK-4c (board K05): readers of a cookbook get its recipes as contents; the owner keeps the
  // list with drafts and scheduled chapters in words.
  const cookbook = story.isOwner ? null : cookbookKind(story.chapters);
  return (
    <>
      {/* GAPS-15 (S1-E3-08): the chapters open in the app; the list stays to browse. */}
      {story.appOnly && (
        <Notice tone="info">{t('storyPage.appOnly', { writer: story.writer.displayName })}</Notice>
      )}
      {cookbook === null ? (
        chapterList
      ) : (
        <Suspense fallback={chapterList}>
          <CookbookContents chapters={story.chapters} storySlug={story.slug} kind={cookbook} />
        </Suspense>
      )}
    </>
  );
}
