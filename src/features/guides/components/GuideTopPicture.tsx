/**
 * GuideTopPicture: the picture of a guide, beside its title from 1200 px and under the title block on
 * smaller screens (story S1-E11-126; board A13n-Guide). It shows whole: at most 560 px wide or tall,
 * and 320 px tall on a phone, so the first words of the guide are near (Sasha, 1 January 2027).
 *
 * Who shows it: GuidePage's header. What it calls: GuidePictureImage and GuideWords.
 */
import type { GuideContent } from '@/schemas/guides';

import { isDrawablePicture } from '../lib/guidePictureFile';
import { GuidePictureImage } from './blocks/GuidePictureImage';
import { GuideWords } from './blocks/GuideWords';

/**
 * Renders the picture with its caption.
 *
 * @param props.content - the guide
 * @param props.language - its language
 * @returns the figure, or nothing for a guide without a picture
 */
export function GuideTopPicture({
  content,
  language,
}: {
  content: GuideContent;
  language: string;
}) {
  const { picture, pictureAlt = '', pictureCaption } = content;
  if (!isDrawablePicture(picture)) return null;
  return (
    <figure className="m-0 flex w-fit max-w-full flex-col gap-3 min-[1200px]:max-w-[560px] min-[1200px]:shrink-0">
      <GuidePictureImage
        picture={picture}
        altText={pictureAlt}
        sizes="(min-width: 768px) 480px, 320px"
        isFirst
        className="max-h-[320px] w-auto md:max-h-[560px]"
      />
      {pictureCaption && (
        // The caption is as wide as the picture, never wider.
        <figcaption className="w-0 min-w-full">
          <GuideWords markdown={pictureCaption} language={language} look="source" />
        </figcaption>
      )}
    </figure>
  );
}
