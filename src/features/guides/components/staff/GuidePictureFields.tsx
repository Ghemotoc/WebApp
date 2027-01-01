/**
 * GuidePictureFields: the picture beside a guide's title, with its description and caption (story
 * S1-E11-125). Optional; a picture needs its description, for people who can't see it.
 *
 * Who shows it: GuideForm. What it calls: GuidePartFields.
 */
import type { GuideContent } from '@/schemas/guides';

import { topPictureParts } from '../../lib/guideParts';

import type { GuideFieldsProps } from './guideFieldsProps';
import { GuidePartFields } from './GuidePartFields';

/**
 * Renders the picture's fields.
 *
 * @returns the fields; nothing in a translation of a guide without a picture
 */
export function GuidePictureFields(props: GuideFieldsProps) {
  const { guide, language, problemOf, onChange, englishGuide } = props;
  const { picture, pictureAlt, pictureCaption } = guide;
  return (
    <GuidePartFields
      parts={topPictureParts}
      value={{ picture, pictureAlt, pictureCaption }}
      path=""
      language={language}
      isLocked={englishGuide !== null}
      problemOf={problemOf}
      onChange={(next) => onChange({ ...guide, ...(next as Partial<GuideContent>) })}
    />
  );
}
