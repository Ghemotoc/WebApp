/**
 * StoryLabels: "Labels from the writer" on the story page (story S1-E3-06; since bundle CALM-7c in
 * the main column under the chapters, board New-Story and the handover's Step 3).
 *
 * A grid of labels and values, three across from 640 px and two on phones, each pair under a
 * hairline (board B01, bundle 2; DoD label rows), in the board's order: Fan fiction, Parody,
 * Rating, AI use, Language and Where to read, then the page's own: First published and Comments.
 * Ongoing or Completed is said once, in bold, in the hero's facts line (board B01; Robert, 24 Nov
 * 2026), so it has no row here. The rating row adds "hidden
 * from readers under 16" for 16+ and 18+, which says what the rating does. While the writer has
 * paused new comments, the Comments row says until when, in the reader's own local time (bundles
 * CALM-8 and CALM-8b). Under the list, "Content notes from the writer" with the writer's words,
 * when they left a note (S1-E3-06: readers see it before they open a chapter).
 * A classic has no writer to choose labels (board B21 draws none), so its section is "About this
 * work" without the Fan fiction, Parody and AI use rows (AUDIT-2, after-go-live audit 12 Dec 2026).
 * The board's "Quote cards" row waits for get_story_page() to send that setting (a follow-up).
 * Who uses it: StoryPage. What it calls: the pause helpers in lib/comment-pause.
 */
import { historicalYear } from '@/lib/historicalYear';
import type { TFunction } from 'i18next';
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

import { InfoTooltip } from '@/components/ui/InfoTooltip';
import { runningPauseEnd } from '@/lib/comment-pause';
import { languageMenuName } from '@/lib/language-names';
import { formatLocalDayAndTime } from '@/lib/local-time';
import { isForEveryone, ratingMinimumAge } from '@/schemas/storyRatings';

import type { StoryPageData } from '../api/storyPage';
import { languageAttributes } from '@/lib/text-direction';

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

/** The fan fiction row: "Yes", or "No, original story" (board New-Story). */
function fanFictionRowText(labels: StoryPageData['labels'], t: TFunction<'reading'>) {
  return labels.isFanFiction ? t('storyPage.yes') : t('storyPage.originalStory');
}

/** Where the story can be read: everywhere, or only in the app (S1-E3-08, GAPS-15; board B01). */
function whereToReadText(story: StoryPageData, t: TFunction<'reading'>) {
  return story.appOnly ? t('storyPage.appOnlyPill') : t('storyPage.readOnWebAndApps');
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
function firstPublishedRows(story: StoryPageData, t: TFunction<'reading'>) {
  const year = firstPublishedYear(story);
  if (year === null) return [];
  // BC-YEARS: a classic from before Christ reads "428 BC" ("428 î.Hr.").
  return [{ label: t('storyPage.firstPublishedLabel'), value: historicalYear(year, t) }];
}

/** One label and its value. */
interface LabelPair {
  label: string;
  value: ReactNode;
}

/**
 * The comments row: "Off", "On", or while the writer has paused new comments, "Paused until
 * Saturday 21 November, 18:40" (bundle CALM-8; the reader's own time, CALM-8b), the end written the way the paused
 * line under a chapter writes it.
 *
 * @param story - the story page's data
 * @param t - the reading namespace's translate function
 * @param language - the interface language, for the date
 * @returns the Comments row
 */
function commentsRows(story: StoryPageData, t: TFunction<'reading'>, language: string) {
  const label = t('storyPage.commentsLabel');
  if (!story.commentsEnabled) return [{ label, value: t('storyPage.commentsOff') }];
  // The page was read a little while ago, so a pause that has ended since counts as none.
  const pauseEnd = runningPauseEnd(story.commentsPausedUntil, new Date());
  if (pauseEnd === null) return [{ label, value: t('storyPage.commentsOn') }];
  const when = formatLocalDayAndTime(pauseEnd, language);
  return [{ label, value: t('storyPage.commentsPaused', { when }) }];
}

/**
 * The rows only a writer chooses: Fan fiction and Parody (before the rating), then AI use.
 *
 * @param labels - the story's labels
 * @param t - the reading namespace's translate function
 * @returns the three rows, in the board's order
 */
function writerChoiceRows(labels: StoryPageData['labels'], t: TFunction<'reading'>): LabelPair[] {
  return [
    { label: t('storyPage.fanFictionLabel'), value: fanFictionRowText(labels, t) },
    {
      label: t('storyPage.parodyLabel'),
      value: labels.isParody ? t('storyPage.yes') : t('storyPage.no'),
    },
    { label: t('storyPage.aiLabel'), value: aiRowText(labels, t) },
  ];
}

/**
 * Every row of the list, in the board's order, then the page's own rows.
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
  const { labels } = story;
  // AUDIT-2: a classic's author made none of the writer's choices, so those rows stay off.
  const isClassic = story.writer.classicAuthor !== null;
  const writerRows = isClassic ? [] : writerChoiceRows(labels, t);
  return [
    ...writerRows.slice(0, 2),
    { label: t('storyPage.ratingLabel'), value: <RatingValue rating={labels.rating} t={t} /> },
    ...writerRows.slice(2),
    {
      label: t('storyPage.languageLabel'),
      // S1-E3-01: any language of the world, named in the interface language by the browser.
      value: languageMenuName(story.languageCode, language),
    },
    { label: t('storyPage.whereToReadLabel'), value: whereToReadText(story, t) },
    ...firstPublishedRows(story, t),
    ...commentsRows(story, t, language),
  ];
}

/**
 * The pairs as board B01 draws them (kit `.dl`): one column, the label in the meta colour on the
 * left, the value semibold on the right, a fine line under each row.
 *
 * @param props.pairs - the rows
 * @returns the description list
 */
function LabelGrid({ pairs }: { pairs: LabelPair[] }) {
  return (
    <dl className="m-0 grid min-w-0">
      {pairs.map((pair) => (
        <div
          key={pair.label}
          className="flex min-w-0 justify-between gap-4 border-b border-border py-2"
        >
          <dt className="min-w-0 type-meta break-words text-ink-muted">{pair.label}</dt>
          <dd className="m-0 min-w-0 text-right font-semibold break-words text-ink">
            {pair.value}
          </dd>
        </div>
      ))}
    </dl>
  );
}

/**
 * Renders the section.
 *
 * @param props.story - the story page's data
 * @returns the heading, the list and the content note
 */
export function StoryLabels({ story }: { story: StoryPageData }) {
  const { t, i18n } = useTranslation('reading');
  return (
    <section aria-labelledby="story-labels-heading" className="grid min-w-0 content-start gap-4">
      <h2 id="story-labels-heading" className="m-0 type-heading break-words text-ink-heading">
        {t(
          story.writer.classicAuthor === null
            ? 'storyPage.labelsHeading'
            : 'storyPage.classicLabelsHeading',
        )}
      </h2>
      <LabelGrid pairs={labelRowsFor(story, t, i18n.language)} />
      {story.labels.contentNote !== '' && (
        // The content note box (kit `.cnote`): the box fill, 16 px round, 16 by 20 px inside.
        <div className="grid gap-1 rounded-card bg-surface px-5 py-4 text-ink">
          <h3 className="m-0 type-label font-semibold text-ink-heading">
            {t('storyPage.contentNoteHeading')}
          </h3>
          <p {...languageAttributes(story.languageCode)} className="m-0 type-body text-ink">
            {story.labels.contentNote}
          </p>
        </div>
      )}
    </section>
  );
}
