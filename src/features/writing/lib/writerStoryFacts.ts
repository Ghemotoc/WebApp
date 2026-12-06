/**
 * writerStoryFacts: the meta line under a story's title in "Story by story" on Writing (board D01,
 * NEWLOOK-7a): "Ongoing · 13+ · 3 chapters out · 153 reads", "· chapter 8 in draft" on a closed
 * row, or "Only you · nothing published yet" while nothing is out.
 *
 * The state comes first and in bold: "Only you" until the first chapter is out, then "Ongoing", or
 * "Completed" once the writer marks it so. The rating follows in today's words (All ages, 13+, 16+,
 * 18+) until the Everyone, Young Adult and Adult ratings are built (docs/board-fixes.md, C04 and
 * B01). Staff's "AI-written, not disclosed" label stays on the line, bold, because a writer must see
 * it (Q24); the writer's own AI answer, the category and the last update leave it (board D01).
 * Who calls it: WriterStoryRow. What it calls: nothing; the words come from the writing texts.
 */
import type { TFunction } from 'i18next';

import type { MetaFact } from '@/components/ui/MetaLine';

import type { MyStory } from '../api/stories';

/** What the line needs beyond the story itself. */
export interface WriterStoryNumbers {
  /** The story's reads, all time, written out ("1,204"); null when none can be shown. */
  reads: string | null;
  /** The same reads as a number, for the plural ("1 read", "153 reads"). */
  readCount: number;
  /** The draft chapter's number to name on a closed row ("chapter 8 in draft"), or null. */
  draftNumber: number | null;
}

/**
 * The story's state: completed (plain), ongoing (bold), or "Only you" (bold) while nothing is out.
 *
 * @param story - the writer's story
 * @param t - the writing translations
 * @returns one fact
 */
function stateFact(story: MyStory, t: TFunction<'writing'>): MetaFact {
  // Step 1: the writer's own "Completed" wins, so the row agrees with the filter chips (S1-E3-05).
  if (story.completionStatus === 'completed') return { text: t('status.completed') };
  // Step 2: nothing out yet: only the writer can see it (board D01, "Room 12, again").
  if (story.firstPublishedAt === null) return { text: t('preview.onlyYou'), kind: 'state' };
  return { text: t('status.ongoing'), kind: 'state' };
}

/**
 * Builds the meta line.
 *
 * @param story - the writer's story
 * @param t - the writing translations
 * @param numbers - the story's reads and the draft to name, from the dashboard numbers
 * @returns the facts in reading order: state, rating, chapters out, reads, draft waiting
 */
export function writerStoryFacts(
  story: MyStory,
  t: TFunction<'writing'>,
  numbers: WriterStoryNumbers,
): MetaFact[] {
  // Step 1: the state, then staff's AI label when there is one (Q24).
  const facts: MetaFact[] = [stateFact(story, t)];
  if (story.aiUndisclosedLabelledAt !== null) {
    facts.push({ text: t('aiDisclosure.undisclosed'), kind: 'state' });
  }
  // Step 2: nothing published yet says so and stops there (board D01).
  if (story.firstPublishedAt === null) {
    return [...facts, { text: t('storyCard.nothingPublished') }];
  }
  // Step 3: the rating, the chapters out and the reads.
  facts.push({ text: t(`rating.${story.rating}`) });
  const out = story.chapters.filter((chapter) => chapter.status === 'published').length;
  facts.push({ text: t('storyCard.chaptersOut', { count: out }) });
  if (numbers.reads !== null)
    facts.push({ text: t('storyCard.reads', { count: numbers.readCount, value: numbers.reads }) });
  // Step 4: a closed row names the chapter waiting in draft.
  if (numbers.draftNumber !== null) {
    facts.push({ text: t('storyCard.inDraft', { number: numbers.draftNumber }) });
  }
  return facts;
}
