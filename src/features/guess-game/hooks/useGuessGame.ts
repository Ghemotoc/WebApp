/**
 * useGuessGame: what one own story has in "Guess the title", and the writer's yes and stop
 * (S1-E11-114).
 *
 * Who calls it: GuessGameRow (Story settings) and GuessGamePage.
 * What it calls: api/guessGame.ts; useSession, so a signed-out visitor never asks the database.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import {
  fetchGuessGame,
  fetchGuessGameParagraphs,
  saveGuessGamePicks,
  stopGuessGame,
  type GuessGameParagraph,
  type GuessGameStory,
} from '../api/guessGame';

/** The cache key of everything about one story in the game. */
const guessGameKey = (userId: string | null, storySlug: string) => [
  'guess-game',
  userId,
  storySlug,
];

/**
 * Follows a story's place in the game.
 *
 * @param storySlug - the writer's story
 * @returns story (null while loading, signed out or when the choice isn't there), isSignedIn, isKnown,
 *   loadFailed, and the two actions: save (gives null, or why not) and stop
 */
export function useGuessGame(storySlug: string) {
  const { userId, isKnown: isSessionKnown } = useSession();
  const cache = useQueryClient();
  const key = guessGameKey(userId, storySlug);
  const read = useQuery<GuessGameStory | null>({
    queryKey: key,
    enabled: userId !== null && storySlug !== '',
    queryFn: async () => fetchGuessGame(await requireClient(), storySlug),
  });
  // Both actions read the story again before they end, so the row already tells the new state.
  const readAgain = () => cache.invalidateQueries({ queryKey: key });
  const save = useMutation({
    mutationFn: async (picks: GuessGameParagraph[]) =>
      saveGuessGamePicks(await requireClient(), storySlug, picks),
    onSettled: readAgain,
  });
  const stop = useMutation({
    mutationFn: async () => stopGuessGame(await requireClient(), storySlug),
    onSuccess: readAgain,
  });
  return {
    story: read.data ?? null,
    isSignedIn: userId !== null,
    isKnown: isSessionKnown && (userId === null || !read.isPending),
    loadFailed: read.isError,
    save,
    stop,
  };
}

/**
 * Reads the paragraphs of the chapter open on the page.
 *
 * @param storySlug - the writer's story
 * @param chapterCode - the chapter, or null while none is known
 * @returns the paragraphs (none while they load), isLoading and loadFailed
 */
export function useGuessGameParagraphs(storySlug: string, chapterCode: string | null) {
  const { userId } = useSession();
  const read = useQuery({
    queryKey: [...guessGameKey(userId, storySlug), chapterCode],
    enabled: userId !== null && chapterCode !== null,
    queryFn: async () =>
      fetchGuessGameParagraphs(await requireClient(), storySlug, chapterCode ?? ''),
  });
  return { paragraphs: read.data ?? [], isLoading: read.isLoading, loadFailed: read.isError };
}
