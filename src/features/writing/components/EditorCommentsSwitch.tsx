/**
 * EditorCommentsSwitch: Comments on or off, in the chapter editor's Chapter settings (Robert,
 * 13 Dec 2026: "maybe people don't want to have the comments on, so maybe there should be an
 * option to turn off the comments from here directly").
 *
 * Comments belong to the whole story (stories.comments_enabled), so the hint under the switch
 * says the change applies to every chapter. It saves at once through setMyStoryCommentsOn(); who
 * can comment and a pause are still set in Story settings, and a running pause is named in the
 * hint. While the save runs the switch shows the new state; if it fails the switch goes back and
 * a plain message says so.
 * Who uses it: EditorSettingsColumn. What it calls: Switch, setMyStoryCommentsOn() and the
 * writer's stories cache (useMyStories), which it refreshes after a save.
 */
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useId, useState } from 'react';

import { Switch } from '@/components/ui/Switch';
import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { setMyStoryCommentsOn, type MyStory } from '../api/stories';
import { myStoriesKey } from '../hooks/useMyStories';
import { useEditorTranslation } from '../registerEditorTranslations';

/**
 * Whether the story's comments are paused right now (CALM-8).
 *
 * @param story - the writer's story
 * @param now - the moment to compare with, in milliseconds
 * @returns true while a pause is running
 */
function isPausedNow(story: MyStory, now: number): boolean {
  const pausedUntil = story.commentsPausedUntil;
  return pausedUntil !== null && new Date(pausedUntil).getTime() > now;
}

/**
 * Saves the switch and keeps its state while the save runs.
 *
 * @param story - the writer's story
 * @returns the state to draw, the toggle and whether the last save failed
 */
function useCommentsSwitch(story: MyStory) {
  const { userId } = useSession();
  const queryClient = useQueryClient();
  const save = useMutation({
    mutationFn: async (isOn: boolean) => {
      const outcome = await setMyStoryCommentsOn(await requireClient(), story.slug, isOn);
      // 'not_active' or 'not_found' means nothing changed, so it counts as a failed save.
      if (outcome !== 'ok') throw new Error(`The comments setting was not saved: ${outcome}`);
    },
    // Read the stories again, so Story settings and this switch show the saved value.
    onSettled: () => queryClient.invalidateQueries({ queryKey: myStoriesKey(userId) }),
  });
  // While saving, show the state the writer asked for; otherwise the story's own value.
  const isOn =
    save.isPending && save.variables !== undefined ? save.variables : story.commentsEnabled;
  return { isOn, onToggle: () => save.mutate(!isOn), hasFailed: save.isError };
}

/**
 * Renders the switch with its hint.
 *
 * @param props.story - the writer's story
 * @returns the row
 */
export function EditorCommentsSwitch({ story }: { story: MyStory }) {
  const { t } = useEditorTranslation();
  const hintId = useId();
  // Read the clock once: a pause that ends while the page is open shows on the next visit.
  const [now] = useState(() => Date.now());
  const commentsSwitch = useCommentsSwitch(story);
  const hintKey =
    commentsSwitch.isOn && isPausedNow(story, now)
      ? 'settingsBox.comments.pausedHint'
      : 'settingsBox.comments.hint';
  return (
    <div className="flex flex-col gap-1">
      <div className="flex items-center justify-between gap-3">
        {/* The visible label; the switch carries the same words as its accessible name. */}
        <span aria-hidden="true" className="type-label text-ink-heading">
          {t('settingsBox.comments.label')}
        </span>
        <Switch
          label={t('settingsBox.comments.label')}
          isOn={commentsSwitch.isOn}
          onToggle={commentsSwitch.onToggle}
          stateWord={t(
            commentsSwitch.isOn ? 'settingsBox.comments.on' : 'settingsBox.comments.off',
          )}
          describedBy={hintId}
        />
      </div>
      <p id={hintId} className="m-0 type-meta text-ink-muted">
        {t(hintKey)}
      </p>
      {commentsSwitch.hasFailed && (
        <p role="alert" className="m-0 type-meta text-destructive">
          {t('settingsBox.comments.failed')}
        </p>
      )}
    </div>
  );
}
