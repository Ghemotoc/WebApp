/**
 * StorySummary: the lilac hero at the top of the at-a-glance paper (story S1-E17-06; redrawn in
 * NEWLOOK-8a as board E21 draws it, the kit's .athero).
 *
 * Three columns from 1440 px: the 120 px cover; the writer's pen name (else the handle, S1-E17-36) as a kicker, the title, the
 * logline in Literata and a meta line with the writer's own writing status first in bold, then
 * the genre, the audience and the publishing route ("Drafting · Mystery · Young Adult · Chapter
 * by chapter on the site"); then the numbers: Words (the big number, "of 40,000 · 79% of the
 * target" and a bar), Chapters ("16 · 15 published, 1 draft") and a small quiet "Manage
 * chapters". Between 1024 and 1440 px the numbers drop under the words; on a phone everything
 * stacks. A book of poems shows its own numbers (PoemNumbers: Poems against the target, then Lines,
 * NEWLOOK-8a-2, board E38) and "Poem by poem" for its route.
 * Who uses it: AtAGlance. What it calls: StoryCoverArt and DrawnCover for the cover, MetaLine,
 * useMyNames (the writer's name), useStoryKindName, WordsProgress and ChaptersAtAGlance.
 */
import { useTranslation } from 'react-i18next';

import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { MetaLine } from '@/components/ui/MetaLine';
import { useMyNames } from '@/features/account/hooks/useMyNames';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import type { MyStory } from '@/features/writing/api/stories';

import type { StoryPlanPage } from '../api/storyPlans';
import { useStoryKindName } from '../hooks/useStoryKindName';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { ChaptersAtAGlance } from './ChaptersAtAGlance';
import { PoemNumbers } from './PoemNumbers';
import { WordsProgress } from './WordsProgress';

/** The cover, once the writer's story list has loaded (it holds the cover's choice). */
function SummaryCover({ story }: { story: MyStory | undefined }) {
  if (story === undefined) return null;
  const coverClasses = 'w-24 shrink-0 self-start min-[640px]:w-[120px]';
  return (
    <StoryCoverArt
      story={story}
      className={coverClasses}
      drawn={
        <DrawnCover
          title={story.title}
          choice={resolveCoverChoice(story)}
          size="tile"
          isDecorative
          className={coverClasses}
        />
      }
    />
  );
}

/**
 * The publishing route in words: a book of poems published one at a time says "Poem by poem"
 * (board E38) instead of "Chapter by chapter on …".
 */
function routeWords(t: ReturnType<typeof useAtlasTranslation>['t'], page: StoryPlanPage): string {
  const route = page.plan.publishingRoute;
  if (route === 'serial_here' && page.story.categorySlug === 'poetry') {
    return t('publishingRoute.serial_here_poems');
  }
  return t(`publishingRoute.${route}`);
}

/** The name readers see: the pen name when there is one, else the handle (S1-E17-36). */
function shownWriterName(names: ReturnType<typeof useMyNames>['names']): string {
  if (!names) return '';
  return names.penName === null || names.penName === '' ? (names.handle ?? '') : names.penName;
}

/** The writer's name as a kicker, the title, the logline and the meta line beside the cover. */
function SummaryText({ page, story }: { page: StoryPlanPage; story: MyStory | undefined }) {
  const { t } = useAtlasTranslation();
  const { t: tWriting } = useTranslation('writing');
  const { names } = useMyNames();
  // The first genre once the writer's story list has loaded (it holds the genres), else the
  // category the plan already knows.
  const kindName = useStoryKindName({
    genreSlugs: story?.genreSlugs ?? [],
    categorySlug: page.story.categorySlug,
  });
  const { plan } = page;
  const writerName = shownWriterName(names);
  return (
    <div className="flex min-w-0 flex-col">
      <h2 id="atlas-summary-title" className="m-0 type-h2 break-words text-ink-heading">
        {page.story.title}
      </h2>
      {writerName !== '' && <p className="m-0 mt-1 type-meta">{writerName}</p>}
      <p className="m-0 my-2 font-story type-long break-words text-ink">
        {plan.logline === '' ? t('summary.noLogline') : plan.logline}
      </p>
      <MetaLine
        facts={[
          { text: t(`writingStatus.${plan.writingStatus}`), kind: 'state' },
          { text: kindName },
          { text: tWriting(`rating.${page.story.rating}`) },
          // No route picked yet says nothing here: "Not decided yet" alone reads as a riddle.
          { text: plan.publishingRoute === 'undecided' ? '' : routeWords(t, page) },
        ]}
      />
    </div>
  );
}

/**
 * Renders the hero.
 *
 * @param props.page - the plan, from story_plan()
 * @param props.story - the same story from the writer's list (for the cover); undefined while loading
 * @returns the lilac box with the cover, the story and its numbers
 */
export function StorySummary({ page, story }: { page: StoryPlanPage; story: MyStory | undefined }) {
  const { t } = useAtlasTranslation();
  return (
    <section
      aria-label={t('summary.heading')}
      className="grid min-w-0 items-center gap-6 rounded-card border border-hero-line bg-hero p-6 min-[640px]:grid-cols-[120px_minmax(0,1fr)] min-[1440px]:grid-cols-[120px_minmax(0,1fr)_260px]"
    >
      <SummaryCover story={story} />
      <SummaryText page={page} story={story} />
      <div className="flex min-w-0 flex-col gap-4 min-[640px]:col-start-2 min-[1440px]:col-start-3">
        {page.story.categorySlug === 'poetry' ? (
          <PoemNumbers page={page} />
        ) : (
          <>
            <WordsProgress
              wordsWritten={page.chapters.wordsWritten}
              wordTarget={page.plan.wordTarget}
            />
            <ChaptersAtAGlance page={page} />
          </>
        )}
      </div>
    </section>
  );
}
