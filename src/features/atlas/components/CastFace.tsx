/**
 * CastFace: a round face of the relationship map, with the character's picture or their first
 * letters on the color of their family (story S1-E17-39).
 *
 * The name is always written beside it, so the face is hidden from screen readers.
 * Who uses it: CastPeople and CastCard. What it calls: visiblePictureUrl and faceLettersOf.
 */
import type { StoryCharacter } from '../api/characters';
import { faceLettersOf } from '../lib/castMap';
import { visiblePictureUrl } from '../lib/characterPicture';

/** The letters' style for a face this big, from the largest down. */
const letterStyles: readonly [number, string][] = [
  [76, 'type-h2'],
  [60, 'type-heading'],
  [48, 'type-subheading'],
  [0, 'type-card-title'],
];

/**
 * Draws the face.
 *
 * @param props.character - whose face it is
 * @param props.size - its width and height in pixels
 * @param props.family - the family's color number, or null for the plain face
 * @returns the picture or the letters
 */
export function CastFace({
  character,
  size,
  family,
}: {
  character: StoryCharacter;
  size: number;
  family: number | null;
}) {
  const pictureUrl = visiblePictureUrl(character);
  const letterStyle = letterStyles.find(([smallest]) => size >= smallest)?.[1] ?? '';
  return (
    <span
      aria-hidden="true"
      data-family={family ?? 'none'}
      className={`cast-map-face inline-flex shrink-0 items-center justify-center overflow-hidden rounded-full ${letterStyle}`}
      style={{ width: size, height: size }}
    >
      {pictureUrl === null ? (
        faceLettersOf(character.name)
      ) : (
        <img src={pictureUrl} alt="" className="size-full object-cover" />
      )}
    </span>
  );
}
