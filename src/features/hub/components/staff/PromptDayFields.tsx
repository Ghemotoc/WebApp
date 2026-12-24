/**
 * PromptDayFields: when a prompt runs, on the staff form: the start day, and for a campaign also
 * the last day and the campaign's page (bundle GAPS-12c; campaigns: S1-E11-104).
 *
 * Who shows it: PromptForm. What it calls: the onChange it is given.
 */
import { TextInput } from '@/components/ui/TextInput';

import type { PromptDraft } from '../../api/hubPrompts';
import { useHubTranslation } from '../../registerHubTranslations';

/** What the fields need. */
interface PromptDayFieldsProps {
  /** The start of each field's id, one per open form. */
  idPrefix: string;
  draft: PromptDraft;
  onChange: (draft: PromptDraft) => void;
}

/**
 * Renders the days.
 *
 * @returns the start day, and a campaign's other two fields
 */
export function PromptDayFields({ idPrefix, draft, onChange }: PromptDayFieldsProps) {
  const { t } = useHubTranslation();
  const isCampaign = draft.kind === 'campaign';
  return (
    <>
      <TextInput
        id={`${idPrefix}-day`}
        type="date"
        label={t('hubStaff.prompts.dayLabel')}
        hint={t(isCampaign ? 'hubStaff.campaigns.dayHint' : 'hubStaff.prompts.dayHint')}
        value={draft.startsOn}
        onChange={(event) => onChange({ ...draft, startsOn: event.target.value })}
      />
      {isCampaign && (
        <>
          <TextInput
            id={`${idPrefix}-last-day`}
            type="date"
            label={t('hubStaff.campaigns.lastDayLabel')}
            hint={t('hubStaff.campaigns.lastDayHint')}
            // The browser's own calendar offers no day before the first one.
            min={draft.startsOn}
            value={draft.endsOn}
            onChange={(event) => onChange({ ...draft, endsOn: event.target.value })}
          />
          <TextInput
            id={`${idPrefix}-page`}
            label={t('hubStaff.campaigns.pageLabel')}
            hint={t('hubStaff.campaigns.pageHint')}
            value={draft.campaignSlug}
            onChange={(event) => onChange({ ...draft, campaignSlug: event.target.value })}
          />
        </>
      )}
    </>
  );
}
