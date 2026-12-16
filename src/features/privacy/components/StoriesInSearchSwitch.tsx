/**
 * StoriesInSearchSwitch: "Show my stories in search engines" in Settings › Privacy (INDEX-16;
 * Robert, 16 Dec 2026, 18:27 UTC: 16 and 17-year-olds "can choose if they want it to be indexed.
 * By default, they are not indexed.").
 *
 * A switch (SettingSwitchRow, G11b) saved the moment it changes. On means search engines may list
 * the front pages of the member's public stories (title, blurb and name); chapters never. It
 * starts off from 16 to 17 and on from 18, and is offered only from 16 (PrivacySettingsSection
 * hides it below; the database never lists anyone younger, story_writer_allows_search()).
 * Who uses it: PrivacySettingsSection. What it calls: the onSave it is given
 * (set_shows_stories_in_search()).
 */
import { useState } from 'react';

import { SettingSwitchRow } from '@/features/settings/components/SettingSwitchRow';

import { usePrivacyTranslation } from '../registerPrivacyTranslations';

/** What the switch needs. */
interface StoriesInSearchSwitchProps {
  saved: boolean;
  isSaving: boolean;
  onSave: (shouldShow: boolean) => Promise<void>;
}

/**
 * Renders the switch with its name and hint.
 *
 * @returns the switch row
 */
export function StoriesInSearchSwitch({ saved, isSaving, onSave }: StoriesInSearchSwitchProps) {
  const { t } = usePrivacyTranslation();
  const [isOn, setIsOn] = useState(saved);

  /** Shows the new state, saves it, and puts the old one back if the save is refused. */
  async function change(shouldShow: boolean) {
    setIsOn(shouldShow);
    await onSave(shouldShow).catch(() => setIsOn(!shouldShow));
  }

  return (
    <SettingSwitchRow
      id="privacy-stories-in-search"
      label={t('storiesInSearch.label')}
      hint={t('storiesInSearch.hint')}
      isOn={isOn}
      stateWord={t(isOn ? 'settings.on' : 'settings.off')}
      isDisabled={isSaving}
      onToggle={() => void change(!isOn)}
    />
  );
}
