/**
 * The mark for a read that does a step only once, such as opening the link of an email.
 *
 * Why: the token of such a link works one time. A second try answers "this link no longer works",
 * although the first one went well. So nothing may ask again, also not when the person who is logged
 * in changes, which is exactly what such a step can do.
 * Who sets the mark: ConfirmEmailPage, ResetPasswordPage and SocialReturnPage, as `meta`.
 * Who reads it: useForgetLastPerson (src/app/useForgetLastPerson.ts).
 */
import type { Query } from '@tanstack/react-query';

/** Give this to useQuery as `meta`. */
export const oneTimeStep = { isOneTimeStep: true } as const;

/**
 * Says whether a read may be asked again.
 *
 * @param query - a read in the data cache
 * @returns false for a read with the mark above
 */
export function canBeAskedAgain(query: Pick<Query, 'meta'>): boolean {
  return query.meta?.['isOneTimeStep'] !== true;
}
