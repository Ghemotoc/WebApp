/**
 * Which of a guide's pictures the page can draw (story S1-E11-126). The files lie in public/guide-pictures/.
 *
 * Who calls it: PictureWithMarksBlock and GuideTopPicture. What it calls: nothing.
 */
import type { GuidePicture } from '@/schemas/guideBlocks';

/** A file name of ours: no folder, no other site. */
const pictureFile = /^[a-z0-9][a-z0-9-]*\.webp$/;

/**
 * Whether a guide's picture can be drawn.
 *
 * @param picture - what the guide holds
 * @returns false for none, or for a file name that isn't one of ours
 */
export function isDrawablePicture(
  picture: GuidePicture | null | undefined,
): picture is GuidePicture {
  return picture !== null && picture !== undefined && pictureFile.test(picture.file);
}
