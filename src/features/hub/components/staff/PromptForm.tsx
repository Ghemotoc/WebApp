/**
 * PromptForm: adds a writing prompt or changes one: its words in the site's languages and its days
 * (bundle GAPS-12c; every language and campaign prompts: S1-E11-104). English comes first: it is
 * the main language (Robert, 10 Nov 2026).
 *
 * Who shows it: PromptsSection and PromptItem. What it calls: PromptLanguageFields, PromptDayFields
 * and the onSave and onCancel it is given.
 */
import { useState, type FormEvent } from 'react';

import { Button } from '@/components/ui/Button';
import { errorShownByHook } from '@/lib/errorShownByHook';

import type { PromptDraft } from '../../api/hubPrompts';
import { useHubTranslation } from '../../registerHubTranslations';

import { PromptDayFields } from './PromptDayFields';
import { PromptLanguageFields } from './PromptLanguageFields';

/** What the form needs. */
export interface PromptFormProps {
  /** The prompt to change, or a draft with id null for a new one. */
  initial: PromptDraft;
  isBusy: boolean;
  onSave: (draft: PromptDraft) => Promise<unknown>;
  onCancel: () => void;
}

/**
 * Whether a draft can be saved: English words, a start day and, for a campaign, a last day that
 * isn't before the first.
 *
 * @param draft - what is in the form
 * @returns true when Save may be pressed
 */
function isDraftComplete(draft: PromptDraft): boolean {
  if ((draft.words.en ?? '').trim() === '' || draft.startsOn === '') return false;
  // Both days are YYYY-MM-DD, so they compare as text; an empty last day comes before any day.
  return draft.kind === 'weekly' || draft.endsOn >= draft.startsOn;
}

/**
 * Renders the form; Save stays off until the English words and the days are filled in.
 *
 * @returns the form
 */
export function PromptForm({ initial, isBusy, onSave, onCancel }: PromptFormProps) {
  const { t } = useHubTranslation();
  const [draft, setDraft] = useState<PromptDraft>(initial);
  const isComplete = isDraftComplete(draft);
  const idPrefix = `prompt-${initial.id ?? `new-${initial.kind}`}`;

  /** Saves the draft; the page closes the form once it is saved and shows why when it isn't. */
  function submit(event: FormEvent) {
    event.preventDefault();
    if (isComplete) void onSave(draft).catch(errorShownByHook);
  }

  return (
    <form noValidate className="flex flex-col gap-4" onSubmit={submit}>
      <PromptLanguageFields
        idPrefix={idPrefix}
        words={draft.words}
        onChange={(words) => setDraft({ ...draft, words })}
      />
      <PromptDayFields idPrefix={idPrefix} draft={draft} onChange={setDraft} />
      <div className="flex flex-wrap gap-3">
        <Button type="submit" disabled={isBusy || !isComplete}>
          {t('hubStaff.save')}
        </Button>
        <Button variant="secondary" onClick={onCancel}>
          {t('hubStaff.cancel')}
        </Button>
      </div>
    </form>
  );
}
