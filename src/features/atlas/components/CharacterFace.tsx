/**
 * CharacterFace: a character's round face in a list: their drawn picture once it has passed the
 * check, otherwise a circle with their initials (user stories bundle 6, story 6.3: "each with a
 * circle of initials until a drawn picture passes the check"; boards E21 and E22). It replaces
 * the G10a rule that a character with no picture shows no circle.
 *
 * The circle's colour comes from the character's ID, so it stays the same everywhere. The name is
 * always written beside it, so the face is hidden from screen readers.
 * The large size (104 px) heads a character's sheet and the medium one (40 px) marks a row of the
 * Characters list (boards E22 and E23 in the new look, NEWLOOK-8a); the tiny one (32 px) marks a
 * voice in the point-of-view lanes (board E30, NEWLOOK-8b).
 * Who uses it: PovShareBars, PovLanesTable, CastAtAGlance, CastList, CharacterSheetHeader, PublicCast and
 * PublicCharacter. What it calls: initialsOf, beadStyleFor and lib/characterPicture.ts.
 */
import { beadStyleFor } from '@/features/avatars/lib/beadColours';
import { initialsOf } from '@/features/people/lib/formatting';

import type { StoryCharacter } from '../api/characters';
import { visiblePictureUrl } from '../lib/characterPicture';

/**
 * Each size's box: 32, 36, 40, 72 and 104 px (kit .cini.s, .cini, .cini, the readers' cast cards
 * of board E35 and .cini.xl).
 */
const faceSizeClasses = {
  tiny: 'size-8',
  small: 'size-9',
  medium: 'size-10',
  card: 'size-18',
  large: 'size-26',
} as const;

/** The initials' type for each size: bigger faces get bigger letters. */
const initialsTypes = {
  tiny: 'type-meta',
  small: 'type-meta',
  medium: 'type-meta',
  card: 'type-heading',
  large: 'type-h2',
} as const;

/**
 * Renders the face: 36 px in a list, 64 px at the top of a sheet.
 *
 * @param props.id - the character's ID, which picks the circle's colour
 * @param props.name - the character's name, for the initials
 * @param props.character - the full character when known, for the picture; null shows initials
 * @param props.size - tiny (32 px, the point-of-view lanes, board E30), small (36 px, the
 *   default), medium (40 px), card (72 px, the readers' cast cards, board E35) or large (104 px)
 * @param props.alt - the picture's description where the face stands for the picture itself (the
 *   sheet's header, story 6.4: "with alt text to describe it"); left out in a list, where the name
 *   beside it says who it is
 * @returns the picture or the initials circle, hidden from screen readers
 */
export function CharacterFace({
  id,
  name,
  character,
  size = 'small',
  alt = '',
}: {
  id: string;
  name: string;
  character: Pick<StoryCharacter, 'picture' | 'pictureAlt'> | null;
  size?: keyof typeof faceSizeClasses;
  alt?: string;
}) {
  const pictureUrl = character === null ? null : visiblePictureUrl(character);
  // Step 1: the box's size, and the initials' type to match it.
  const sizeClass = faceSizeClasses[size];
  const initialsType = initialsTypes[size];
  // Step 2: a picture that passed the check wins over the initials.
  if (pictureUrl !== null) {
    return (
      <img
        src={pictureUrl}
        alt={alt}
        className={`${sizeClass} shrink-0 rounded-full object-cover`}
      />
    );
  }
  return (
    <span
      aria-hidden="true"
      style={beadStyleFor(id)}
      className={`avatar-bead inline-flex ${sizeClass} shrink-0 items-center justify-center rounded-full font-body ${initialsType} font-semibold`}
    >
      <span className="avatar-bead-initials">{initialsOf(name)}</span>
    </span>
  );
}
