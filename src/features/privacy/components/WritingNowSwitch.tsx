/**
 * WritingNowSwitch: "Show me in Writing right now" in Settings › Privacy (HERO-2; Robert, 4 Dec
 * 2026, 21:11 UTC: the faces strip goes in with an opt-out).
 *
 * A switch (SettingSwitchRow, G11b) saved the moment it changes. On means the member's avatar and
 * name can show in the home page's faces strip while they write; it never shows what they write.
 * It starts on from 18 and is offered only to adults (PrivacySettingsSection hides it under 18;
 * the database never shows anyone younger, shows_in_writing_now_of()).
 * Who uses it: PrivacySettingsSection. What it calls: the onSave it is given
 * (set_shows_in_writing_now()).
 */
import { useState } from 'react';

import { SettingSwitchRow } from '@/features/settings/components/SettingSwitchRow';

import { usePrivacyTranslation } from '../registerPrivacyTranslations';

/** What the switch needs. */
interface WritingNowSwitchProps {
  saved: boolean;
  isSaving: boolean;
  onSave: (shouldShow: boolean) => Promise<void>;
}

/**
 * Renders the switch with its name and hint.
 *
 * @returns the switch row
 */
export function WritingNowSwitch({ saved, isSaving, onSave }: WritingNowSwitchProps) {
  const { t } = usePrivacyTranslation();
  const [isOn, setIsOn] = useState(saved);

  /** Shows the new state, saves it, and puts the old one back if the save is refused. */
  async function change(shouldShow: boolean) {
    setIsOn(shouldShow);
    await onSave(shouldShow).catch(() => setIsOn(!shouldShow));
  }

  return (
    <SettingSwitchRow
      id="privacy-writing-now"
      label={t('writingNow.label')}
      hint={t('writingNow.hint')}
      isOn={isOn}
      stateWord={t(isOn ? 'settings.on' : 'settings.off')}
      isDisabled={isSaving}
      onToggle={() => void change(!isOn)}
    />
  );
}
