/**
 * StoryFactsLine: what a story is, in one line under its writer (S1-E20-02, board R4-SmallNumbers
 * of the design review, approved by Robert, 31 Dec 2026): "Play · 21 chapters · 32,640 words ·
 * Everyone · In 21 libraries". It replaces the boxes above the title (NEWLOOK-5a).
 *
 * In order: the category, a link to its page; Classic, or Ongoing or Completed with the writer's
 * fan fiction and parody ticks and staff's "AI not disclosed"; the chapters, or the poems of a
 * Poetry story (board B19); the words in them; the rating with an "i" that says what it means
 * (S1-E3-15); and how many readers have the story in their library. Every number shows from the
 * first one on, so the line never says zero.
 * A classic we only partly have says "43 of 495 parts" in place of its chapters (board B21), and
 * an official national anthem says so (ANTHEM-FLAGS-1, board B24).
 * Who shows it: StoryHero. What it calls: InfoTooltip for the rating, listAddress for the link,
 * publishedWordTotal (lib/storyPageNumbers.ts) and useMissingParts.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { InfoTooltip } from '@/components/ui/InfoTooltip';
import { listAddress, plainList } from '@/features/discovery/lib/listAddresses';
import { chapterUnitOf } from '@/lib/chapter-kinds';
import { hasSome } from '@/lib/publicCounts';

import type { StoryPageData } from '../api/storyPage';
import { useMissingParts } from '../hooks/useMissingParts';
import { publishedWordTotal } from '../lib/storyPageNumbers';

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
 * Renders the line.
 *
 * @param props.story - the story
 * @returns the list of facts, drawn as one line that wraps on a phone
 */
export function StoryFactsLine({ story }: { story: StoryPageData }) {
  const { t, i18n } = useTranslation('reading');
  const missing = useMissingParts(story.slug, story.writer.classicAuthor !== null);
  const { libraries } = story.stats;
  const facts = [...stateFacts(story, t), ...lengthFacts(story, missing.length, t, i18n.language)];
  return (
    <ul aria-label={t('storyPage.factsLabel')} className="meta-line items-center gap-y-1">
      <li>
        <Link
          to={listAddress(plainList('category', story.categorySlug))}
          className="hit-target text-link underline underline-offset-3"
        >
          {t(`categories.${story.categorySlug}`, {
            ns: 'writing',
            defaultValue: story.categorySlug,
          })}
        </Link>
      </li>
      {facts.map((fact) => (
        <li key={fact}>{fact}</li>
      ))}
      <RatingFact rating={story.labels.rating} />
      {hasSome(libraries) && (
        <li>
          {t('storyPage.inLibraries', {
            count: libraries,
            formatted: new Intl.NumberFormat(i18n.language).format(libraries),
          })}
        </li>
      )}
    </ul>
  );
}
