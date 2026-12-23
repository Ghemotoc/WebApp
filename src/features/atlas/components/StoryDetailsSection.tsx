/**
 * StoryDetailsSection: "Story details" on the at-a-glance page (story S1-E17-03).
 *
 * The title, genre and audience are the story's own (its title, category and rating from New
 * story and Story settings, S1-E3-01 and S1-E3-06), so a change here is the same change there
 * (one place for both sides). The logline, series name, word target, writing status and
 * publishing route are the plan's own and private. Every field saves by itself. Laid out as board
 * E21 draws it (NEWLOOK-8a, the kit's .afg): one form in two columns, 24 px apart and 16 px between
 * rows (one column under 640 px): Title and Genre, Rating (segments) and Writing status, Word
 * target and Publishing route, the Logline across both, then Series name with its hint.
 * Who uses it: AtAGlance. What it calls: useStoryPlan's saveStory and savePlan,
 * useStoryChoiceOptions for the genres and ratings, and the Plan*Field components.
 */
import {
  publishingRoutes,
  writingStatuses,
  type PlanFields,
  type StoryField,
  type StoryPlanPage,
} from '../api/storyPlans';
import { useStoryChoiceOptions } from '../hooks/useStoryChoiceOptions';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasFlatSection } from './AtlasFlatSection';
import { PlanSegmentField } from './PlanSegmentField';
import { PlanSelectField } from './PlanSelectField';
import { PlanTextField } from './PlanTextField';
import { WordTargetField } from './WordTargetField';

/** Saves one of the plan's own fields. */
type SavePlan = <Field extends keyof PlanFields>(
  field: Field,
  value: PlanFields[Field],
) => Promise<void>;

/** What the section needs. */
export interface StoryDetailsSectionProps {
  page: StoryPlanPage;
  saveStory: (field: StoryField, value: string) => Promise<void>;
  savePlan: SavePlan;
}

/** The story's own three: its title, genre and rating, which Story settings shares. */
function StoryOwnFields({ page, saveStory }: Omit<StoryDetailsSectionProps, 'savePlan'>) {
  const { t } = useAtlasTranslation();
  const { genreOptions, audienceOptions } = useStoryChoiceOptions(page.story.rating);
  return (
    <>
      <PlanTextField
        id="atlas-title"
        label={t('details.title')}
        maxLength={120}
        isValid={(title) => title.trim() !== ''}
        invalidMessage={t('details.titleRequired')}
        savedValue={page.story.title}
        save={async (title) => saveStory('title', title)}
      />
      {genreOptions.length > 0 && (
        <PlanSelectField
          id="atlas-genre"
          label={t('details.genre')}
          options={genreOptions}
          savedValue={page.story.categorySlug}
          save={async (slug) => saveStory('categorySlug', slug)}
          isLabelAbove
        />
      )}
      <PlanSegmentField
        id="atlas-audience"
        label={t('details.audience')}
        options={audienceOptions}
        savedValue={page.story.rating}
        save={async (rating) => saveStory('rating', rating)}
      />
    </>
  );
}

/** The plan's own short fields: writing status, word target and publishing route. */
function PlanShortFields({ page, savePlan }: Omit<StoryDetailsSectionProps, 'saveStory'>) {
  const { t } = useAtlasTranslation();
  return (
    <>
      <PlanSelectField
        id="atlas-writing-status"
        label={t('details.writingStatus')}
        options={writingStatuses.map((status) => ({
          value: status,
          label: t(`writingStatus.${status}`),
        }))}
        savedValue={page.plan.writingStatus}
        save={async (status) => savePlan('writingStatus', status as PlanFields['writingStatus'])}
        isLabelAbove
      />
      <WordTargetField
        savedTarget={page.plan.wordTarget}
        save={async (target) => savePlan('wordTarget', target)}
      />
      <PlanSelectField
        id="atlas-publishing-route"
        label={t('details.publishingRoute')}
        options={publishingRoutes.map((route) => ({
          value: route,
          label: t(`publishingRoute.${route}`),
        }))}
        savedValue={page.plan.publishingRoute}
        save={async (route) => savePlan('publishingRoute', route as PlanFields['publishingRoute'])}
        isLabelAbove
      />
    </>
  );
}

/**
 * Renders the section.
 *
 * @returns "Story details": the shared hint, then the two-column form (board E21)
 */
export function StoryDetailsSection({ page, saveStory, savePlan }: StoryDetailsSectionProps) {
  const { t } = useAtlasTranslation();
  return (
    <AtlasFlatSection headingId="atlas-details-heading" heading={t('details.heading')}>
      <p className="m-0 type-meta">{t('details.sharedHint')}</p>
      <div className="grid min-w-0 grid-cols-1 items-start gap-x-6 gap-y-4 min-[640px]:grid-cols-2">
        <StoryOwnFields page={page} saveStory={saveStory} />
        <PlanShortFields page={page} savePlan={savePlan} />
        <div className="min-[640px]:col-span-2">
          <PlanTextField
            id="atlas-logline"
            label={t('details.logline')}
            hint={t('details.loglineHint')}
            isMultiline
            maxLength={400}
            savedValue={page.plan.logline}
            save={async (logline) => savePlan('logline', logline)}
          />
        </div>
        <PlanTextField
          id="atlas-series-name"
          label={t('details.seriesName')}
          hint={t('details.seriesNameHint')}
          maxLength={120}
          savedValue={page.plan.seriesName}
          save={async (name) => savePlan('seriesName', name)}
        />
      </div>
    </AtlasFlatSection>
  );
}
