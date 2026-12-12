/**
 * MessageAdultsSwitch: "Let adults message me", which only 16 and 17-year-olds see and only they
 * can change (S1-E9-03; Q50: adults never message anyone under 16).
 * Who shows it: MessageSettingsSection and InboxSettingsPanel (board E15, NEWLOOK-9a). What it
 * calls: the save hook it is given, through SettingSwitchRow.
 */
import { useState } from 'react';

import { SettingSwitchRow } from '@/features/settings/components/SettingSwitchRow';

import { useMessagesTranslation } from '../registerMessagesTranslations';

import type { MessageChoicesProps } from './MessageAudienceChoices';

/**
 * "Let adults message me", for 16 and 17-year-olds only.
 *
 * @param props.settings - the saved message settings
 * @param props.saving - the save hook the section shares with the audience choices
 * @returns the switch with its name and hint (SettingSwitchRow, G11b)
 */
export function MessageAdultsSwitch({ settings, saving }: MessageChoicesProps) {
  const { t } = useMessagesTranslation();
  const [isAllowed, setIsAllowed] = useState(settings.adultsMayMessage);

  /** Shows the new state, saves it, and puts the old one back if the save is refused. */
  async function change(allowed: boolean) {
    setIsAllowed(allowed);
    await saving.saveAdultsMayMessage(allowed).catch(() => setIsAllowed(!allowed));
  }

  return (
    <SettingSwitchRow
      id="settings-adults"
      label={t('settings.adultsLabel')}
      hint={t('about.adultsHint')}
      isOn={isAllowed}
      stateWord={t(isAllowed ? 'settings.on' : 'settings.off')}
      isDisabled={saving.isSaving}
      onToggle={() => void change(!isAllowed)}
    />
  );
}
