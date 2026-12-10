/**
 * UseBlurbOnStoryPage: the quiet "Use on the story page" button under the pitch on the Story
 * Atlas Marketing page (board E32, NEWLOOK-8b: "Use on the story page copies the blurb there in
 * one press"). Beside it, a line says what happens: the story page keeps its own blurb until the
 * button is pressed, then that it is there now.
 *
 * Who uses it: MarketingFields. What it calls: copyBlurbToStoryPage() in api/marketing.ts
 * (update_my_story() with the blurb alone), then refreshes the writer's stories so the story
 * page and its settings read the new blurb.
 */
import { useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';
import { myStoriesKey } from '@/features/writing/hooks/useMyStories';

import { copyBlurbToStoryPage, storyPageBlurbLength } from '../api/marketing';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** Where the press stands: nothing yet, sending, done, or why it didn't work. */
type CopyState = 'idle' | 'sending' | 'done' | 'empty' | 'tooLong' | 'failed';

/**
 * Works out whether the blurb can go to the story page before anything is sent.
 *
 * @param blurb - the saved back-cover blurb
 * @returns 'empty', 'tooLong' or null when it can be sent
 */
function blurbProblem(blurb: string): CopyState | null {
  const trimmed = blurb.trim();
  if (trimmed === '') return 'empty';
  if (trimmed.length > storyPageBlurbLength) return 'tooLong';
  return null;
}

/**
 * Renders the button and its line.
 *
 * @param slug - the story's address
 * @param blurb - the saved back-cover blurb (the box saves by itself, so this is what it holds)
 * @returns the button row and, after a press that didn't work, a plain message
 */
export function UseBlurbOnStoryPage({ slug, blurb }: { slug: string; blurb: string }) {
  const { t } = useAtlasTranslation();
  const { userId } = useSession();
  const queryClient = useQueryClient();
  const [state, setState] = useState<CopyState>('idle');

  /** Checks the blurb, sends it, then reads the writer's stories again. */
  async function copy() {
    // Step 1: say what is wrong beside the button instead of sending a blurb that can't go.
    const problem = blurbProblem(blurb);
    if (problem !== null) return setState(problem);
    // Step 2: send it; anything but "ok" is a plain message, never a silent failure.
    setState('sending');
    try {
      const outcome = await copyBlurbToStoryPage(await requireClient(), slug, blurb.trim());
      setState(outcome === 'ok' ? 'done' : 'failed');
      if (outcome === 'ok') await queryClient.invalidateQueries({ queryKey: myStoriesKey(userId) });
    } catch {
      setState('failed');
    }
  }

  const isProblem = state === 'empty' || state === 'tooLong' || state === 'failed';
  return (
    <div className="flex flex-col gap-2">
      <div className="flex flex-wrap items-center gap-4">
        <Button
          variant="secondary"
          size="small"
          aria-describedby="atlas-marketing-use-blurb-note"
          disabled={state === 'sending'}
          onClick={() => void copy()}
        >
          <ActionIcon name="copy" size={18} />
          {t('marketing.useOnStoryPage.button')}
        </Button>
        <p
          id="atlas-marketing-use-blurb-note"
          aria-live="polite"
          className="m-0 type-meta text-ink-muted"
        >
          {state === 'done'
            ? t('marketing.useOnStoryPage.done')
            : t('marketing.useOnStoryPage.hint')}
        </p>
      </div>
      <div aria-live="polite">
        {isProblem && (
          <Notice tone="error">
            {t(`marketing.useOnStoryPage.${state}`, { count: storyPageBlurbLength })}
          </Notice>
        )}
      </div>
    </div>
  );
}
