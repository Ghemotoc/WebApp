/**
 * PromptPicksSection: Staff › Hub › Prompt picks (NEWLOOK-3c; board A03; Robert, 5 Dec 2026,
 * 17:05 UTC: an evergreen, staff-run community feature). Staff switch the hub section on or
 * off, pick a prompt, then choose up to three of its stories from the suggestions (most likes
 * first, reads breaking ties) and publish them with a reason for the audit log.
 * Who shows it: StaffHubPage. What it calls: useStaffPrompts (the prompts to choose from),
 * useStaffPromptPicks and useFeatureFlags (the switch), SwitchRow and PromptPicksForm.
 */
import { useState } from 'react';

import { Notice } from '@/components/ui/Notice';
import { Select } from '@/components/ui/Select';
import { SwitchRow } from '@/components/ui/SwitchRow';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

import type { StaffPromptPicks } from '../../api/hubPromptPicks';
import { useStaffPromptPicks } from '../../hooks/useStaffPromptPicks';
import { useStaffPrompts } from '../../hooks/useStaffPrompts';
import { useHubTranslation } from '../../registerHubTranslations';

import { PromptPicksForm } from './PromptPicksForm';

/** The prompts staff can pick from, as the staff prompt list gives them. */
type StaffPromptList = ReturnType<typeof useStaffPrompts>['prompts']['data'];

/**
 * The drop-down of prompts, or a line saying there are none yet.
 *
 * @returns the chooser
 */
function PromptChooser(props: {
  prompts: StaffPromptList;
  promptId: string | null;
  onChoose: (promptId: string) => void;
}) {
  const { t } = useHubTranslation();
  if (props.prompts === undefined) return null;
  if (props.prompts.length === 0 || props.promptId === null) {
    return <p className="m-0 text-ink-muted">{t('hubStaff.promptPicks.noPrompts')}</p>;
  }
  return (
    <Select
      id="staff-prompt-picks-prompt"
      label={t('hubStaff.promptPicks.promptLabel')}
      isLabelVisible
      placement="form"
      value={props.promptId}
      onChange={props.onChoose}
      options={props.prompts.map((prompt) => ({
        value: prompt.id,
        label: `${prompt.startsOn} · ${prompt.words.en ?? ''}`,
      }))}
    />
  );
}

/**
 * The on/off switch for the hub section.
 *
 * @returns the switch
 */
function ShownSwitch(props: { isShown: boolean; isBusy: boolean; onToggle: () => void }) {
  const { t } = useHubTranslation();
  return (
    <SwitchRow
      label={t('hubStaff.promptPicks.switchLabel')}
      stateWord={props.isShown ? t('hubStaff.promptPicks.shown') : t('hubStaff.promptPicks.hidden')}
      isOn={props.isShown}
      isDisabled={props.isBusy}
      onToggle={props.onToggle}
    />
  );
}

/**
 * Which prompt staff are picking from: the one they chose, or else the newest.
 *
 * @returns the prompt list, the prompt's ID (null while none exists) and the chooser
 */
function useChosenPrompt() {
  const { prompts } = useStaffPrompts();
  const [chosenId, setChosenId] = useState<string | null>(null);
  const promptId = chosenId ?? prompts.data?.[0]?.id ?? null;
  return { prompts, promptId, setChosenId };
}

/**
 * Whether the hub shows the section: the answer for the chosen prompt, else the app's flags.
 *
 * @param state - the staff view, once read
 * @returns true when shown
 */
function useIsShown(state: StaffPromptPicks | undefined): boolean {
  const { isOn } = useFeatureFlags();
  return state?.isShown ?? isOn('prompt_picks', true);
}

/**
 * Renders the section.
 *
 * @returns the section
 */
export function PromptPicksSection() {
  const { t } = useHubTranslation();
  const { prompts, promptId, setChosenId } = useChosenPrompt();
  const picks = useStaffPromptPicks(promptId);
  const isShown = useIsShown(picks.state.data);
  return (
    <section aria-labelledby="staff-hub-prompt-picks" className="flex max-w-[720px] flex-col gap-4">
      <h2 id="staff-hub-prompt-picks" className="m-0 type-heading text-ink-heading">
        {t('hubStaff.promptPicks.heading')}
      </h2>
      <p className="m-0 text-ink-muted">{t('hubStaff.promptPicks.intro')}</p>
      <ShownSwitch
        isShown={isShown}
        isBusy={picks.isChanging}
        onToggle={() => picks.switchShown.mutate(!isShown)}
      />
      <div aria-live="polite">
        {picks.changeFailure !== null && (
          <Notice tone="error">{t(`hubStaff.failures.${picks.changeFailure}`)}</Notice>
        )}
      </div>
      <PromptChooser prompts={prompts.data} promptId={promptId} onChoose={setChosenId} />
      {picks.state.isError && <Notice tone="error">{t('hubStaff.loadFailed')}</Notice>}
      {picks.state.data !== undefined && (
        // A new key per prompt starts the form afresh with that prompt's picks.
        <PromptPicksForm
          key={promptId}
          promptId={promptId ?? ''}
          state={picks.state.data}
          isBusy={picks.isChanging}
          onSave={async (change) => picks.save.mutateAsync(change)}
        />
      )}
    </section>
  );
}
