/**
 * PictureWithMarksBlock: a picture with numbered marks and what each one says (story S1-E11-126; board
 * A13n-Guide). The list stands beside the picture from 768 px, under it on a phone.
 *
 * The circles on the picture are hidden from screen readers, because the description and the list say
 * the same. They are placed from the left edge in every language: a picture doesn't mirror when the
 * text runs from right to left.
 * Who shows it: GuideBlockView. What it calls: GuidePictureImage, GuideWords and NoteNumber.
 */
import { withBrand } from '@/features/website/lib/brandText';
import type { GuideBlock } from '@/schemas/guideBlocks';

import { isDrawablePicture } from '../../lib/guidePictureFile';
import { GuidePictureImage } from './GuidePictureImage';
import { GuideWords, NoteNumber } from './GuideWords';

/** The block, one mark of it and the guide's language. */
type PictureBlock = Extract<GuideBlock, { type: 'pictureWithMarks' }>;
type PictureMark = NonNullable<PictureBlock['marks']>[number];

/** The circles, each on its place. */
function MarksOnPicture({ marks }: { marks: readonly PictureMark[] }) {
  return marks.map(({ x, y }, index) =>
    typeof x === 'number' && typeof y === 'number' ? (
      <span
        key={`${index}-${x}-${y}`}
        aria-hidden="true"
        style={{ left: `${x}%`, top: `${y}%` }}
        className="absolute grid size-8 -translate-1/2 place-items-center rounded-full border-2 border-on-footer bg-guide-number type-label text-on-footer"
      >
        {index + 1}
      </span>
    ) : null,
  );
}

/** What the marks say: number, title, note and source. */
function MarkList({ marks, language }: { marks: readonly PictureMark[]; language: string }) {
  return (
    <ol className="m-0 flex min-w-0 flex-1 list-none flex-col gap-6 p-0">
      {marks.map((mark, index) => (
        <li key={`${index}-${mark.title}`} className="flex items-start gap-4">
          <span className="flex h-[26px] items-center">
            <NoteNumber number={index + 1} />
          </span>
          <div className="flex min-w-0 flex-col gap-1">
            <h3 className="m-0 type-subheading wrap-anywhere text-ink-heading">
              {withBrand(mark.title)}
            </h3>
            <GuideWords markdown={mark.note} language={language} look="plain" />
            {mark.source !== undefined && (
              <GuideWords markdown={mark.source} language={language} look="source" />
            )}
          </div>
        </li>
      ))}
    </ol>
  );
}

/**
 * Renders the picture and its list.
 *
 * @param props.block - the picture, its words and marks
 * @param props.language - the guide's language
 * @returns the block; only the list when the picture can't be drawn
 */
export function PictureWithMarksBlock(props: { block: PictureBlock; language: string }) {
  const { block, language } = props;
  const { picture, marks = [] } = block;
  return (
    <div className="flex flex-col gap-8 md:flex-row md:items-center md:gap-10">
      {isDrawablePicture(picture) && (
        <figure className="m-0 flex w-full flex-col gap-3 md:w-[432px] md:max-w-1/2 md:shrink-0">
          <div className="relative">
            <GuidePictureImage
              picture={picture}
              altText={block.altText}
              sizes="(min-width: 768px) 432px, 92vw"
              className="block w-full"
            />
            <MarksOnPicture marks={marks} />
          </div>
          <figcaption>
            <GuideWords markdown={block.caption} language={language} look="source" />
          </figcaption>
        </figure>
      )}
      {marks.length > 0 && <MarkList marks={marks} language={language} />}
    </div>
  );
}
