/**
 * HowToSettingsBox: "This guide" in the editor's right column for a How-to chapter (COOK-3a,
 * board K02): the switch for "Sharp or power tools, heat or chemicals".
 *
 * Board K02: the Safety notes box is required when the writer ticks this in the chapter settings,
 * and readers then meet the notes before the steps, unfoldable. The switch saves with the guide
 * (risky_work in the fields), and the database refuses to publish a risky guide without notes
 * (layout_fields_missing()).
 * Who uses it: ChapterEditorPage (EditorSettingsColumn's layout box). What it calls: Switch.
 */
import { Switch } from '@/components/ui/Switch';

import type { HowToFieldsState } from '../hooks/useHowToFields';
import { useEditorTranslation } from '../registerEditorTranslations';

/**
 * Renders the box.
 *
 * @param props.howTo - the guide's state (useHowToFields)
 * @returns "This guide" with the risky-work switch and the line under it
 */
export function HowToSettingsBox({ howTo }: { howTo: HowToFieldsState }) {
  const { t } = useEditorTranslation();
  const noteId = 'how-to-risky-work-note';
  return (
    <section aria-labelledby="how-to-settings-heading" className="flex flex-col gap-4">
      <h2 id="how-to-settings-heading" className="m-0 type-subheading text-ink-heading">
        {t('howTo.thisGuide')}
      </h2>
      <div className="flex w-full items-center gap-3">
        <div className="min-w-0 grow">
          <p className="m-0 type-label text-ink-heading">{t('howTo.riskyWork')}</p>
          <p id={noteId} className="m-0 type-meta text-ink-muted">
            {t('howTo.riskyWorkNote')}
          </p>
        </div>
        <Switch
          label={t('howTo.riskyWork')}
          describedBy={noteId}
          isOn={howTo.draft.riskyWork}
          onToggle={() =>
            howTo.update((current) => ({ ...current, riskyWork: !current.riskyWork }))
          }
        />
      </div>
    </section>
  );
}
