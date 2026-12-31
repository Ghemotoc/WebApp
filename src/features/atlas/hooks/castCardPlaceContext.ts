/**
 * Where the relationship map's card goes on a wide screen (story S1-E17-39): the readers' page
 * offers a place at the top of its right column, above the story card. A page without a right
 * column offers none, and the card stands at the bottom of the screen there.
 *
 * Who gives it: PublicPlanPage. Who reads it: CastCard.
 */
import { createContext } from 'react';

/** The element the card is drawn into, or null when the page has no place for it. */
export const CastCardPlaceContext = createContext<HTMLElement | null>(null);
