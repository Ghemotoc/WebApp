/**
 * spaceFormBoxIds: the ids of a space form's three boxes (boards F07 and F10, NEWLOOK-9b).
 *
 * Who uses it: SpaceForm puts them on its boxes; NewSpaceSide's menu links to them.
 */

/** The ids of the form's boxes, which a side menu links to. */
export const spaceFormBoxIds = {
  about: 'space-about',
  look: 'space-look',
  who: 'space-who',
} as const;
