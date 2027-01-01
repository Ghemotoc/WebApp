/**
 * readCardLines: the lines under a cover on the Read page's rows (NEWLOOK-4, board A04 of the
 * website new look, approved by Robert on 4 Dec 2026, 19:39 UTC; kit `.scard`).
 *
 * The title and the writer are drawn on the cover (canvas V92, Robert, 12 Dec 2026), so the first
 * line keeps only a translator, if any, and two rows add a second line:
 * - "New from writers you follow": what came out and when, the state in bold ("**New chapter
 *   22** · 5 hours ago", "**New poem** · 2 hours ago", "**New story** · Tuesday"), or
 *   "Completed" for a finished story;
 * - "Popular": the reads total, short ("18k reads"), from the first read on (S1-E20-02);
 * - "Cookbooks and guides": "Cookbook" or "How-to" (COOK-4e, board K06).
 * Other rows (classics, genres, Because you read) have no line under the cover.
 * Who calls it: components/DiscoverShelf.tsx. What it calls: timeAgo (the comments' "2 hours ago").
 */
import type { ReactNode } from 'react';

import { timeAgo } from '@/features/comments/lib/timeAgo';
import { hasSome } from '@/lib/publicCounts';

import type { ListedStory } from '../api/storyLists';
import type { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

/** The discovery namespace's translate function. */
type Translate = ReturnType<typeof useDiscoveryTranslation>['t'];

/** Which lines a Read row's cards carry. */
export type ReadCardLines = 'writer' | 'following' | 'reads' | 'cookbook';

/** The two lines a card shows: a translator or nothing, and the row's own second line or nothing. */
export interface CardLines {
  metaLine: string;
  secondLine?: ReactNode;
}

/**
 * The bold state of a story in the follows row: completed, a new poem, a new story (its first
 * chapter) or a new chapter with its number.
 *
 * @param story - the story
 * @param t - the discovery namespace's translate function
 * @returns the state words
 */
function followingState(story: ListedStory, t: Translate): string {
  if (story.completionStatus === 'completed') return t('card.completed');
  if (story.categorySlug === 'poetry') return t('card.newPoem');
  if (story.chapterCount <= 1) return t('card.newStory');
  return t('card.newChapter', { number: story.chapterCount });
}

/**
 * The follows row's second line: the bold state, then when (left out for a completed story,
 * as the board draws it).
 *
 * @param story - the story
 * @param t - the discovery namespace's translate function
 * @param language - the interface language, for "5 hours ago"
 * @returns the line
 */
function followingLine(story: ListedStory, t: Translate, language: string): ReactNode {
  const state = followingState(story, t);
  // Step 1: a finished story says so, plainly, with no time (board A04's last card).
  if (story.completionStatus === 'completed' || story.lastChapterPublishedAt === null) {
    return state;
  }
  // Step 2: the state in bold, then how long ago.
  return (
    <>
      <b>{state}</b> · {timeAgo(story.lastChapterPublishedAt, language)}
    </>
  );
}

/**
 * The translator under a translated story's cover ("Translated by Ana Pop"), or nothing. The writer
 * is drawn on the cover itself (canvas V92), so it is no longer repeated here.
 *
 * @param story - the story
 * @param t - the discovery namespace's translate function
 * @returns the line, or an empty string for a story in its own language
 */
export function translatorCredit(story: ListedStory, t: Translate): string {
  if (story.translatorName === null) return '';
  return t('card.translatedBy', { translator: story.translatorName });
}

/**
 * Works out a card's lines for one of the Read page's rows.
 *
 * @param story - the story
 * @param kind - which lines the row carries
 * @param t - the discovery namespace's translate function
 * @param language - the interface language
 * @returns the writer line and the second line, if any
 */
export function readCardLines(
  story: ListedStory,
  kind: ReadCardLines,
  t: Translate,
  language: string,
): CardLines {
  // The writer is on the cover (canvas V92); the meta line keeps only a translator, if any.
  const metaLine = translatorCredit(story, t);
  if (kind === 'following') return { metaLine, secondLine: followingLine(story, t, language) };
  if (kind === 'reads' && hasSome(story.reads)) {
    const formatted = new Intl.NumberFormat(language, { notation: 'compact' }).format(story.reads);
    return { metaLine, secondLine: t('card.reads', { count: story.reads, formatted }) };
  }
  // COOK-4e: a book with a recipe is a cookbook; one with only how-tos is a how-to (board K06).
  if (kind === 'cookbook' && (story.cookbookKind === 'recipes' || story.cookbookKind === 'steps')) {
    return { metaLine, secondLine: t(`card.cookbookKind.${story.cookbookKind}`) };
  }
  return { metaLine };
}
