/**
 * ConnectionsMapView: the Map view of the writer's Relationships page (story S1-E17-15; user
 * stories bundle 6, story 6.6, board E25).
 *
 * Top to bottom, as the board draws it: "Show categories", the map and its key ("Category colours"
 * under it, where the writer picks each category's colour, saved on the story), then
 * "Relationships" with the count and every relationship in words (each with Delete, which offers
 * "Removed. Undo" for 8 seconds, "Keep private" and "Readers see it from", story 6.14). The
 * category switches filter the map and the list together. "Add a relationship" is the page's
 * heading button, which opens a dialog (boards E24 and E25, NEWLOOK-8b); the form no longer sits
 * at the foot of the map.
 * With no relationship yet, one line says so and nothing else shows (S1-E3-23): the switches, the
 * key and the colours have nothing to filter or explain.
 * Who uses it: ConnectionsPage. What it calls: RelationshipMap, RelationshipList,
 * ItemVisibilityControls, useRelationshipChangers and useRelationshipColour.
 */
import { useState } from 'react';

import type { StoryCast } from '../api/characters';
import { useRelationshipChangers } from '../hooks/useRelationshipChangers';
import { useRelationshipColour } from '../hooks/useRelationshipColour';
import type { RelationshipWords } from '../hooks/useRelationshipWords';
import { categoryOf, type RelationshipCategory } from '../lib/relationshipCategories';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { ItemVisibilityControls } from './ItemVisibilityControls';
import { RelationshipList } from './RelationshipList';
import { RelationshipMap } from './RelationshipMap';

/** What the view needs. */
export interface ConnectionsMapViewProps {
  slug: string;
  cast: StoryCast;
  words: RelationshipWords;
  addressOf: (characterId: string) => string | null;
}

/** "Relationships": the count, then every shown relationship in words. */
function RelationshipsSection({
  slug,
  cast,
  words,
  hiddenCategories,
}: Omit<ConnectionsMapViewProps, 'addressOf'> & { hiddenCategories: RelationshipCategory[] }) {
  const { t } = useAtlasTranslation();
  const { unrelate } = useRelationshipChangers(slug);
  const shown = cast.relationships.filter(
    (relationship) => !hiddenCategories.includes(categoryOf(relationship.kind)),
  );
  return (
    // Each section opens with a hairline and 24 px above its heading (board E25's .fgroup).
    <section
      aria-labelledby="atlas-relationships-heading"
      className="flex min-w-0 flex-col gap-2 border-t border-hairline pt-6"
    >
      <h2
        id="atlas-relationships-heading"
        className="m-0 font-heading type-heading font-bold text-ink-heading"
      >
        {t('connections.list.heading')}
      </h2>
      <p className="m-0 type-meta text-ink-muted">
        {t('connections.list.count', { count: shown.length })}
      </p>
      <RelationshipList
        relationships={shown}
        words={words}
        colours={cast.relationshipColours}
        showsSeriesLabels={cast.series !== null}
        onDelete={unrelate}
        extra={(relationship, sentence) => (
          <ItemVisibilityControls
            slug={slug}
            itemId={relationship.id}
            itemName={sentence}
            allowsGuard
          />
        )}
      />
    </section>
  );
}

/**
 * Renders the map and the list.
 *
 * @returns the Map view, or one line while there is no relationship
 */
export function ConnectionsMapView({ slug, cast, words, addressOf }: ConnectionsMapViewProps) {
  const { t } = useAtlasTranslation();
  const { pickColour } = useRelationshipColour(slug);
  // The switches the map and the list share (story 6.6: "filters the map and the list together").
  const [hiddenCategories, setHiddenCategories] = useState<RelationshipCategory[]>([]);
  // "Add a relationship" at the top of the page is the one thing to do now.
  if (cast.relationships.length === 0) {
    return <p className="m-0 type-body text-ink-muted">{t('connections.list.none')}</p>;
  }
  return (
    <div className="flex min-w-0 flex-col gap-8">
      <RelationshipMap
        addressOf={addressOf}
        cast={cast}
        words={words}
        hiddenCategories={hiddenCategories}
        onHiddenChange={setHiddenCategories}
        onPickColour={pickColour}
      />
      <RelationshipsSection
        slug={slug}
        cast={cast}
        words={words}
        hiddenCategories={hiddenCategories}
      />
    </div>
  );
}
