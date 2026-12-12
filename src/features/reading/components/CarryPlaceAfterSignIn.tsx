/**
 * CarryPlaceAfterSignIn: once someone signs in, saves the place they reached while signed out, so
 * the story is on their Library's Reading shelf and Continue reading (BUGS, Robert, 12 Dec 2026:
 * "I pressed on a chapter that showed up on my home page, read a bit, I signed in, but it did not
 * show up in my library").
 *
 * Who shows it: PageGates, on every page, so it runs wherever the sign-in lands. It draws nothing.
 * What it calls: placeBeforeSignIn (the place kept in this browser), then, loaded only when there
 * is a place, the library's save_reading_position() (which also puts the story on the Reading
 * shelf); afterwards the Library's cached lists are refreshed.
 */
import { useQueryClient } from '@tanstack/react-query';
import { useEffect } from 'react';

import { useSession } from '@/features/auth/hooks/useSession';
import { libraryQueryKey } from '@/features/library/libraryQueryKey';

import { takePlaceBeforeSignIn } from '../lib/placeBeforeSignIn';

/**
 * Saves the kept place for the signed-in member, once.
 *
 * @returns nothing on screen
 */
export function CarryPlaceAfterSignIn() {
  const { userId } = useSession();
  const queryClient = useQueryClient();
  useEffect(() => {
    // Step 1: only for a signed-in member, and only when a place is waiting (taking it clears it).
    if (userId === null) return;
    const place = takePlaceBeforeSignIn();
    if (place === null) return;
    // Step 2: load the save only now, so the first page load stays small, then save and refresh
    // the Library. A failed save only loses that place: it goes to the console for developers.
    void (async () => {
      try {
        const [{ requireClient }, { saveReadingPosition }] = await Promise.all([
          import('@/features/account/hooks/useMyNames'),
          import('@/features/library/api/library'),
        ]);
        await saveReadingPosition(await requireClient(), place);
        await queryClient.invalidateQueries({ queryKey: [libraryQueryKey] });
      } catch (error) {
        console.warn('The place read before signing in was not saved.', error);
      }
    })();
  }, [userId, queryClient]);
  return null;
}
