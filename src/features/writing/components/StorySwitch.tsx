/**
 * StorySwitch: one on/off setting in Story settings › Comments and sharing (story S1-E3-05),
 * drawn as board D07's row since NEWLOOK-7a: the name and the line saying what on or off means
 * now at the left, the switch at the right (the shared Switch: 52 x 32 px, raspberry when on).
 * Moved out of StoryStatusSection.tsx in bundle CALM-8, when "Pause new comments" became its
 * third user.
 * Who uses it: StoryStatusSection (quote cards, picture sharing) and CommentPauseField.
 * What it calls: SettingsRow, Switch; it reports the flip upwards.
 */
import { Switch } from '@/components/ui/Switch';

import { settingsRowHintId } from '../lib/settingsRowIds';

import { SettingsRow } from './SettingsRow';

/** What one switch needs. */
export interface StorySwitchProps {
  /** Starts the ids of the name and the line, which must be unique on the page. */
  idPrefix: string;
  label: string;
  isOn: boolean;
  /** The line under the name saying what on or off means now. */
  note: string;
  onToggle: () => void;
  /** The id of one more line the switch is described by, such as the pause's end under it. */
  alsoDescribedBy?: string;
}

/**
 * One on/off row. Screen readers hear the name, "switch", on or off, and the line
 * (aria-describedby).
 *
 * @returns the row
 */
export function StorySwitch(props: StorySwitchProps) {
  const { idPrefix, label, isOn, note, onToggle, alsoDescribedBy } = props;
  // The row's own line first, then the extra line when there is one.
  const describedBy = [settingsRowHintId(idPrefix), alsoDescribedBy].filter(Boolean).join(' ');
  return (
    <SettingsRow id={idPrefix} label={label} hint={note}>
      <Switch
        label={label}
        isOn={isOn}
        onToggle={onToggle}
        describedBy={describedBy}
      />
    </SettingsRow>
  );
}
