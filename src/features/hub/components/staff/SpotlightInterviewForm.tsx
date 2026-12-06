/**
 * SpotlightInterviewForm: the interview link of one writer-of-the-week pick on Staff › Hub
 * (NEWLOOK-3c; board A03 shows "Read the interview" under the writer's line). Staff paste an https
 * address and save; an empty field takes the link off. The writer agreed to the line, not to
 * the link, so only the link can change after inviting.
 * Who shows it: SpotlightItem. What it calls: the useStaffSpotlights state it is given
 * (saveInterview → admin_set_writer_spotlight_interview(), which checks the contests area and
 * writes the audit log).
 */
import { useState, type FormEvent } from 'react';

import { Button } from '@/components/ui/Button';
import { TextInput } from '@/components/ui/TextInput';

import {
  interviewLinkLimit,
  isInterviewLinkValid,
  type StaffSpotlight,
} from '../../api/hubSpotlight';
import type { useStaffSpotlights } from '../../hooks/useStaffSpotlights';
import { useHubTranslation } from '../../registerHubTranslations';

/** What the form needs. */
export interface SpotlightInterviewFormProps {
  spotlight: StaffSpotlight;
  state: ReturnType<typeof useStaffSpotlights>;
}

/**
 * Renders the field and its Save button.
 *
 * @returns the form
 */
export function SpotlightInterviewForm({ spotlight, state }: SpotlightInterviewFormProps) {
  const { t } = useHubTranslation();
  const [link, setLink] = useState(spotlight.interviewUrl ?? '');
  const [problem, setProblem] = useState<string | undefined>(undefined);
  const fieldId = `spotlight-interview-${spotlight.id}`;

  /** Checks the link here first, so a typo is named beside the field, then saves it. */
  function save(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const trimmed = link.trim();
    if (!isInterviewLinkValid(trimmed)) {
      setProblem(t('hubStaff.spotlights.badLink'));
      document.getElementById(fieldId)?.focus();
      return;
    }
    setProblem(undefined);
    state.saveInterview.mutate({ spotlightId: spotlight.id, link: trimmed });
  }

  return (
    <form className="flex flex-col gap-3" noValidate onSubmit={save}>
      <TextInput
        id={fieldId}
        type="url"
        label={t('hubStaff.spotlights.interviewLabel')}
        hint={t('hubStaff.spotlights.interviewHint')}
        errorMessage={problem}
        value={link}
        maxLength={interviewLinkLimit}
        onChange={(event) => setLink(event.target.value)}
      />
      <div className="flex flex-wrap items-center gap-3">
        <Button
          type="submit"
          variant="secondary"
          disabled={state.isChanging}
          aria-label={t('hubStaff.spotlights.interviewSaveNamed', { name: spotlight.displayName })}
        >
          {t('hubStaff.spotlights.interviewSave')}
        </Button>
        {state.saveInterview.isSuccess &&
          state.saveInterview.variables.spotlightId === spotlight.id && (
            <p role="status" className="m-0 type-body text-ink-muted">
              {t('hubStaff.spotlights.interviewSaved')}
            </p>
          )}
      </div>
    </form>
  );
}
