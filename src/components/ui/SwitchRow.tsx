/**
 * SwitchRow: a switch with its name beside it on the page (S1-E11-106). The Switch itself gives its
 * name to screen readers only, so a row that shows nothing but the switch leaves everybody else
 * guessing what it turns off.
 *
 * The name stands at the left and the switch, with its word, at the right. The name on the page is
 * hidden from screen readers, because the switch already says the same words.
 * Who uses it: the staff Writers' hub page (WritingDaysSection, PromptPicksSection), a series'
 * settings (SeriesSettings) and the design system page. What it calls: Switch.
 * A row with a line of explanation under its name uses SettingSwitchRow or SettingsRow instead.
 */
import { Switch, type SwitchProps } from './Switch';

/**
 * Renders the row.
 *
 * @param props - what the Switch needs; its label is also the name shown on the page
 * @returns the name and the switch
 */
export function SwitchRow(props: SwitchProps) {
  return (
    <div className="flex items-center justify-between gap-4">
      <span aria-hidden="true" className="min-w-0 type-label text-ink-heading">
        {props.label}
      </span>
      <Switch {...props} />
    </div>
  );
}
