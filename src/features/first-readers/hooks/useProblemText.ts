/**
 * useProblemText: says a First readers refusal in the interface language (story S1-E3-24).
 *
 * Who calls it: every part of the page that sends something. What it calls: nothing outside this
 * folder.
 */
import type { FirstReadersError } from '../api/firstReaders';
import { useFirstReadersTranslation } from '../registerFirstReadersTranslations';

/**
 * Gives the function that words a refusal.
 *
 * @returns a function from the refusal to one plain sentence
 */
export function useProblemText(): (
  problem: Pick<FirstReadersError, 'failure' | 'handle'>,
) => string {
  const { t } = useFirstReadersTranslation();
  return ({ failure, handle }) => t(`problems.${failure}`, { handle: handle ?? '' });
}
