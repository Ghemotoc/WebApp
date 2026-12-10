/**
 * PoemNumbers: the numbers column of a book of poems' hero on At a glance (NEWLOOK-8a-2, board
 * E38's .athero).
 *
 * "Poems", "8", "of 30 · 27% of the target" with the bar (the target in its own unit: poems,
 * lines or words), then "Lines", "154 lines · 6 out, 1 draft, 1 scheduled" and a small quiet
 * "Manage poems" that opens the book's Chapters page. A book with no poems yet says so and offers
 * the new-poem button instead, as a novel's hero does.
 * Who uses it: StorySummary. What it calls: WordsProgress, NewChapterButton and
 * lib/planProgress.ts.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { NewChapterButton } from '@/features/writing/components/NewChapterButton';

import type { StoryPlanPage } from '../api/storyPlans';
import { writtenInUnit } from '../lib/planProgress';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { WordsProgress } from './WordsProgress';

/** The target's heading for each unit: "Poems", "Lines" or "Words". */
const headingKeys = {
  poems: 'wordsCard.headingPoems',
  lines: 'wordsCard.headingLines',
  words: 'words.heading',
} as const;

/**
 * "6 out, 1 draft, 1 scheduled": the poems by status, leaving out a status with none.
 *
 * @param page - the plan
 * @param t - the Atlas translator
 * @returns the words
 */
function statusLine(page: StoryPlanPage, t: ReturnType<typeof useAtlasTranslation>['t']) {
  const { publishedCount, draftCount, scheduledCount } = page.chapters;
  return [
    t('poetry.out', { count: publishedCount }),
    ...(draftCount > 0 ? [t('poetry.drafts', { count: draftCount })] : []),
    ...(scheduledCount > 0 ? [t('poetry.scheduled', { count: scheduledCount })] : []),
  ].join(', ');
}

/** "Lines", "154 lines · 6 out, 1 draft, 1 scheduled" and Manage poems. */
function LinesBlock({ page }: { page: StoryPlanPage }) {
  const { t, i18n } = useAtlasTranslation();
  const slug = page.story.slug;
  const { linesWritten, chapterCount } = page.chapters;
  const formatted = new Intl.NumberFormat(i18n.language).format(linesWritten);
  return (
    <div className="flex min-w-0 flex-col">
      <h3 className="m-0 type-meta font-normal">{t('poetry.linesHeading')}</h3>
      {chapterCount === 0 ? (
        <>
          <p className="m-0 type-body text-ink-muted">{t('poetry.none')}</p>
          <div className="mt-2 self-start">
            <NewChapterButton slug={slug} />
          </div>
        </>
      ) : (
        <>
          <p className="m-0 type-body">
            <span className="font-semibold text-ink-heading">
              {t('poetry.lines', { count: linesWritten, formatted })}
            </span>{' '}
            · {statusLine(page, t)}
          </p>
          <Link
            to={`/write/s/${slug}/chapters`}
            className={`${buttonClassName({ variant: 'secondary', size: 'small' })} mt-4 self-start`}
          >
            {t('poetry.manage')}
          </Link>
        </>
      )}
    </div>
  );
}

/**
 * Renders the column.
 *
 * @param props.page - the plan, from story_plan()
 * @returns the target block and the lines block
 */
export function PoemNumbers({ page }: { page: StoryPlanPage }) {
  const { t } = useAtlasTranslation();
  const unit = page.plan.targetUnit;
  const written = writtenInUnit(unit, {
    words: page.chapters.wordsWritten,
    lines: page.chapters.linesWritten,
    poems: page.chapters.chapterCount,
  });
  return (
    <>
      <WordsProgress
        wordsWritten={written}
        wordTarget={page.plan.wordTarget}
        heading={t(headingKeys[unit])}
      />
      <LinesBlock page={page} />
    </>
  );
}
