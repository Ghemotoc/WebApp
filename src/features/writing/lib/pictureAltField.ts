/**
 * The id of a picture's alt text field in the chapter editor (S1-E3-14).
 *
 * Who calls it: ChapterPictureCard (which draws the field) and LayoutPictureField (which puts the
 * focus in it after a photo is added). What it calls: nothing.
 */

/**
 * Gives the field's id.
 *
 * @param pictureId - the picture's ID
 * @returns the id, unique on the page because a picture sits in one place
 */
export function altFieldId(pictureId: string): string {
  return `chapter-picture-alt-${pictureId}`;
}
