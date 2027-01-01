/**
 * GuidePictureImage: a guide's picture, whole and never cropped, from public/guide-pictures/ (story
 * S1-E11-126; Grace's notes of 1 Jan 2027: the marks on a picture are placed in percent of all of it).
 *
 * Each picture lies there in two sizes, "anne-shirley.webp" and "anne-shirley-600.webp" (600 px
 * wide), so a phone never loads the large one; src/test/guidePictures.test.ts fails when one is
 * missing. Its size keeps the place while it loads, so nothing jumps.
 * Who shows it: PictureWithMarksBlock, GuideTopPicture and GuideBook.
 */
import { cn } from '@/lib/utils';
import type { GuidePicture } from '@/schemas/guideBlocks';

/** What the picture needs. */
interface GuidePictureImageProps {
  picture: GuidePicture;
  altText: string;
  /** The widths it is drawn at, for the browser's choice of file. */
  sizes: string;
  /** True for the picture at the top, which is in sight at once. */
  isFirst?: boolean;
  className?: string;
}

/**
 * Renders the picture.
 *
 * @param props.picture - the file and its size
 * @param props.altText - what it shows, for readers who can't see it
 * @param props.sizes - the drawn widths
 * @param props.isFirst - true when it is in sight at once
 * @param props.className - its place and width
 * @returns the image
 */
export function GuidePictureImage(props: GuidePictureImageProps) {
  const { file, width, height } = props.picture;
  const large = `/guide-pictures/${file}`;
  const small = large.replace(/\.webp$/, '-600.webp');
  return (
    <img
      src={large}
      srcSet={`${small} 600w, ${large} ${width ?? 1200}w`}
      sizes={props.sizes}
      width={width ?? undefined}
      height={height ?? undefined}
      alt={props.altText}
      loading={props.isFirst ? 'eager' : 'lazy'}
      decoding="async"
      className={cn('h-auto max-w-full rounded-card', props.className)}
    />
  );
}
