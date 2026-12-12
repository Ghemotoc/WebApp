/**
 * PromptPicksForm: the suggestions for one prompt as tick boxes, the picks in their order, the
 * reason and Publish picks or Take the picks down (NEWLOOK-3c). The order of the picks is the
 * order staff tick them; at most three, as board A03 draws.
 * Who shows it: PromptPicksSection. What it calls: nothing itself; onSave sends the change.
 */
import { useState } from 'react';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { TextInput } from '@/components/ui/TextInput';

import type { PickedStory, PromptPicksChange, StaffPromptPicks } from '../../api/hubPromptPicks';
import { useHubTranslation } from '../../registerHubTranslations';

/** Board A03 draws three places. */
const mostPicks = 3;

/** What the form needs. */
interface PromptPicksFormProps {
  promptId: string;
  state: StaffPromptPicks;
  isBusy: boolean;
  onSave: (change: PromptPicksChange) => Promise<void>;
}

/**
 * One suggestion as a tick box with its numbers.
 *
 * @returns the list item
 */
function SuggestionRow(props: {
  story: PickedStory;
  place: number | null;
  isFull: boolean;
  onToggle: () => void;
}) {
  const { t } = useHubTranslation();
  const { story, place } = props;
  const boxId = `prompt-pick-${story.storyId}`;
  return (
    <li className="flex items-center gap-3 border-b border-hairline py-2">
      <input
        id={boxId}
        type="checkbox"
        className="size-6 shrink-0"
        checked={place !== null}
        disabled={place === null && props.isFull}
        onChange={props.onToggle}
      />
      <label htmlFor={boxId} className="flex min-w-0 flex-col">
        <span className="type-label font-semibold break-words text-ink-heading">{story.title}</span>
        <span className="type-meta text-ink-muted">
          {t('hubStaff.promptPicks.storyLine', {
            writer: story.writerHandle,
            likes: story.likes,
            reads: story.reads,
          })}
          {place !== null && ` · ${t('hubStaff.promptPicks.place', { place })}`}
        </span>
      </label>
    </li>
  );
}

/**
 * Renders the form.
 *
 * @returns the form
 */
export function PromptPicksForm({ promptId, state, isBusy, onSave }: PromptPicksFormProps) {
  const { t } = useHubTranslation();
  const [picked, setPicked] = useState<string[]>(state.picks);
  const [reason, setReason] = useState('');
  const [isReasonMissing, setIsReasonMissing] = useState(false);
  // Ticking adds a story at the end; unticking takes it out and closes the gap.
  const toggle = (storyId: string) =>
    setPicked((current) =>
      current.includes(storyId) ? current.filter((id) => id !== storyId) : [...current, storyId],
    );
  // Both buttons need a reason for the audit log, said beside the field when it is missing.
  const send = async (storyIds: string[]) => {
    if (reason.trim() === '') {
      setIsReasonMissing(true);
      return;
    }
    await onSave({ promptId, storyIds, reason: reason.trim() });
    setReason('');
  };
  if (state.suggestions.length === 0) {
    return <p className="m-0 text-ink-muted">{t('hubStaff.promptPicks.noStories')}</p>;
  }
  return (
    <div className="flex flex-col gap-4">
      <ul aria-label={t('hubStaff.promptPicks.suggestionsLabel')} className="m-0 list-none p-0">
        {state.suggestions.map((story) => {
          const index = picked.indexOf(story.storyId);
          return (
            <SuggestionRow
              key={story.storyId}
              story={story}
              place={index === -1 ? null : index + 1}
              isFull={picked.length >= mostPicks}
              onToggle={() => toggle(story.storyId)}
            />
          );
        })}
      </ul>
      <TextInput
        id={`prompt-picks-reason-${promptId}`}
        label={t('hubStaff.promptPicks.reasonLabel')}
        value={reason}
        errorMessage={isReasonMissing ? t('hubStaff.promptPicks.reasonMissing') : undefined}
        onChange={(event) => {
          setReason(event.target.value);
          setIsReasonMissing(false);
        }}
      />
      <ButtonRow>
        <Button disabled={isBusy} onClick={() => void send(picked)}>
          {t('hubStaff.promptPicks.publish')}
        </Button>
        {state.picks.length > 0 && (
          <Button variant="secondary" disabled={isBusy} onClick={() => void send([])}>
            {t('hubStaff.promptPicks.takeDown')}
          </Button>
        )}
      </ButtonRow>
    </div>
  );
}
