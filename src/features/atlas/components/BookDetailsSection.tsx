/**
 * BookDetailsSection: "Book details" on a book of poems' At a glance (NEWLOOK-8a-2, board E38).
 *
 * Two columns as E38 draws them: Title and Kind of poems, Rating (segments) and Writing status,
 * then Target: the number and, beside it, what it counts (poems, lines or words). Every field
 * saves by itself. The title and rating are the story's own (Story settings shares them); the
 * rest is the plan's and private. Under them the builder keeps the Logline and the Publishing
 * route of a novel's Story details, which E38 leaves out but the hero still shows ("Small poems
 * for the coldest months…", "Poem by poem"), so they stay changeable (docs/board-fixes.md).
 * Who uses it: AtAGlance (books of poems). What it calls: useStoryChoiceOptions for the ratings and
 * the Plan*Field components.
 */
import {
  publishingRoutes,
  writingStatuses,
  type PlanFields,
  type StoryField,
  type StoryPlanPage,
} from '../api/storyPlans';
import { useStoryChoiceOptions } from '../hooks/useStoryChoiceOptions';
import { poemKinds, targetUnits } from '../lib/planAreas';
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
export interface BookDetailsSectionProps {
  page: StoryPlanPage;
  saveStory: (field: StoryField, value: string) => Promise<void>;
  savePlan: SavePlan;
}

/** Title, Kind of poems, Rating and Writing status, in the board's order. */
function BookFirstFields({ page, saveStory, savePlan }: BookDetailsSectionProps) {
  const { t } = useAtlasTranslation();
  const { audienceOptions } = useStoryChoiceOptions(page.story.rating);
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
      <PlanSelectField
        id="atlas-poem-kind"
        label={t('poetry.details.kind')}
        options={[
          { value: '', label: t('poetry.details.kindNone') },
          ...poemKinds.map((kind) => ({ value: kind, label: t(`poetry.kinds.${kind}`) })),
        ]}
        savedValue={page.plan.poemKind}
        save={async (kind) => savePlan('poemKind', kind as PlanFields['poemKind'])}
        isLabelAbove
      />
      <PlanSegmentField
        id="atlas-audience"
        label={t('details.audience')}
        options={audienceOptions}
        savedValue={page.story.rating}
        save={async (rating) => saveStory('rating', rating)}
      />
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
    </>
  );
}

/** Target: the number, then what it counts beside it (board E38). */
function TargetFields({ page, savePlan }: Pick<BookDetailsSectionProps, 'page' | 'savePlan'>) {
  const { t } = useAtlasTranslation();
  return (
    <div className="flex min-w-0 flex-wrap items-end gap-x-4 gap-y-2 min-[640px]:col-span-2">
      <div className="w-28">
        <WordTargetField
          label={t('poetry.details.target')}
          invalidMessage={t('poetry.details.targetInvalid')}
          savedTarget={page.plan.wordTarget}
          save={async (target) => savePlan('wordTarget', target)}
        />
      </div>
      <PlanSegmentField
        id="atlas-target-unit"
        label={t('poetry.details.unitLegend')}
        isLabelVisible={false}
        options={targetUnits.map((unit) => ({ value: unit, label: t(`poetry.units.${unit}`) }))}
        savedValue={page.plan.targetUnit}
        save={async (unit) => savePlan('targetUnit', unit as PlanFields['targetUnit'])}
      />
    </div>
  );
}

/**
 * Renders the section.
 *
 * @returns "Book details": the two-column form (board E38)
 */
export function BookDetailsSection({ page, saveStory, savePlan }: BookDetailsSectionProps) {
  const { t } = useAtlasTranslation();
  return (
    <AtlasFlatSection headingId="atlas-book-details-heading" heading={t('poetry.details.heading')}>
      <div className="grid min-w-0 grid-cols-1 items-start gap-x-6 gap-y-4 min-[640px]:grid-cols-2">
        <BookFirstFields page={page} saveStory={saveStory} savePlan={savePlan} />
        <TargetFields page={page} savePlan={savePlan} />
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
        <PlanSelectField
          id="atlas-publishing-route"
          label={t('details.publishingRoute')}
          options={publishingRoutes.map((route) => ({
            value: route,
            label: t(
              route === 'serial_here'
                ? 'publishingRoute.serial_here_poems'
                : `publishingRoute.${route}`,
            ),
          }))}
          savedValue={page.plan.publishingRoute}
          save={async (route) =>
            savePlan('publishingRoute', route as PlanFields['publishingRoute'])
          }
          isLabelAbove
        />
      </div>
    </AtlasFlatSection>
  );
}
