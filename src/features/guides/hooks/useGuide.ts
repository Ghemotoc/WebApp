/**
 * useGuide and useGuideAhead: one writing guide in full, read when it is opened or a moment before
 * (story S1-E5-42).
 *
 * Who calls them: GuidePage and GuideExerciseNote (useGuide), GuideLink (useGuideAhead).
 * What they call: the website's cache with guideQuestion() (api/liveGuides.ts), so a guide that was
 * asked for early, or opened within the last minute, shows at once.
 */
import { useQueryClient } from '@tanstack/react-query';

import {
  liveContentQuery,
  useContentVisitor,
  useLiveContent,
} from '@/features/website/hooks/useWebsiteContent';
import { guideContentSchema } from '@/schemas/guides';

import { guideQuestion } from '../api/liveGuides';
import type { GuideEntry } from '../lib/arrangeGuides';

/** What a page gets: the guide and how its read went. */
export interface GuideState {
  /** The guide; undefined while it loads and when no live guide has this address. */
  guide: GuideEntry | undefined;
  isLoaded: boolean;
  /** True when the read failed with no saved copy to show. */
  readFailed: boolean;
}

/**
 * Reads one guide.
 *
 * @param guideKey - the guide's address
 * @param options.enabled - false waits without reading; true when left out
 * @returns the guide, isLoaded and readFailed
 */
export function useGuide(guideKey: string, options: { enabled?: boolean } = {}): GuideState {
  const { entries, isLoaded, readFailed } = useLiveContent(
    guideQuestion(guideKey),
    guideContentSchema,
    options,
  );
  return { guide: entries[0], isLoaded, readFailed };
}

/**
 * Asks for a guide before it is opened, so its page doesn't start empty.
 *
 * @param guideKey - the guide's address
 * @returns a function that asks once a minute at most; a failed read is left to the guide's page
 */
export function useGuideAhead(guideKey: string): () => void {
  const queryClient = useQueryClient();
  const { visitor, isKnown } = useContentVisitor();
  return () => {
    if (isKnown) void queryClient.prefetchQuery(liveContentQuery(guideQuestion(guideKey), visitor));
  };
}
