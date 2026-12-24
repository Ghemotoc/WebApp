/**
 * StoryWhoCanReadSection: "Who can read this story?" in Story settings, as board D07 draws it
 * (BOOKS D07, user story 5.7).
 *
 * Two rows (SettingsRow, NEWLOOK-7a): "Who can read it" with a drop-down (Public, Unlisted,
 * Private) and the chosen one's line under its name, and "App only" with a switch and its line.
 * App only combines with Public or Unlisted (NEW-1). The switch's line says that nothing changes
 * until the apps exist and staff turn 'app_only_stories' on (Q35, 16 Oct 2026, late evening), so
 * nobody is surprised.
 * Who uses it: StorySettingsPage. The New story wizard keeps its own step (StoryVisibilitySection).
 * What it calls: SettingsRow, Select, Switch and useFeatureFlags(); the answers are saved with the rest of the form by
 * updateMyStory().
 */
import { useTranslation } from 'react-i18next';

import { Select } from '@/components/ui/Select';
import { Switch } from '@/components/ui/Switch';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

import { storyVisibilities } from '@/schemas/story';
import { headingInSentence } from '@/lib/wordInSentence';
import type { SetStoryAnswer, StoryAnswers } from '../hooks/storyAnswers';
import { settingsRowHintId } from '../lib/settingsRowIds';

import { SettingsRow } from './SettingsRow';

/** What the section needs. */
export interface StoryWhoCanReadSectionProps {
  answers: StoryAnswers;
  set: SetStoryAnswer;
}

/**
 * "Who can read it" as board D07 draws it: a row with a drop-down (Public, Unlisted, Private) at
 * the right and, under the name, the chosen one's line ("Public: anyone can find it in Read,
 * search, tags and on your profile."), which the drop-down names as its description.
 *
 * @returns the row
 */
function VisibilityRow({ answers, set }: StoryWhoCanReadSectionProps) {
  const { t, i18n } = useTranslation('writing');
  const chosen = answers.visibility;
  // After the colon the line goes on in lower case, as the board writes it ("Public: anyone…").
  const line = t(`visibility.hints.${chosen}`);
  const hint = t('visibility.chosenHint', {
    name: t(`visibility.options.${chosen}`),
    hint: headingInSentence(line, i18n.language),
  });
  return (
    <SettingsRow id="story-visibility" label={t('visibility.label')} hint={hint}>
      <Select
        id="story-visibility-select"
        label={t('visibility.label')}
        options={storyVisibilities.map((visibility) => ({
          value: visibility,
          label: t(`visibility.options.${visibility}`),
        }))}
        value={chosen}
        onChange={(value) => {
          // Step 1: only a known visibility is kept; the drop-down offers nothing else.
          const picked = storyVisibilities.find((visibility) => visibility === value);
          if (picked !== undefined) set('visibility', picked);
        }}
        placement="form"
        descriptionId={settingsRowHintId('story-visibility')}
      />
    </SettingsRow>
  );
}

/**
 * The App only row: its name and line on the left, the switch on the right. The line is the
 * switch's description, so a screen reader hears it after the name.
 *
 * @returns the row
 */
function AppOnlySwitch({ answers, set }: StoryWhoCanReadSectionProps) {
  const { t } = useTranslation('writing');
  const { isOn } = useFeatureFlags();
  // Until the switch is on (it waits for the apps), the line says nothing changes yet.
  const chosen = answers.isAppOnly ? 'app_only' : 'web_and_app';
  const hint = isOn('app_only_stories', false) ? t(`readOn.hints.${chosen}`) : t('readOn.notYet');
  return (
    <SettingsRow id="story-app-only" label={t('whoCanReadCard.appOnly')} hint={hint}>
      <Switch
        label={t('whoCanReadCard.appOnly')}
        isOn={answers.isAppOnly}
        onToggle={() => set('isAppOnly', !answers.isAppOnly)}
        describedBy={settingsRowHintId('story-app-only')}
      />
    </SettingsRow>
  );
}

/**
 * Renders the card.
 *
 * @returns the two rows
 */
export function StoryWhoCanReadSection({ answers, set }: StoryWhoCanReadSectionProps) {
  // A fragment: each row is the box's own child, so the box draws a hairline between them.
  return (
    <>
      <VisibilityRow answers={answers} set={set} />
      <AppOnlySwitch answers={answers} set={set} />
    </>
  );
}
