/**
 * placeBeforeSignIn: remembers, in this browser only, where a signed-out visitor stopped in a
 * chapter, so the story lands in their Library once they sign in (BUGS, Robert, 12 Dec 2026: "I
 * pressed on a chapter that showed up on my home page, read a bit, I signed in, but it did not
 * show up in my library").
 *
 * What it keeps: one place (the story's address, the chapter's code, the percent and the kind of
 * screen) and when it was kept, in localStorage, so a sign-in finished in another tab (the email
 * link) still finds it. Nothing about the person: no account, no address. A place older than a day
 * is dropped, and taking it clears it, so it is saved once only.
 * The same kept place brings a visitor back from the writer's shared characters or map to the
 * chapter they were in (S1-E21-05).
 * Who calls it: useSavedPlace (keeps it while signed out), useCarryPlaceAfterSignIn (takes it
 * after the sign-in) and PublicPlanStoryCard (reads it for a visitor). What it calls: localStorage only, inside try/catch, because storage can be
 * blocked (a private window, cleared site data); then the place is simply not carried over.
 */
import type { PlaceToSave } from '@/features/library/api/library';

/** The storage key, one place per browser. */
const storageKey = 'reading-place-before-sign-in';

/** A kept place is carried over only within a day of reading it. */
const keptForMilliseconds = 24 * 60 * 60 * 1000;

/** What is stored: the place plus when it was kept. */
interface KeptPlace extends PlaceToSave {
  keptAt: number;
}

/**
 * Remembers the place a signed-out visitor reached, replacing any earlier one.
 *
 * @param place - the chapter, the percent and the kind of screen
 */
export function keepPlaceBeforeSignIn(place: PlaceToSave): void {
  const kept: KeptPlace = { ...place, keptAt: Date.now() };
  try {
    localStorage.setItem(storageKey, JSON.stringify(kept));
  } catch (error) {
    console.warn('The reading place could not be kept for after sign-in.', error);
  }
}

/**
 * Checks that a stored value is a whole, recent place.
 *
 * @param value - what JSON.parse returned
 * @returns true when every field is there and it is under a day old
 */
function isRecentPlace(value: unknown): value is KeptPlace {
  if (typeof value !== 'object' || value === null) return false;
  const place = value as Partial<KeptPlace>;
  const hasFields =
    typeof place.storySlug === 'string' &&
    typeof place.chapterCode === 'string' &&
    typeof place.percent === 'number' &&
    typeof place.deviceKind === 'string' &&
    typeof place.keptAt === 'number';
  return hasFields && Date.now() - (place.keptAt ?? 0) < keptForMilliseconds;
}

/**
 * The chapter of a story a signed-out visitor was reading, without forgetting it.
 *
 * @param storySlug - the story's address
 * @returns the chapter's code, or null when nothing recent is kept for this story or storage
 *   can't be read
 */
export function chapterKeptForVisitor(storySlug: string): string | null {
  try {
    const parsed: unknown = JSON.parse(localStorage.getItem(storageKey) ?? 'null');
    return isRecentPlace(parsed) && parsed.storySlug === storySlug ? parsed.chapterCode : null;
  } catch (error) {
    console.warn('The reading place kept in this browser could not be read.', error);
    return null;
  }
}

/**
 * Takes the kept place and forgets it, so it is carried over once.
 *
 * @returns the place, or null when there is none, it is too old or storage can't be read
 */
export function takePlaceBeforeSignIn(): PlaceToSave | null {
  try {
    const stored = localStorage.getItem(storageKey);
    if (stored === null) return null;
    localStorage.removeItem(storageKey);
    const parsed: unknown = JSON.parse(stored);
    if (!isRecentPlace(parsed)) return null;
    // Hand back the place alone, without when it was kept.
    return {
      storySlug: parsed.storySlug,
      chapterCode: parsed.chapterCode,
      percent: parsed.percent,
      deviceKind: parsed.deviceKind,
    };
  } catch (error) {
    console.warn('The reading place kept before sign-in could not be read.', error);
    return null;
  }
}
