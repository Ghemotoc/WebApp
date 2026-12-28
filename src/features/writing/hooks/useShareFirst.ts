/**
 * useShareFirst: "Share with a few people first" in the Publish dialog (story S1-E3-24).
 *
 * It saves the draft, because first readers get the saved text, and then opens the First readers page.
 * Who calls it: ChapterEditorPage. What it calls: the editor's autosave and the router.
 */
import { useNavigate } from 'react-router';

import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';
import { firstReadersAddress } from '@/features/first-readers/lib/addresses';

import type { MyChapter } from '../api/chapters';

/** The layouts that can't be shared yet: their fields aren't part of the text. */
const layoutsThatWait: readonly string[] = ['recipe', 'how_to'];

/**
 * Prepares the button's action.
 *
 * @param chapter - the open chapter
 * @param layout - its layout as chosen now
 * @param autosave - the editor's save, and whether everything is saved
 * @param closeDialog - closes the Publish dialog, so a failed save's message can be read
 * @returns the action, or undefined while the switch is off or the layout can't be shared
 */
export function useShareFirst(
  chapter: MyChapter,
  layout: string,
  autosave: { saveNow: () => Promise<unknown>; isAllSaved: () => boolean },
  closeDialog: () => void,
): (() => void) | undefined {
  const navigate = useNavigate();
  const isOn = useFeatureFlags().isOn('first_readers', false);
  if (!isOn || layoutsThatWait.includes(layout)) return undefined;

  /** Saves first; what couldn't be saved stays on the screen with its message. */
  async function shareFirst() {
    await autosave.saveNow();
    closeDialog();
    if (autosave.isAllSaved()) {
      await navigate(firstReadersAddress(chapter.story.slug, chapter.code));
    }
  }
  return () => void shareFirst();
}
