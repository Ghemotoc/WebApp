/**
 * CastPeople: the people on the relationship map, each a button with a face and a name (story
 * S1-E17-39).
 *
 * Pointing at one, or reaching it with the keyboard, brings out who they know; pressing it keeps
 * that (aria-pressed). People who aren't connected fade: the face to 30%, the name to a lighter
 * color that still reads at 4.5:1 (WCAG 2.2, 1.4.3). A button is never smaller than 44 px.
 * Who uses it: CastDrawing. What it calls: CastFace.
 */
import type { FocusEvent } from 'react';

import type { StoryCharacter } from '../api/characters';
import type { CastFocus } from '../hooks/useCastFocus';
import type { PlacedCastMap } from '../hooks/useCastLayout';
import type { CastHighlight } from '../lib/castFocus';
import type { MapPoint } from '../lib/castLayoutGeometry';
import { nameGap, narrowMapWidth, type MapFace } from '../lib/castMap';

import { CastFace } from './CastFace';

/** What the people need. */
export interface CastPeopleProps {
  map: PlacedCastMap;
  characters: StoryCharacter[];
  highlight: CastHighlight | null;
  focus: CastFocus;
  /** The card's ID, which a picked name controls. */
  cardId: string;
}

/** What one person needs. */
interface CastPersonProps {
  character: StoryCharacter;
  face: MapFace;
  place: MapPoint;
  /** The name's text style, for a wide or a narrow map. */
  nameStyle: string;
  isFaded: boolean;
  focus: CastFocus;
  cardId: string;
}

/**
 * The name under the face, in one or two lines, on the map's own color so no line cuts it. Screen
 * readers get the full name, also when the drawn one is cut with "…".
 */
function PersonName({
  name,
  lines,
  nameStyle,
}: {
  name: string;
  lines: string[];
  nameStyle: string;
}) {
  return (
    <span className={`cast-map-name rounded-cover px-1 ${nameStyle} whitespace-nowrap`}>
      <span className="sr-only">{name}</span>
      {lines.map((line, index) => (
        <span key={index} aria-hidden="true" className="block">
          {line}
        </span>
      ))}
    </span>
  );
}

/** One person: the button at its place on the map. */
function CastPerson(props: CastPersonProps) {
  const { character, face, place, nameStyle, isFaded, focus, cardId } = props;
  const isPicked = focus.pick?.type === 'person' && focus.pick.id === character.id;
  /** Only the keyboard's focus points at a name; after a press the mouse says it already. */
  const onFocus = (event: FocusEvent<HTMLButtonElement>) => {
    if (event.currentTarget.matches(':focus-visible')) focus.pointAt(character.id);
  };
  return (
    <li
      className="absolute"
      style={{
        left: place.x - face.width / 2,
        top: place.y - face.face / 2,
        width: face.width,
        height: face.height,
      }}
    >
      <button
        type="button"
        data-map-person={character.id}
        aria-pressed={isPicked}
        aria-controls={isPicked ? cardId : undefined}
        className={`cast-map-person flex size-full flex-col items-center rounded-field ${isFaded ? 'is-faded' : ''} ${isPicked ? 'is-picked' : ''}`}
        style={{ gap: nameGap }}
        onPointerEnter={(event) => {
          if (event.pointerType === 'mouse') focus.pointAt(character.id);
        }}
        onPointerLeave={() => focus.pointAt(null)}
        onFocus={onFocus}
        onBlur={() => focus.pointAt(null)}
        onClick={() => focus.togglePerson(character.id)}
      >
        {/* The ring keeps the map's color round the face, so lines stop just before it. */}
        <span className="cast-map-ring inline-flex shrink-0 rounded-full">
          <CastFace character={character} size={face.face} family={face.family} />
        </span>
        <PersonName name={character.name} lines={face.nameLines} nameStyle={nameStyle} />
      </button>
    </li>
  );
}

/**
 * Renders the people.
 *
 * @returns the list of buttons, each at its place
 */
export function CastPeople({ map, characters, highlight, focus, cardId }: CastPeopleProps) {
  const nameStyle = map.width < narrowMapWidth ? 'type-meta' : 'type-label';
  const characterById = new Map(characters.map((character) => [character.id, character]));
  return (
    <ul className="m-0 list-none p-0">
      {map.faces.map((face, index) => {
        const character = characterById.get(face.id);
        // Somebody deleted while the new map is being worked out.
        if (character === undefined) return null;
        return (
          <CastPerson
            key={face.id}
            character={character}
            face={face}
            place={map.places[index] as MapPoint}
            nameStyle={nameStyle}
            isFaded={highlight !== null && !highlight.people.has(face.id)}
            focus={focus}
            cardId={cardId}
          />
        );
      })}
    </ul>
  );
}
