/**
 * RelationshipMap: a story's cast as faces and lines that don't cross (story S1-E17-39, Sasha's
 * drawing, approved by Robert, 31 Dec 2026; it replaces the map of cards of story S1-E17-15).
 *
 * - A chip for each kind of relationship, then one line that says how the map works.
 * - The map (CastDrawing): one thin grey line for each two people, until somebody points at a name.
 * - The card of the person picked (CastCard).
 * - "Category colors" (the writer's map only), where the writer picks each category's color.
 * - The rest of the cast, "Not on the map yet".
 * The list of relationships, which says it all in words, stands under it on every page that shows
 * the map.
 * Places that a writer dragged before 25 November 2026 stay in the database (map_x and map_y), but
 * no map draws them: they were made for wide cards and would put names on top of each other.
 * Who uses it: ConnectionsMapView, PublicConnections and AtlasMapSample.
 */
import { useId, useMemo } from 'react';

import { useIsNarrowScreen } from '@/app/shell/useIsNarrowScreen';

import type { StoryCast } from '../api/characters';
import { useCastFocus } from '../hooks/useCastFocus';
import type { RelationshipWords } from '../hooks/useRelationshipWords';
import { castMapOf, narrowMapWidth, splitMapCast } from '../lib/castMap';
import type { RelationshipCategory, RelationshipSwatch } from '../lib/relationshipCategories';
import { useAtlasTranslation } from '../registerAtlasTranslations';
import { useCastMapTranslation } from '../registerCastMapTranslations';

import { CastCard } from './CastCard';
import { CastDrawing } from './CastDrawing';
import { CategoryColoursFold } from './CategoryColoursFold';
import { KindChips } from './KindChips';

/** What the map needs. */
export interface RelationshipMapProps {
  /** Where "Open character" goes: their sheet, a reader page, or null for no link. */
  addressOf: (characterId: string) => string | null;
  cast: StoryCast;
  words: RelationshipWords;
  /** Saves a category's color; left out on a readers' map, which has no color picker. */
  onPickColour?: (category: RelationshipCategory, swatch: RelationshipSwatch) => Promise<void>;
}

/** How the map works, in one line: with a mouse, or with a finger. */
function MapHint({ hasFamilies }: { hasFamilies: boolean }) {
  const { t } = useCastMapTranslation();
  const isNarrow = useIsNarrowScreen();
  return (
    <p className="m-0 type-meta text-ink-muted">
      {hasFamilies && `${t('familyHint')} `}
      {t(isNarrow ? 'tapHint' : 'pointHint')}
    </p>
  );
}

/** "Not on the map yet": the characters with no relationship. */
function OffMapLine({ offMap, words }: { offMap: string[]; words: RelationshipWords }) {
  const { t } = useAtlasTranslation();
  return (
    <p className="m-0 type-meta text-ink-muted">
      {t('connections.map.offMap', { names: offMap.map((id) => words.nameOf(id)).join(', ') })}
    </p>
  );
}

/** The characters on the map, those left off it, and everybody's family color. */
function useMapCast(cast: StoryCast) {
  return useMemo(() => {
    const { onMap, offMap } = splitMapCast(
      cast.characters.map((character) => character.id),
      cast.relationships,
    );
    const people = cast.characters.filter((character) => onMap.includes(character.id));
    // The families are the same at every width.
    const { faces } = castMapOf(people, cast.relationships, narrowMapWidth);
    return { people, offMap, familyOf: new Map(faces.map((face) => [face.id, face.family])) };
  }, [cast]);
}

/**
 * Renders the chips, the map, the picked person's card and the characters not on the map.
 *
 * @returns the map's whole block
 */
export function RelationshipMap({ addressOf, cast, words, onPickColour }: RelationshipMapProps) {
  const { t } = useAtlasTranslation();
  const cardId = useId();
  const focus = useCastFocus();
  const { people, offMap, familyOf } = useMapCast(cast);
  const { pick } = focus;
  const picked =
    pick?.type === 'person' ? people.find((character) => character.id === pick.id) : undefined;
  if (people.length === 0) {
    return <p className="m-0 text-ink-muted">{t('connections.map.none')}</p>;
  }

  /** Lets go of the person and puts the keyboard back on their name, as the card goes away. */
  function showEveryone(id: string) {
    focus.clear();
    document
      .querySelector<HTMLElement>(`[data-map-person="${CSS.escape(id)}"]`)
      ?.focus({ preventScroll: true });
  }

  return (
    <div className="flex min-w-0 flex-col gap-4">
      <KindChips
        relationships={cast.relationships}
        picked={pick?.type === 'kind' ? pick.category : null}
        onToggle={focus.toggleKind}
        colours={cast.relationshipColours}
      />
      <MapHint hasFamilies={[...familyOf.values()].some((family) => family !== null)} />
      <CastDrawing cast={cast} people={people} focus={focus} cardId={cardId} />
      {picked !== undefined && (
        <CastCard
          id={cardId}
          character={picked}
          family={familyOf.get(picked.id) ?? null}
          cast={cast}
          words={words}
          address={addressOf(picked.id)}
          onShowEveryone={() => showEveryone(picked.id)}
          onAway={focus.clear}
        />
      )}
      {onPickColour !== undefined && (
        <CategoryColoursFold colours={cast.relationshipColours} onPick={onPickColour} />
      )}
      {offMap.length > 0 && <OffMapLine offMap={offMap} words={words} />}
    </div>
  );
}
