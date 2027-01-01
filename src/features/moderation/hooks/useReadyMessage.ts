/**
 * useReadyMessage: the ready message for the person in a safeguarding case, in their language and
 * with the numbers of their country (story S1-E10-41).
 *
 * Who calls it: PersonMessageField. What it calls: useSafeguarding's support contacts (the same
 * answer as the list above the form, read once) and readyMessage().
 */
import { useQuery } from '@tanstack/react-query';

import { loadReadyWords, readyMessage } from '@/features/team-messages/lib/readyMessage';

import { useSafeguarding } from './useSafeguarding';

/**
 * Prepares the ready message of one case.
 *
 * @param caseId - a safeguarding case
 * @param isAdult - true only when the person's account says 18 or over
 * @returns text, null until it is ready and when the contacts or the words can't load (staff can
 *   still write their own message); language, the person's language, or null
 */
export function useReadyMessage(
  caseId: string,
  isAdult: boolean,
): { text: string | null; language: string | null } {
  const { contacts } = useSafeguarding(caseId, true);
  const language = contacts?.language ?? null;
  const words = useQuery({
    queryKey: ['team-message-ready-words', language],
    enabled: contacts !== null,
    staleTime: Infinity,
    queryFn: () => loadReadyWords(language),
  });
  const text =
    contacts === null || words.data === undefined
      ? null
      : readyMessage(words.data, { ...contacts, isAdult });
  return { text, language };
}
