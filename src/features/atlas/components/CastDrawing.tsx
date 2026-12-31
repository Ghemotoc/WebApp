/**
 * CastDrawing: the box with the relationship map in it (story S1-E17-39). The map takes the full
 * width of its box and grows downward with the cast, so nothing scrolls sideways, nothing is cut
 * off and nothing has to be zoomed or dragged.
 *
 * Who uses it: RelationshipMap. What it calls: useCastLayout, CastLines and CastPeople.
 */
import { useRef, type MouseEvent } from 'react';

import type { StoryCast, StoryCharacter } from '../api/characters';
import type { CastFocus } from '../hooks/useCastFocus';
import { useCastLayout } from '../hooks/useCastLayout';
import { highlightOf } from '../lib/castFocus';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { CastLines } from './CastLines';
import { CastPeople } from './CastPeople';

/** What the drawing needs. */
export interface CastDrawingProps {
  cast: StoryCast;
  /** The characters with at least one relationship. */
  people: StoryCharacter[];
  focus: CastFocus;
  cardId: string;
}

/**
 * Renders the map.
 *
 * @returns the box, empty for the moment the places are being worked out
 */
export function CastDrawing({ cast, people, focus, cardId }: CastDrawingProps) {
  const { t } = useAtlasTranslation();
  const boxRef = useRef<HTMLDivElement>(null);
  const map = useCastLayout(boxRef, people, cast.relationships);
  const highlight = map === null ? null : highlightOf(map.lines, focus.shown);

  /** A press on the empty map lets go of the pick; a press on a name is the name's own. */
  function onPress(event: MouseEvent<HTMLDivElement>) {
    if (event.target instanceof Element && event.target.closest('button') === null) focus.clear();
  }

  return (
    // The press is a shortcut for the mouse: Escape and "Show everyone" do the same for everybody.
    // eslint-disable-next-line jsx-a11y/click-events-have-key-events, jsx-a11y/no-noninteractive-element-interactions
    <div
      ref={boxRef}
      role="group"
      aria-label={t('readers.areas.names.relationship_map')}
      aria-busy={map === null}
      data-testid="atlas-relationship-map"
      className="cast-map relative min-w-0 overflow-hidden rounded-card border"
      onClick={onPress}
    >
      {map === null ? (
        <div className="cast-map-wait" />
      ) : (
        // Centered: the box is up to 8 px wider than the map (useCastLayout rounds its width).
        <div className="relative mx-auto" style={{ width: map.width, height: map.height }}>
          <CastLines map={map} highlight={highlight} colours={cast.relationshipColours} />
          <CastPeople
            map={map}
            characters={people}
            highlight={highlight}
            focus={focus}
            cardId={cardId}
          />
        </div>
      )}
    </div>
  );
}
