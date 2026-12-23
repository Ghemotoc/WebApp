/**
 * DecisionForm: "Decision": the actions as radio chips, the suspension length, the required note
 * and "Send decision" (stories S1-E10-03a and S1-E10-06; board 8.3's Decision panel).
 *
 * The chips are real radio buttons (arrow keys move between them; the group has a name), as the
 * report dialog's reasons are. "Restrict" is offered only on a case about a story (QA-9; Robert,
 * 8 Nov 2026): the story stays readable from a link but leaves every list, as on the story's admin
 * page (S1-E11-08). "Suspend" asks for how long: 1, 7 or 30 days (Q7; the choices mirror
 * the setting suspension_day_choices). The database refuses a decision without a note and a second
 * decision on a decided case; the form says the same in plain words before asking.
 * What a decision does (S1-E10-06): it closes the case and its reports, goes to the audit log and
 * carries the action out at once. Any action but "No action" also sends the person a statement of
 * reasons (S1-E10-04; DSA art. 17): "What we tell the person" holds the facts in plain words, so
 * the form asks for it before sending; the note stays for staff only. For a ban the hint says that the
 * person gets these words by email (S1-E13-14).
 * Who shows it: CasePage and OpenPictureDecision. What it calls: the decide() it is given (useCase).
 */
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { Select } from '@/components/ui/Select';
import { Textarea } from '@/components/ui/Textarea';
import { Constants } from '@/lib/database.types';
import { cn } from '@/lib/utils';

import type { Decision, ModerationAction, ModerationFailure } from '../api/moderationQueue';
import { errorShownByHook } from '@/lib/errorShownByHook';

/** What the form needs. */
export interface DecisionFormProps {
  /** What the case is about: a public note goes on a story or a chapter only (S1-E10-08). */
  itemType: string;
  /** A record of a suspected abuse image exists: only "No action" is left here (S1-E10-18). */
  hasAbuseRecord?: boolean;
  onDecide: (decision: Decision) => Promise<unknown>;
  isDeciding: boolean;
  failure: ModerationFailure | null;
}

/** What is still missing when Send is pressed. */
type Problem = 'action_missing' | 'days_missing' | 'note_missing' | 'message_missing' | null;

/**
 * The actions a moderator may pick on a case: "Restrict" only on a story (QA-9) and "Add a public
 * note" only on a story or a chapter (S1-E10-08); the database refuses both elsewhere too. With a
 * record of a suspected abuse image, taking the picture down goes through "Sexual image of a
 * minor" instead, so the uploader hears nothing before the police (S1-E10-18).
 *
 * @param itemType - what the case is about
 * @param hasAbuseRecord - whether such a record exists
 * @returns the actions to offer
 */
function offeredActionsFor(itemType: string, hasAbuseRecord: boolean): ModerationAction[] {
  if (hasAbuseRecord) return ['no_action'];
  // Step 1: what this kind of item allows.
  const isStory = itemType === 'story';
  const allowsPublicNote = isStory || itemType === 'chapter';
  // Step 2: every action, less the two that only fit some items.
  return Constants.public.Enums.moderation_action.filter((action) => {
    if (action === 'restrict') return isStory;
    return action !== 'public_note' || allowsPublicNote;
  });
}

/** The suspension lengths, the same as the setting suspension_day_choices (Q7). */
const suspensionDayChoices = [1, 7, 30] as const;

/**
 * The actions as radio chips.
 *
 * @returns the fieldset
 */
function ActionChips({
  offeredActions,
  chosen,
  onChoose,
  problem,
}: {
  offeredActions: ModerationAction[];
  chosen: ModerationAction | null;
  onChoose: (action: ModerationAction) => void;
  problem: Problem;
}) {
  const { t } = useTranslation('moderation');
  return (
    <fieldset
      className="m-0 flex flex-col gap-3 border-0 p-0"
      aria-describedby={problem === 'action_missing' ? 'decision-action-error' : undefined}
      aria-invalid={problem === 'action_missing' ? true : undefined}
    >
      <legend className="mb-3 p-0 type-body font-semibold text-ink">{t('case.form.legend')}</legend>
      <div className="flex flex-wrap gap-2">
        {offeredActions.map((action) => {
          const isChosen = action === chosen;
          return (
            <label
              key={action}
              className={cn(
                "relative inline-flex h-9 cursor-pointer items-center gap-2 rounded-full border px-4 type-body leading-none whitespace-nowrap after:absolute after:inset-x-0 after:top-1/2 after:h-11 after:-translate-y-1/2 after:content-[''] has-focus-visible:outline-2 has-focus-visible:outline-offset-2 has-focus-visible:outline-(--focus-ring)",
                isChosen
                  ? 'border-chip-on bg-chip-on font-semibold text-chip-on-text'
                  : 'border-control-border bg-surface font-semibold text-ink-heading hover:bg-tint',
              )}
            >
              <input
                type="radio"
                name="decision-action"
                value={action}
                checked={isChosen}
                onChange={() => onChoose(action)}
                className="sr-only"
              />
              {t(`actions.${action}`)}
            </label>
          );
        })}
      </div>
      {problem === 'action_missing' && (
        <p id="decision-action-error" role="alert" className="m-0 type-body text-destructive">
          {t('case.form.actionMissing')}
        </p>
      )}
    </fieldset>
  );
}

/**
 * "For how long?": the suspension length, shown once Suspend is chosen.
 *
 * @returns the drop-down and its error line
 */
function SuspensionDays({
  days,
  onChange,
  problem,
}: {
  days: string;
  onChange: (days: string) => void;
  problem: Problem;
}) {
  const { t } = useTranslation('moderation');
  return (
    <div className="flex flex-col gap-2">
      <Select
        id="decision-days"
        label={t('case.form.suspensionDays')}
        isLabelVisible
        value={days}
        onChange={onChange}
        options={[
          { value: '', label: t('case.form.daysChoose') },
          ...suspensionDayChoices.map((choice) => ({
            value: String(choice),
            label: t(`case.form.days_${choice}`),
          })),
        ]}
      />
      {problem === 'days_missing' && (
        <p role="alert" className="m-0 type-body text-destructive">
          {t('case.form.daysMissing')}
        </p>
      )}
    </div>
  );
}

/**
 * What is missing before the decision can be sent.
 *
 * @returns the first problem, or null when everything is there
 */
function findProblem(
  action: ModerationAction | null,
  days: string,
  note: string,
  message: string,
): Problem {
  if (action === null) return 'action_missing';
  if (action === 'suspend' && days === '') return 'days_missing';
  if (note.trim() === '') return 'note_missing';
  // DSA art. 17(3)(b): the statement gives the facts; "No action" sends none.
  if (action !== 'no_action' && message.trim() === '') return 'message_missing';
  return null;
}

/**
 * "What we tell the person": the facts in their statement of reasons (S1-E10-04), shown for any
 * action but "No action".
 *
 * @returns the field and its error line
 */
function MessageField({
  action,
  message,
  onChange,
  problem,
}: {
  action: ModerationAction;
  message: string;
  onChange: (message: string) => void;
  problem: Problem;
}) {
  const { t } = useTranslation('moderation');
  const isBan = action === 'ban';
  return (
    <div className="flex flex-col gap-2">
      <Textarea
        id="decision-message"
        label={t('case.form.message')}
        hint={t(isBan ? 'case.form.banMessageHint' : 'case.form.messageHint')}
        rows={4}
        maxLength={4000}
        value={message}
        aria-invalid={problem === 'message_missing' ? true : undefined}
        onChange={(event) => onChange(event.target.value)}
      />
      {problem === 'message_missing' && (
        <p role="alert" className="m-0 type-body text-destructive">
          {t(isBan ? 'case.form.banMessageMissing' : 'case.form.messageMissing')}
        </p>
      )}
    </div>
  );
}

/**
 * The note for the case log, with its error line.
 *
 * @returns the field
 */
function NoteField({
  note,
  onChange,
  problem,
}: {
  note: string;
  onChange: (note: string) => void;
  problem: Problem;
}) {
  const { t } = useTranslation('moderation');
  return (
    <div className="flex flex-col gap-2">
      <Textarea
        id="decision-note"
        label={t('case.form.note')}
        hint={t('case.form.noteHint')}
        rows={4}
        value={note}
        aria-invalid={problem === 'note_missing' ? true : undefined}
        onChange={(event) => onChange(event.target.value)}
      />
      {problem === 'note_missing' && (
        <p role="alert" className="m-0 type-body text-destructive">
          {t('case.form.noteMissing')}
        </p>
      )}
    </div>
  );
}

/**
 * Renders the form.
 *
 * @returns the Decision panel
 */
export function DecisionForm({
  itemType,
  hasAbuseRecord = false,
  onDecide,
  isDeciding,
  failure,
}: DecisionFormProps) {
  const { t } = useTranslation('moderation');
  const [action, setAction] = useState<ModerationAction | null>(null);
  const [days, setDays] = useState('');
  const [note, setNote] = useState('');
  const [message, setMessage] = useState('');
  const [problem, setProblem] = useState<Problem>(null);

  /** Checks for an action, the length, a note and the message, then asks the database. */
  async function handleSubmit(event: FormEvent) {
    event.preventDefault();
    const found = findProblem(action, days, note, message);
    setProblem(found);
    if (found !== null || action === null) return;
    const decision: Decision = {
      action,
      note: note.trim(),
      suspensionDays: action === 'suspend' ? Number(days) : undefined,
      messageToPerson: action === 'no_action' ? undefined : message.trim(),
    };
    // The failure is shown from the hook's state (failure below), so nothing is lost here.
    await onDecide(decision).catch(errorShownByHook);
  }

  return (
    <form
      noValidate
      onSubmit={handleSubmit}
      aria-labelledby="decision-heading"
      className="flex flex-col gap-4 rounded-card border border-border bg-surface p-6 shadow-card"
    >
      <h2
        id="decision-heading"
        className="m-0 font-heading type-heading font-bold text-ink-heading"
      >
        {t('case.form.heading')}
      </h2>
      <ActionChips
        offeredActions={offeredActionsFor(itemType, hasAbuseRecord)}
        chosen={action}
        onChoose={setAction}
        problem={problem}
      />
      {action === 'suspend' && <SuspensionDays days={days} onChange={setDays} problem={problem} />}
      <NoteField note={note} onChange={setNote} problem={problem} />
      {action !== null && action !== 'no_action' && (
        <MessageField action={action} message={message} onChange={setMessage} problem={problem} />
      )}
      {failure !== null && <Notice tone="error">{t(`failures.${failure}`)}</Notice>}
      <div>
        <Button type="submit" disabled={isDeciding}>
          {t(isDeciding ? 'case.form.sending' : 'case.form.send')}
        </Button>
      </div>
      <p className="m-0 type-body text-ink-muted">{t('case.form.nextSteps')}</p>
    </form>
  );
}
