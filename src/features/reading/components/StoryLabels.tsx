/**
 * StoryLabels: the one box of facts at the right of the story page (story S1-E3-06; one box since
 * S1-E20-13, board R8-StoryPage; approved by Robert, 31 Dec 2026): "About this story", on a classic
 * "About this work", and on a classic in several languages "About this edition".
 *
 * Each fact is a row of a label and a value and stands once on the page. A row shows only when it
 * says something: Rating, AI use and Language always; Fan fiction and Parody only when the writer
 * ticked them; "Where to read" only for a story in the app alone; Comments only while they are off
 * or paused, until when in the reader's own time (CALM-8b). "First published" is the year. The
 * rating says "hidden from readers under 16" for 16+ and 18+.
 * A classic has no writer to choose labels, so it has no Fan fiction, Parody or AI use (AUDIT-2). Its
 * rows go on with the languages (EditionFactRows) and where the text comes from (ClassicCredit),
 * and its tags stand in the same box. Last, the writer's content note, which readers see before
 * they open a chapter.
 * The board's "Quote cards" row waits for get_story_page() to send that setting (a follow-up).
 * Who uses it: StorySideColumn. What it calls: the pause helpers in lib/comment-pause, BoxCard and the
 * rows named above.
 */
import { historicalYear } from '@/lib/historicalYear';
import type { TFunction } from 'i18next';
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

import { BoxCard } from '@/components/ui/BoxCard';
import { InfoTooltip } from '@/components/ui/InfoTooltip';
import { runningPauseEnd } from '@/lib/comment-pause';
import { languageMenuName } from '@/lib/language-names';
import { formatLocalDayAndTime } from '@/lib/local-time';
import { isForEveryone, ratingMinimumAge } from '@/schemas/storyRatings';

import type { StoryPageData } from '../api/storyPage';
import { useEditionsTranslation } from '../registerEditionsTranslations';
import { languageAttributes } from '@/lib/text-direction';

import { ClassicCredit } from './ClassicCredit';
import { EditionFactRows } from './EditionFactRows';
import { FactRow } from './FactRow';
import { StoryTagChips } from './StoryTagChips';

/** One label and its value. */
interface LabelPair {
  label: string;
  value: ReactNode;
}

/** The rating row: "Young Adult · hidden from readers under 16"; Everyone says only the name. */
function ratingRowText(rating: StoryPageData['labels']['rating'], t: TFunction<'reading'>) {
  const name = t(`rating.${rating}`, { ns: 'writing' });
  // Nobody under 13 has an account, so 13_plus hides the story from no reader (docs/board-fixes.md).
  if (isForEveryone(rating)) return name;
  return t('storyPage.ratingHidden', { rating: name, age: ratingMinimumAge[rating] });
}

/**
 * The rating's value with the "i" that says what it means (board B01: "Young Adult (i)").
 *
 * @returns the words and the tooltip
 */
function RatingValue(props: {
  rating: StoryPageData['labels']['rating'];
  t: TFunction<'reading'>;
}) {
  const { rating, t } = props;
  return (
    <span className="relative inline-flex items-center gap-2">
      {ratingRowText(rating, t)}
      <InfoTooltip
        isSmall
        tooltipId="story-rating-label-tip"
        buttonLabel={t('storyPage.ratingTipLabel', {
          rating: t(`rating.${rating}`, { ns: 'writing' }),
        })}
        text={t(`storyPage.ratingTip.${rating}`)}
      />
    </span>
  );
}

/** The AI row: the writer's answer, or the staff label when one was added (Q24). */
function aiRowText(labels: StoryPageData['labels'], t: TFunction<'reading'>) {
  if (labels.aiUndisclosedLabelled) return t('aiDisclosure.undisclosed', { ns: 'writing' });
  return t(`aiDisclosure.${labels.aiDisclosure}`, { ns: 'writing' });
}

/**
 * The year shown as "First published" (Robert, 6 Nov 2026): for a classic, the year the work was
 * first published anywhere, as staff saved it (none while it isn't confirmed); for a writer's own
 * story, the year its first chapter went out here, so it fills itself in the moment the story
 * starts.
 *
 * @param story - the story page's data
 * @returns the year, or null while nothing is published yet (the row is then left out)
 */
function firstPublishedYear(story: StoryPageData): number | null {
  // Step 1: a classic shows only its real publication year, never the day we added it here;
  // a classic whose year isn't confirmed yet shows no row.
  const classicAuthor = story.writer.classicAuthor;
  if (classicAuthor !== null) return classicAuthor.firstPublishedYear;
  // Step 2: otherwise the year of the first published chapter, in the reader's own time zone.
  if (story.firstPublishedAt === null) return null;
  return new Date(story.firstPublishedAt).getFullYear();
}

/**
 * The "First published" row, or nothing while the story has no published chapter.
 *
 * @returns zero or one label row
 */
function firstPublishedRows(story: StoryPageData, t: TFunction<'reading'>): LabelPair[] {
  const year = firstPublishedYear(story);
  if (year === null) return [];
  // BC-YEARS: a classic from before Christ reads "428 BC" ("428 î.Hr.").
  return [{ label: t('storyPage.firstPublishedLabel'), value: historicalYear(year, t) }];
}

/**
 * The comments row, only while a reader can't comment: "Off", or while the writer has paused new
 * comments, "Paused until Saturday 21 November, 18:40" (bundle CALM-8; the reader's own time,
 * CALM-8b), the end written the way the paused line under a chapter writes it.
 *
 * @param story - the story page's data
 * @param t - the reading namespace's translate function
 * @param language - the interface language, for the date
 * @returns zero or one row
 */
function commentsRows(
  story: StoryPageData,
  t: TFunction<'reading'>,
  language: string,
): LabelPair[] {
  const label = t('storyPage.commentsLabel');
  if (!story.commentsEnabled) return [{ label, value: t('storyPage.commentsOff') }];
  // The page was read a little while ago, so a pause that has ended since counts as none.
  const pauseEnd = runningPauseEnd(story.commentsPausedUntil, new Date());
  if (pauseEnd === null) return [];
  const when = formatLocalDayAndTime(pauseEnd, language);
  return [{ label, value: t('storyPage.commentsPaused', { when }) }];
}

/**
 * The rows that only a writer chooses: Fan fiction and Parody when ticked, and AI use.
 *
 * @param story - the story page's data
 * @param t - the reading namespace's translate function
 * @returns the rows; none for a classic, whose author made no such choice (AUDIT-2)
 */
function writerChoiceRows(story: StoryPageData, t: TFunction<'reading'>): LabelPair[] {
  if (story.writer.classicAuthor !== null) return [];
  const { labels } = story;
  const ticked: [boolean, string][] = [
    [labels.isFanFiction, t('storyPage.fanFictionLabel')],
    [labels.isParody, t('storyPage.parodyLabel')],
  ];
  return [
    ...ticked
      .filter(([isTicked]) => isTicked)
      .map(([, label]) => ({ label, value: t('storyPage.yes') })),
    { label: t('storyPage.aiLabel'), value: aiRowText(labels, t) },
  ];
}

/**
 * The rows that every story can have, in the board's order.
 *
 * @param story - the story page's data
 * @param t - the reading namespace's translate function
 * @param language - the interface language, for dates and the story language's name
 * @returns the rows
 */
function labelRowsFor(
  story: StoryPageData,
  t: TFunction<'reading'>,
  language: string,
): LabelPair[] {
  return [
    {
      label: t('storyPage.ratingLabel'),
      value: <RatingValue rating={story.labels.rating} t={t} />,
    },
    {
      label: t('storyPage.languageLabel'),
      // S1-E3-01: any language of the world, named in the interface language by the browser.
      value: languageMenuName(story.languageCode, language),
    },
    ...writerChoiceRows(story, t),
    // S1-E3-08, GAPS-15: nearly every story is on the website and in the apps, so only the other
    // case is worth a row.
    ...(story.appOnly
      ? [{ label: t('storyPage.whereToReadLabel'), value: t('storyPage.appOnlyPill') }]
      : []),
    ...firstPublishedRows(story, t),
    ...commentsRows(story, t, language),
  ];
}

/**
 * The box's title: what the facts are about.
 *
 * @param story - the story page's data
 * @returns the words
 */
function useFactsTitle(story: StoryPageData): string {
  const { t } = useTranslation('reading');
  const { t: editionText } = useEditionsTranslation();
  if (story.writer.classicAuthor === null) return t('storyPage.factsLabel');
  return story.editions.length > 1
    ? editionText('about.heading')
    : t('storyPage.classicLabelsHeading');
}

/**
 * The writer's own words on what a reader may want to know first.
 *
 * @returns the heading and the note, or nothing without a note
 */
function ContentNote({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  const { contentNote } = story.labels;
  if (contentNote === '') return null;
  return (
    <div className="grid gap-1">
      <h3 className="m-0 type-label font-semibold text-ink-heading">
        {t('storyPage.contentNoteHeading')}
      </h3>
      <p {...languageAttributes(story.languageCode)} className="m-0 type-body wrap-anywhere">
        {contentNote}
      </p>
    </div>
  );
}

/**
 * Renders the box.
 *
 * @param props.story - the story page's data
 * @returns the title, the rows, a classic's tags and the content note
 */
export function StoryLabels({ story }: { story: StoryPageData }) {
  const { t, i18n } = useTranslation('reading');
  const { classicAuthor } = story.writer;
  // A translation in several languages names its translator among the language rows already.
  const isTranslatorNamed =
    story.editions.length > 1 &&
    story.edition?.isOriginal === false &&
    story.edition.translatorName !== null;
  return (
    <BoxCard title={useFactsTitle(story)}>
      <dl className="m-0 grid min-w-0">
        {labelRowsFor(story, t, i18n.language).map(({ label, value }) => (
          <FactRow key={label} label={label}>
            {value}
          </FactRow>
        ))}
        <EditionFactRows story={story} />
        {classicAuthor !== null && (
          <ClassicCredit author={classicAuthor} isTranslatorNamed={isTranslatorNamed} />
        )}
      </dl>
      {classicAuthor !== null && (
        <StoryTagChips tags={story.tags} prompt={story.writingPrompt ?? null} isInBox />
      )}
      <ContentNote story={story} />
    </BoxCard>
  );
}
