/**
 * settingsRowIds: the ids a SettingsRow gives its name and its meta line (NEWLOOK-7a, board D07),
 * so the control at the right can point at them (aria-labelledby, aria-describedby).
 * Who uses it: SettingsRow and the controls it holds on StorySettingsPage.
 * What it calls: nothing.
 */

/**
 * The id of a row's name.
 *
 * @returns "<id>-label"
 */
export function settingsRowLabelId(id: string): string {
  return `${id}-label`;
}

/**
 * The id of a row's meta line.
 *
 * @returns "<id>-hint"
 */
export function settingsRowHintId(id: string): string {
  return `${id}-hint`;
}
