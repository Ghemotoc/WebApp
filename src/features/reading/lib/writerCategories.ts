/**
 * writerCategories: the "Writes mystery and fantasy" line, from the categories of a writer's
 * public stories, the most used first (board B01; moved here from StoryWriterCard in WIDE-4 so
 * About this story at the end of a chapter can use it too).
 * Who calls it: StoryWriterCard (the story page) and ChapterEndAbout (the reader, through
 * writerShortLine).
 * What it calls: nothing; the stories come from get_writer_profile() through useWriterProfile.
 */
import type { TFunction } from 'i18next';

import type { ProfileStory } from '@/features/people/api/writerProfile';
import { wordsInSentence } from '@/lib/wordInSentence';

/**
 * The two categories the writer uses most, most used first.
 *
 * @param stories - the writer's public stories
 * @returns zero, one or two category slugs
 */
export function topCategories(stories: ProfileStory[]): string[] {
  // Step 1: count the stories in each category.
  const counts = new Map<string, number>();
  for (const story of stories) {
    counts.set(story.categorySlug, (counts.get(story.categorySlug) ?? 0) + 1);
  }
  // Step 2: the two biggest; a tie keeps the order the profile lists them in.
  const ordered = [...counts.entries()].sort((first, second) => second[1] - first[1]);
  return ordered.slice(0, 2).map(([slug]) => slug);
}

/**
 * "Writes mystery and fantasy" (board B01), from the writer's categories.
 *
 * @param stories - the writer's public stories
 * @param t - the reading namespace's translation function
 * @param language - the interface language, for lower-casing the names
 * @returns the line, or null while the writer has no public story
 */
export function writesLine(stories: ProfileStory[], t: TFunction<'reading'>, language: string) {
  const names = topCategories(stories).map((slug) =>
    wordsInSentence(t(`categories.${slug}`, { ns: 'writing', defaultValue: slug }), language),
  );
  if (names.length === 0) return null;
  if (names.length === 1) return t('storyPage.writesOne', { first: names[0] });
  return t('storyPage.writesTwo', { first: names[0], second: names[1] });
}

/** What the writer's short line needs. */
export interface WriterShortLineInput {
  /** The writer's public stories, or null while the profile loads. */
  stories: ProfileStory[] | null;
  /** The follower total, or null while it loads. */
  followers: number | null;
  t: TFunction<'reading'>;
  language: string;
}

/**
 * "Writes mystery and fantasy · 1,284 followers" (WIDE-4, board B18): each part once its answer
 * is in, joined by a middot.
 *
 * @returns the line, or null while neither part is known
 */
export function writerShortLine({ stories, followers, t, language }: WriterShortLineInput) {
  const parts: string[] = [];
  // Step 1: the categories, once the profile has answered.
  const writes = stories === null ? null : writesLine(stories, t, language);
  if (writes !== null) parts.push(writes);
  // Step 2: the followers, the whole number in the reader's way ("1,284", "1.284").
  if (followers !== null) {
    const value = new Intl.NumberFormat(language).format(followers);
    parts.push(t('storyPage.writerFollowers', { count: followers, value }));
  }
  return parts.length === 0 ? null : parts.join(' · ');
}
