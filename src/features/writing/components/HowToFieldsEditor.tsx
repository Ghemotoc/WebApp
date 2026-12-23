/**
 * HowToFieldsEditor: what the paper shows in place of the text when a chapter's layout is How-to
 * (COOK-3a, board K02): the list of what is missing (only after a refused publish), then
 * the photo of the finished piece (S1-E3-14), Difficulty and time, Materials, Tools, Safety notes, Steps and The story behind it.
 *
 * Safety notes sit before the steps, never after them, as readers meet them (board K02). The
 * chapter's text is written from these boxes on every save (useHowToFields), so the writer never
 * types Markdown for a guide. The risky-work switch sits in the right column (HowToSettingsBox).
 * Who uses it: ChapterEditorPage (passed to EditorPaper as `recipeEditor`). What it calls:
 * LayoutPhotoSection, HowToFactsEditor, MaterialRowsEditor, ToolRowsEditor, HowToSafetyEditor and HowToStepsEditor.
 */
import { Textarea } from '@/components/ui/Textarea';

import type { HowToFieldsState } from '../hooks/useHowToFields';
import { useEditorTranslation } from '../registerEditorTranslations';

import { HowToFactsEditor } from './HowToFactsEditor';
import { HowToSafetyEditor } from './HowToSafetyEditor';
import { HowToStepsEditor } from './HowToStepsEditor';
import { LayoutPhotoSection } from './LayoutPhotoSection';
import { MaterialRowsEditor } from './MaterialRowsEditor';
import { MissingPartsList } from './MissingPartsList';
import { ToolRowsEditor } from './ToolRowsEditor';

/** The most characters in "The story behind it" (the schema's 4,000). */
const MAXIMUM_STORY_BEHIND_LENGTH = 4000;

/** After a refused publish: what still has to be filled in, as a list at the top. */
function MissingHowToParts({ howTo }: { howTo: HowToFieldsState }) {
  const { t } = useEditorTranslation();
  const { missing, emptySteps } = howTo.problems;
  if (!howTo.isShowingProblems) return null;
  return (
    <MissingPartsList
      title={t('howTo.missingTitle')}
      parts={[
        ...missing.map((part) => t(`howTo.missing.${part}`)),
        ...emptySteps.map((number) => t('howTo.stepEmpty', { number })),
      ]}
    />
  );
}

/**
 * Renders the guide's boxes.
 *
 * @param props.howTo - the guide's state (useHowToFields)
 * @returns the boxes, top to bottom in the order readers see them
 */
export function HowToFieldsEditor({ howTo }: { howTo: HowToFieldsState }) {
  const { t } = useEditorTranslation();
  return (
    <div className="mt-6 flex flex-col gap-8" aria-label={t('howTo.label')} role="group">
      <MissingHowToParts howTo={howTo} />
      <LayoutPhotoSection
        id="how-to-photo"
        heading={t('howTo.photo')}
        hint={t('howTo.photoHint')}
        picture={howTo.draft.picture}
        onChange={(picture) => howTo.update((current) => ({ ...current, picture }))}
      />
      <HowToFactsEditor howTo={howTo} />
      <MaterialRowsEditor howTo={howTo} />
      <ToolRowsEditor howTo={howTo} />
      <HowToSafetyEditor howTo={howTo} />
      <HowToStepsEditor howTo={howTo} />
      <Textarea
        id="how-to-story-behind"
        label={t('howTo.storyBehind')}
        hint={t('howTo.storyBehindHint')}
        value={howTo.draft.storyBehind}
        rows={5}
        maxLength={MAXIMUM_STORY_BEHIND_LENGTH}
        onChange={(event) =>
          howTo.update((current) => ({ ...current, storyBehind: event.target.value }))
        }
      />
    </div>
  );
}
