/**
 * StoryFactsLine: what a story is, in two short lines under its writer (S1-E20-02, board
 * R4-SmallNumbers; two lines since S1-E20-13, board R8-StoryPage; both approved by Robert,
 * 31 Dec 2026): "Mystery · Ongoing · Updates on Fridays · Young Adult" and "15 chapters · 32,400
 * words · 3,912 reads · 640 likes · In 21 libraries".
 *
 * The first line says what kind of story it is: the category, a link to its page; Classic, or
 * Ongoing or Completed with the writer's fan fiction and parody ticks and staff's "AI not
 * disclosed"; the weekday the chapters come out on, or the day of the last one
 * (lib/updateRhythm.ts; never on a classic, which is finished); and the rating with an "i" that
 * says what it means (S1-E3-15).
 * The second line counts: the chapters, or the poems of a Poetry story (board B19); the words in
 * them; reads, likes and libraries. A reader sees a number from the first one on, so the line
 * never says zero; the writer sees the exact reads and likes, zero included (S1-E20-02).
 * The board says "readers", but the platform keeps daily read totals only, never who read
 * (architecture 1.6, `chapter_reads`), so the line says reads.
 * A classic we only partly have says "43 of 495 parts" in place of its chapters (board B21), and
 * an official national anthem says so (ANTHEM-FLAGS-1, board B24).
 * Who shows it: StoryHero. What it calls: InfoTooltip for the rating, listAddress for the link,
 * MetaLine for the numbers, publishedWordTotal (lib/storyPageNumbers.ts) and useMissingParts.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { InfoTooltip } from '@/components/ui/InfoTooltip';
import { MetaLine } from '@/components/ui/MetaLine';
import { listAddress, plainList } from '@/features/discovery/lib/listAddresses';
import { chapterUnitOf } from '@/lib/chapter-kinds';
import { formatLocalShortDate } from '@/lib/local-time';
import { hasSome } from '@/lib/publicCounts';

import type { StoryPageData } from '../api/storyPage';
import { useMissingParts } from '../hooks/useMissingParts';
import { publishedWordTotal } from '../lib/storyPageNumbers';
import { updateWeekday } from '../lib/updateRhythm';
import { useStoryPageTranslation } from '../registerStoryPageTranslations';

/** The reading namespace's translate function. */
type Translate = ReturnType<typeof useTranslation<'reading'>>['t'];

/**
 * The plain words after the category: what kind of work it is and its state, then the writer's
 * ticks and staff's AI label.
 *
 * @param story - the story
 * @param t - the translate function
 * @returns the words of each fact
 */
function stateFacts(story: StoryPageData, t: Translate): string[] {
  // A classic is always finished, so it says Classic instead (board B21).
  const author = story.writer.classicAuthor;
  if (author !== null) {
    const isAnthem = author.anthemKind === 'national_official';
    return isAnthem
      ? [t('storyPage.classicFact'), t('storyPage.anthemFact')]
      : [t('storyPage.classicFact')];
  }
  const facts = [t(`status.${story.completionStatus}`, { ns: 'writing' })];
  if (story.labels.isFanFiction) facts.push(t('pills.fanFiction', { ns: 'writing' }));
  if (story.labels.isParody) facts.push(t('pills.parody', { ns: 'writing' }));
  // Staff's label wins over the writer's answer (Q24), so it shows up here, where it is seen.
  if (story.labels.aiUndisclosedLabelled) {
    facts.push(t('aiDisclosure.undisclosed', { ns: 'writing' }));
  }
  return facts;
}

/**
 * How long the story is: its chapters, poems or parts, then its words.
 *
 * @param story - the story
 * @param missingParts - how many parts of a classic aren't in the library
 * @param t - the translate function
 * @param language - the interface language, for the numbers
 * @returns the facts that have something to count
 */
function lengthFacts(
  story: StoryPageData,
  missingParts: number,
  t: Translate,
  language: string,
): string[] {
  const facts: string[] = [];
  const have = story.chapters.filter((chapter) => chapter.status === 'published').length;
  if (missingParts > 0) {
    facts.push(t('storyPage.partsInLibraryFact', { have, count: have + missingParts }));
  } else if (have > 0) {
    const isPoetry = chapterUnitOf(story.categorySlug) === 'poem';
    facts.push(t(isPoetry ? 'storyPage.poemCountFact' : 'storyPage.chapterCount', { count: have }));
  }
  // No words while a chapter has no count yet, so the total is never too small.
  const words = publishedWordTotal(story);
  if (hasSome(words)) {
    const value = new Intl.NumberFormat(language).format(words);
    facts.push(t('storyPage.words', { count: words, value }));
  }
  return facts;
}

/**
 * When new chapters come: "Updates on Fridays" while the chapters of an ongoing story keep a
 * weekday, else "Updated 24 December".
 *
 * @param story - the story
 * @returns the words, or null for a classic and before any chapter is out
 */
function useUpdatesFact(story: StoryPageData): string | null {
  const { t, i18n } = useTranslation('reading');
  const { t: pageText } = useStoryPageTranslation();
  if (story.writer.classicAuthor !== null) return null;
  // Step 1: the weekday, worked out from the days the chapters came out on.
  const dates = story.chapters
    .map((chapter) => chapter.publishedAt)
    .filter((date): date is string => date !== null);
  const weekday = story.completionStatus === 'ongoing' ? updateWeekday(dates) : null;
  if (weekday !== null) return pageText(`updatesOn.${weekday}`);
  // Step 2: without one, the day of the last chapter.
  if (story.lastChapterPublishedAt === null) return null;
  const date = formatLocalShortDate(new Date(story.lastChapterPublishedAt), i18n.language);
  return t('storyPage.updated', { date });
}

/**
 * How many people found the story: reads, likes and libraries, each from the first one on. The
 * writer sees the exact reads and likes, zero included.
 *
 * @param story - the story
 * @param t - the translate function
 * @param language - the interface language, for the numbers
 * @returns the facts; none before the story is out
 */
function audienceFacts(story: StoryPageData, t: Translate, language: string): string[] {
  if (!story.isPublic) return [];
  const whole = new Intl.NumberFormat(language);
  const { reads, likes, libraries } = story.stats;
  const facts: string[] = [];
  if (story.isOwner || hasSome(reads)) {
    facts.push(t('storyPage.reads', { count: reads, value: whole.format(reads) }));
  }
  if (story.isOwner || hasSome(likes)) {
    facts.push(t('storyPage.likes', { count: likes, value: whole.format(likes) }));
  }
  if (hasSome(libraries)) {
    facts.push(
      t('storyPage.inLibraries', { count: libraries, formatted: whole.format(libraries) }),
    );
  }
  return facts;
}

/**
 * The rating with its "i".
 *
 * @returns the list item
 */
function RatingFact({ rating }: { rating: StoryPageData['labels']['rating'] }) {
  const { t } = useTranslation('reading');
  const ratingName = t(`rating.${rating}`, { ns: 'writing' });
  return (
    // relative: the tooltip opens under this fact, not under the whole line.
    <li className="relative inline-flex items-center gap-1">
      {ratingName}
      <InfoTooltip
        isSmall
        tooltipId="story-rating-tip"
        buttonLabel={t('storyPage.ratingTipLabel', { rating: ratingName })}
        text={t(`storyPage.ratingTip.${rating}`)}
      />
    </li>
  );
}

/**
 * The category, a link to its page.
 *
 * @returns the list item
 */
function CategoryFact({ categorySlug }: { categorySlug: string }) {
  const { t } = useTranslation('reading');
  return (
    <li>
      <Link
        to={listAddress(plainList('category', categorySlug))}
        className="hit-target font-semibold text-link underline underline-offset-3"
      >
        {t(`categories.${categorySlug}`, { ns: 'writing', defaultValue: categorySlug })}
      </Link>
    </li>
  );
}

/**
 * Renders the two lines.
 *
 * @param props.story - the story
 * @returns the two lists of facts, each drawn as one line that wraps on a phone
 */
export function StoryFactsLine({ story }: { story: StoryPageData }) {
  const { t, i18n } = useTranslation('reading');
  const missing = useMissingParts(story.slug, story.writer.classicAuthor !== null);
  const updates = useUpdatesFact(story);
  // Step 1: what the story is.
  const facts = updates === null ? stateFacts(story, t) : [...stateFacts(story, t), updates];
  // Step 2: how long it is and how many found it.
  const numbers = [
    ...lengthFacts(story, missing.length, t, i18n.language),
    ...audienceFacts(story, t, i18n.language),
  ];
  return (
    <div className="flex min-w-0 flex-col gap-1">
      <ul aria-label={t('storyPage.factsLabel')} className="meta-line items-center gap-y-1">
        <CategoryFact categorySlug={story.categorySlug} />
        {facts.map((fact) => (
          <li key={fact}>{fact}</li>
        ))}
        <RatingFact rating={story.labels.rating} />
      </ul>
      <MetaLine label={t('storyPage.statsLabel')} facts={numbers.map((text) => ({ text }))} />
    </div>
  );
}
