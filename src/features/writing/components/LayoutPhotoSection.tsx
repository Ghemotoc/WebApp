/**
 * LayoutPhotoSection: the photo of the result at the top of a recipe or how-to guide, in the
 * chapter editor (S1-E3-14, COOK-4g).
 *
 * Readers meet it above everything else, so the box sits first. It is optional: publishing never
 * asks for it. While picture uploads are off and there is no photo, the section isn't drawn.
 * Who uses it: RecipeFieldsEditor ("Photo of the dish") and HowToFieldsEditor ("Photo of the
 * finished piece"). What it calls: useChapterForNewPicture and LayoutPictureField.
 */
import type { LayoutPicture } from '@/schemas/layoutFields';

import { useChapterForNewPicture } from '../hooks/useChapterForNewPicture';

import { LayoutPictureField } from './LayoutPictureField';

/** What the section needs. */
export interface LayoutPhotoSectionProps {
  /** Unique on the page: the heading's and the button's ids are made from it. */
  id: string;
  heading: string;
  hint: string;
  picture: LayoutPicture | null;
  onChange: (picture: LayoutPicture | null) => void;
}

/**
 * Renders the section.
 *
 * @returns the heading, the hint and the photo field, or null when there is nothing to offer
 */
export function LayoutPhotoSection(props: LayoutPhotoSectionProps) {
  const canAdd = useChapterForNewPicture() !== null;
  if (!canAdd && props.picture === null) return null;
  const headingId = `${props.id}-heading`;
  return (
    <section aria-labelledby={headingId} className="flex flex-col gap-4">
      <div className="flex flex-col gap-1">
        <h2 id={headingId} className="m-0 type-subheading text-ink-heading">
          {props.heading}
        </h2>
        <p className="m-0 type-meta text-ink-muted">{props.hint}</p>
      </div>
      <LayoutPictureField
        id={props.id}
        rowName={props.heading}
        picture={props.picture}
        onChange={props.onChange}
      />
    </section>
  );
}
