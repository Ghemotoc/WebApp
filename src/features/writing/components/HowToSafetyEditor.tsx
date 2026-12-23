/**
 * HowToSafetyEditor: the Safety notes box of a How-to chapter (COOK-3a, board K02), placed before
 * the steps, as readers meet it ("never after them, so nobody meets it halfway through cutting").
 *
 * The notes are the writer's own words. They are required once the writer switches on "Sharp or
 * power tools, heat or chemicals" (HowToSettingsBox; layout_fields_missing() refuses a risky
 * guide without them), and optional otherwise; the hint says which.
 * Who uses it: HowToFieldsEditor. What it calls: Textarea.
 */
import { Textarea } from '@/components/ui/Textarea';

import type { HowToFieldsState } from '../hooks/useHowToFields';
import { useEditorTranslation } from '../registerEditorTranslations';

/** The most characters the notes take (the schema's 1,000). */
const MAXIMUM_SAFETY_NOTES_LENGTH = 1000;

/**
 * Renders the Safety notes box.
 *
 * @param props.howTo - the guide's state (useHowToFields)
 * @returns the box, with its problem once a publish was refused without the notes
 */
export function HowToSafetyEditor({ howTo }: { howTo: HowToFieldsState }) {
  const { t } = useEditorTranslation();
  const isMissing = howTo.isShowingProblems && howTo.problems.missing.includes('safety_notes');
  return (
    <Textarea
      id="how-to-safety-notes"
      label={t('howTo.safetyNotes')}
      hint={howTo.draft.riskyWork ? t('howTo.safetyHintRequired') : t('howTo.safetyHint')}
      value={howTo.draft.safetyNotes}
      rows={4}
      maxLength={MAXIMUM_SAFETY_NOTES_LENGTH}
      errorMessage={isMissing ? t('howTo.missing.safety_notes') : undefined}
      onChange={(event) =>
        howTo.update((current) => ({ ...current, safetyNotes: event.target.value }))
      }
    />
  );
}
