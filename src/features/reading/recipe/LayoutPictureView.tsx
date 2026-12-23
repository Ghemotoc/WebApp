/**
 * LayoutPictureView: a photo the writer put in a recipe or how-to guide, as readers see it
 * (S1-E3-14, COOK-4g).
 *
 * The fields hold only the photo's ID and its alt text. Its state and signed address come with the
 * chapter (get_chapter()'s `pictures`), exactly as for a picture in the text, so a photo in its
 * check, or removed by a moderator, shows the same quiet box and a photo has the same Report button
 * (CLAUDE.md rules 6 and 19).
 * Who uses it: RecipeChapter and HowToChapter (the photo of the result), RecipeSteps and HowToSteps
 * (a photo of a step). What it calls: ChapterPicture.
 */
import type { PictureView } from '@/features/pictures/api/pictures';
import { ChapterPicture } from '@/features/pictures/components/ChapterPicture';
import type { LayoutPicture } from '@/schemas/layoutFields';

/** The chapter's pictures by ID, as get_chapter() gives them. */
export type ChapterPictures = Record<string, PictureView>;

/** What the photo needs. */
export interface LayoutPictureViewProps {
  /** The photo in the fields, or undefined when the writer added none. */
  picture: LayoutPicture | undefined;
  pictures: ChapterPictures;
  /** Under a step the photo is less tall and sits at the text's left edge. */
  place: 'text' | 'step';
}

/**
 * Renders the photo.
 *
 * @returns the photo, or null when there is none
 */
export function LayoutPictureView({ picture, pictures, place }: LayoutPictureViewProps) {
  if (picture === undefined) return null;
  return (
    <ChapterPicture
      pictureId={picture.id}
      alt={picture.alt}
      view={pictures[picture.id]}
      canReport
      place={place}
    />
  );
}
