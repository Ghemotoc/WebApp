/**
 * AtAGlance: the paper and the right column of a story's at-a-glance page (story S1-E17-06;
 * redrawn in NEWLOOK-8a as board E21 draws it).
 *
 * On the paper: "At a glance" with the private note, the lilac hero (StorySummary: the story, its
 * words and its chapters), Story details, Linked project, Character fields and, under a line,
 * "Delete this story" as one row with its button at the right (the kit's .setrow). In the right
 * column (AtlasFrame's aside): the sky "First steps" card for the first three visits, then white
 * boxes with the characters and the chapters edited last.
 * Who uses it: StoryAtlasPage (AtAGlance on the paper, GlanceAside in the frame's aside). What it
 * calls: useStoryPlan for the savers; the section components.
 */
import { DeleteStoryControl } from '@/features/writing/components/DeleteStoryControl';
import type { MyStory } from '@/features/writing/api/stories';

import type { StoryPlanPage } from '../api/storyPlans';
import { useStoryPlan } from '../hooks/useStoryPlan';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasPageHeading } from './AtlasPageHeading';
import { BookDetailsSection } from './BookDetailsSection';
import { BookPartsSection } from './BookPartsSection';
import { CastAtAGlance } from './CastAtAGlance';
import { CharacterFieldsSection } from './CharacterFieldsSection';
import { FirstStepsCard } from './FirstStepsCard';
import { LinkedProjectSection } from './LinkedProjectSection';
import { NotesOverviewSection } from './NotesOverviewSection';
import { PlanStartsWithCard, SharedWithReadersCard } from './PlanStartsWithCard';
import { RecentChaptersList } from './RecentChaptersList';
import { StoryDetailsSection } from './StoryDetailsSection';
import { StorySummary } from './StorySummary';

/**
 * "Delete this story": one row under a line, the words on the left and the same two-step delete
 * as Story settings on the right (S1-E17-05, S1-E3-05; board E21's .setrow).
 */
function DeleteSection({ story }: { story: MyStory }) {
  const { t } = useAtlasTranslation();
  return (
    <section
      aria-labelledby="atlas-delete-heading"
      className="flex flex-wrap items-center gap-x-6 gap-y-3 border-t border-border pt-4"
    >
      <div className="flex min-w-0 flex-1 basis-64 flex-col">
        <h2 id="atlas-delete-heading" className="m-0 type-label font-semibold text-ink-heading">
          {t('delete.heading')}
        </h2>
        <p className="m-0 type-meta">{t('delete.note')}</p>
      </div>
      <DeleteStoryControl story={story} hasIntro={false} />
    </section>
  );
}

/**
 * Renders the paper's content.
 *
 * @param props.page - the plan, from story_plan()
 * @param props.story - the same story from the writer's list (for Delete); undefined while loading
 * @returns the heading, the hero and the sections
 */
export function AtAGlance({ page, story }: { page: StoryPlanPage; story: MyStory | undefined }) {
  const { t } = useAtlasTranslation();
  const { savePlan, saveStory } = useStoryPlan(page.story.slug);
  const slug = page.story.slug;
  // A book of poems has its own sections (board E38); every other book keeps board E21's.
  const isPoetry = page.story.categorySlug === 'poetry';
  return (
    <>
      <AtlasPageHeading title={t('atAGlance')} />
      <StorySummary page={page} story={story} />
      {isPoetry ? (
        <>
          <BookDetailsSection page={page} saveStory={saveStory} savePlan={savePlan} />
          <BookPartsSection slug={slug} />
          <NotesOverviewSection slug={slug} />
        </>
      ) : (
        <>
          <StoryDetailsSection page={page} saveStory={saveStory} savePlan={savePlan} />
          <LinkedProjectSection page={page} savePlan={savePlan} />
          <CharacterFieldsSection slug={slug} />
        </>
      )}
      {story !== undefined && <DeleteSection story={story} />}
    </>
  );
}

/**
 * Renders the right column: First steps, then what changed last.
 *
 * @param props.page - the plan, from story_plan()
 * @returns the column's parts
 */
export function GlanceAside({ page }: { page: StoryPlanPage }) {
  const { t } = useAtlasTranslation();
  return (
    <aside aria-label={t('glanceAside')} className="flex min-w-0 flex-col gap-4">
      {page.story.categorySlug === 'poetry' ? (
        // Board E38: what each category's plan starts with, then what readers see.
        <>
          <PlanStartsWithCard />
          <SharedWithReadersCard slug={page.story.slug} />
        </>
      ) : (
        <>
          <FirstStepsCard page={page} />
          <CastAtAGlance page={page} />
          <RecentChaptersList page={page} />
        </>
      )}
    </aside>
  );
}
