/**
 * LazyHomeTips: the place of the Home box of tips for new members (board A16), loading its code
 * only for a signed-in member, so Home's first download carries none of it.
 * Who shows it: MemberHomePage, under the greeting.
 * What it calls: HomeTips, lazily.
 */
import { lazy, Suspense } from 'react';

const HomeTips = lazy(() => import('./HomeTips'));

/**
 * Renders the box once its code has loaded (nothing while it loads: the box is never needed).
 *
 * @returns the box, or nothing
 */
export function LazyHomeTips() {
  return (
    <Suspense fallback={null}>
      <HomeTips />
    </Suspense>
  );
}
