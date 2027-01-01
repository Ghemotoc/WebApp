/**
 * The data of the library of writing prompts (S1-E11-129): the main page, a list, one prompt and a
 * random prompt.
 *
 * Who calls them: PromptsRoute, PromptLibraryPage, PromptListPage, OnePromptPage and PromptCard. What they
 * call: api/promptLibrary.ts. A visitor's first answer arrives with the page (server/start-data.ts).
 */
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';

import { requireClient } from '@/features/account/hooks/useMyNames';
import type { WritingKind } from '@/lib/promptLibrary';
import { useAnswerOnPress } from '@/lib/useAnswerOnPress';

import {
  fetchLibraryList,
  fetchLibraryPage,
  fetchOnePrompt,
  fetchRandomPrompt,
  type PromptWish,
} from '../api/promptLibrary';

/**
 * Follows /prompts. It is asked once: asking again would swap the prompt at the top while somebody
 * reads it.
 *
 * @returns the query: data is the page, or null while the library has no prompt in the language
 */
export function useLibraryPage() {
  const { i18n } = useTranslation();
  return useQuery({
    queryKey: ['prompt-library', i18n.language],
    staleTime: Infinity,
    queryFn: async () => fetchLibraryPage(await requireClient(), i18n.language),
  });
}

/**
 * Follows the page of a kind or a topic.
 *
 * @param place - the kind, and the topic or null
 * @returns the query: data is the list, or null when the language has no such prompt
 */
export function useLibraryList(place: { kind: WritingKind; topic: string | null }) {
  const { i18n } = useTranslation();
  return useQuery({
    queryKey: ['prompt-library-list', place.kind, place.topic, i18n.language],
    staleTime: Infinity,
    queryFn: async () => fetchLibraryList(await requireClient(), i18n.language, place),
  });
}

/**
 * Follows one prompt with its stories.
 *
 * @param number - the prompt's number
 * @returns the query: data is the prompt, or null when there is none
 */
export function useOnePrompt(number: number) {
  const { i18n } = useTranslation();
  return useQuery({
    queryKey: ['library-prompt', number, i18n.language],
    queryFn: async () => fetchOnePrompt(await requireClient(), i18n.language, number),
  });
}

/**
 * Picks a random prompt when asked. The last one stays until the next one is here.
 *
 * @returns the last answer in `data` (null when nothing fits); `mutate` takes the wish
 */
export function useRandomPrompt() {
  const { i18n } = useTranslation();
  return useAnswerOnPress(async (wish: PromptWish) =>
    fetchRandomPrompt(await requireClient(), i18n.language, wish),
  );
}
