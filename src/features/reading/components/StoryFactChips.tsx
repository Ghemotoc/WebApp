/**
 * StoryFactChips: the small boxes above a story's title (NEWLOOK-5a; board B01 `.shero .facts`):
 * the category, Ongoing or Completed, a fan fiction or parody tick, staff's "AI not disclosed"
 * label, and the rating with an "i" that says what it means.
 *
 * The board's genre box ("Mystery") and its Everyone / Young Adult / Adult words come with the
 * database part (docs/board-fixes.md, "B01 facts"); until then the rating says the ratings the
 * database has (All ages, 13+, 16+, 18+). Where the story can be read moved to "Labels from the
 * writer", as on the board.
 * The category box is a link to the category's page, which the old breadcrumb gave ("Read /
 * Fiction / title"; docs/board-fixes.md, "B01 breadcrumb").
 * A classic starts with "Classic" in place of Completed and ends with "43 of 495 parts" when some
 * of its parts aren't in the library (board B21; "parts" for every work, docs/board-fixes.md).
 * Who shows it: StoryHero. What it calls: InfoTooltip for the rating, listAddress for the link.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { listAddress, plainList } from '@/features/discovery/lib/listAddresses';

import { InfoTooltip } from '@/components/ui/InfoTooltip';

import { chapterUnitOf } from '@/lib/chapter-kinds';

import type { StoryPageData } from '../api/storyPage';
import { useMissingParts } from '../hooks/useMissingParts';

/** One fact box: 32 px, the field fill, the box line, Inter 600 13/18 (kit `.fact`). */
const factClassName =
  'inline-flex h-8 items-center gap-2 rounded-field border border-border bg-field px-3 type-meta font-semibold whitespace-nowrap text-ink-heading';

/**
 * The plain facts after the category, in the board's order: the state, then the writer's ticks
 * and staff's AI label.
 *
 * @param story - the story
 * @param t - the translate function
 * @returns the words of each box
 */
function plainFacts(story: StoryPageData, t: ReturnType<typeof useTranslation>['t']): string[] {
  // A classic is always finished, so it says Classic instead (board B21; it goes first, below).
  if (story.writer.classicAuthor !== null) return [];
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
 * Renders the boxes.
 *
 * @param props.story - the story
 * @returns the list of facts
 */
export function StoryFactChips({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  const rating = story.labels.rating;
  const ratingName = t(`rating.${rating}`, { ns: 'writing' });
  const isClassic = story.writer.classicAuthor !== null;
  // B21: a classic we only partly have says how many of its parts are in the library.
  const missing = useMissingParts(story.slug, isClassic);
  const have = story.chapters.filter((chapter) => chapter.status === 'published').length;
  return (
    <ul aria-label={t('storyPage.factsLabel')} className="m-0 flex list-none flex-wrap gap-2 p-0">
      {isClassic && <li className={factClassName}>{t('storyPage.classicFact')}</li>}
      {/* ANTHEM-FLAGS-1: an official national anthem says so (board B24). */}
      {story.writer.classicAuthor?.anthemKind === 'national_official' && (
        <li className={factClassName}>{t('storyPage.anthemFact')}</li>
      )}
      <li>
        <Link
          to={listAddress(plainList('category', story.categorySlug))}
          className={`${factClassName} no-underline hover:underline`}
        >
          {t(`categories.${story.categorySlug}`, {
            ns: 'writing',
            defaultValue: story.categorySlug,
          })}
        </Link>
      </li>
      {plainFacts(story, t).map((fact) => (
        <li key={fact} className={factClassName}>
          {fact}
        </li>
      ))}
      {/* relative: the tooltip opens under this box, not under the whole row. */}
      <li className={`relative ${factClassName}`}>
        {ratingName}
        <InfoTooltip
          isSmall
          tooltipId="story-rating-tip"
          buttonLabel={t('storyPage.ratingTipLabel', { rating: ratingName })}
          text={t(`storyPage.ratingTip.${rating}`)}
        />
      </li>
      {/* Board B19: a Poetry story ends its facts with how many poems readers can open. */}
      {chapterUnitOf(story.categorySlug) === 'poem' && (
        <li className={factClassName}>{t('storyPage.poemCountFact', { count: have })}</li>
      )}
      {missing.length > 0 && (
        <li className={factClassName}>
          {t('storyPage.partsInLibraryFact', { have, count: have + missing.length })}
        </li>
      )}
    </ul>
  );
}
