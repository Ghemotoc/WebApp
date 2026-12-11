/**
 * MessageAudienceChoices: "Who can message you", three radio buttons saved the moment one is
 * picked (story S1-E9-04 criterion 1). The choice shows at once and goes back if the save fails,
 * so it never looks stuck.
 * Who shows it: MessageSettingsSection (Settings › Messages) and InboxSettingsPanel (board E15,
 * NEWLOOK-9a), so a change in one shows in the other. What it calls: the save hook it is given.
 */
import { useState } from 'react';

import { choiceRowClassName } from '@/components/ui/choiceRowStyles';

import type { MessageAudience, MyMessageSettings } from '../api/messages';
import type { useSaveMessageSettings } from '../hooks/useMessageSettings';
import { useMessagesTranslation } from '../registerMessagesTranslations';

/** The three choices, in the order they are shown. */
const audiences: MessageAudience[] = ['everyone', 'people_i_follow', 'nobody'];

/** What the choices need. */
export interface MessageChoicesProps {
  settings: MyMessageSettings;
  saving: ReturnType<typeof useSaveMessageSettings>;
}

/**
 * The radio group "Who can message you", saved the moment one is picked.
 *
 * @param props.settings - the saved message settings
 * @param props.saving - the save hook the section shares with the adults switch
 * @returns the fieldset
 */
export function MessageAudienceChoices({ settings, saving }: MessageChoicesProps) {
  const { t } = useMessagesTranslation();
  const [chosen, setChosen] = useState(settings.audience);

  /** Shows the new choice, saves it, and puts the old one back if the save is refused. */
  async function choose(audience: MessageAudience) {
    const before = chosen;
    setChosen(audience);
    await saving.saveAudience(audience).catch(() => setChosen(before));
  }

  return (
    <fieldset
      className="m-0 flex flex-col gap-3 border-0 p-0"
      aria-describedby="message-audience-hint"
    >
      <legend className="mb-2 p-0 type-body font-semibold text-ink">
        {t('settings.whoLegend')}
      </legend>
      {audiences.map((audience) => (
        <label key={audience} className={choiceRowClassName}>
          <span className="flex items-center gap-3">
            <input
              type="radio"
              name="message-audience"
              value={audience}
              checked={chosen === audience}
              disabled={saving.isSaving}
              onChange={() => void choose(audience)}
              className="size-6 shrink-0 cursor-pointer accent-(--link)"
            />
            {t(`about.audience.${audience}`)}
          </span>
        </label>
      ))}
      <p id="message-audience-hint" className="m-0 type-meta text-ink-muted">
        {t(settings.ageGroup === 'adult' ? 'settings.adultHint' : 'settings.under18Hint')}
      </p>
    </fieldset>
  );
}
