/**
 * PublicConnections: the relationship map or the family tree a writer shares (story S1-E17-33:
 * "the relationship map with its list version, the family tree … read-only and with nothing
 * private in it").
 *
 * The same drawings as the writer's Connections page. The map comes with its list version, each
 * relationship with the shared Report button (S1-E17-34; the preview leaves it out); a person's
 * card on the map and a box of the tree open the character's public page while Characters is
 * public. Who uses it: PublicPlanView. What it calls: RelationshipMap, FamilyTreeView,
 * useRelationshipWords, PlanGuardPill (the preview's mark for a relationship that waits for a
 * chapter, story 6.14) and ReportButton.
 */
import { ReportButton } from '@/features/reporting/components/ReportButton';

import type { CharacterRelationship } from '../api/characters';
import type { PublicPlan } from '../api/publicPlan';
import { useRelationshipWords, type RelationshipWords } from '../hooks/useRelationshipWords';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { FamilyTreeView } from './FamilyTreeView';
import { PlanGuardPill } from './PlanGuardPill';
import { RelationshipMap } from './RelationshipMap';

/** What the area needs. */
export interface PublicConnectionsProps {
  plan: PublicPlan;
  kind: 'map' | 'tree';
  base: string;
  isPreview: boolean;
}

/** The map's list version: every shown relationship in words, each with Report. */
function PublicRelationshipList({
  relationships,
  words,
  guards,
  isPreview,
}: {
  relationships: CharacterRelationship[];
  words: RelationshipWords;
  guards: PublicPlan['itemGuards'];
  isPreview: boolean;
}) {
  const { t } = useAtlasTranslation();
  return (
    <section aria-labelledby="atlas-public-list-heading" className="flex flex-col gap-2">
      <h2
        id="atlas-public-list-heading"
        className="m-0 font-heading type-heading font-bold text-ink-heading"
      >
        {t('connections.list.heading')}
      </h2>
      {relationships.length === 0 && (
        <p className="m-0 text-ink-muted">{t('connections.list.none')}</p>
      )}
      <ul className="m-0 list-none p-0">
        {relationships.map((relationship) => (
          <li
            key={relationship.id}
            className="flex flex-wrap items-center justify-between gap-3 border-b border-hairline py-2 last:border-b-0"
          >
            <span className="min-w-0 break-words text-ink">{words.sentence(relationship)}</span>
            {/* The preview marks one that waits for a chapter (story 6.14). */}
            <PlanGuardPill guard={guards[relationship.id]} />
            {!isPreview && (
              <ReportButton
                itemType="atlas_item"
                itemReference={relationship.id}
                itemLabel={words.sentence(relationship)}
              />
            )}
          </li>
        ))}
      </ul>
    </section>
  );
}

/**
 * Renders the map with its list, or the tree. The list always holds every relationship: it is the
 * map in words, whatever the reader picked on the map (S1-E17-39).
 *
 * @returns the area's content
 */
export function PublicConnections({ plan, kind, base, isPreview }: PublicConnectionsProps) {
  const words = useRelationshipWords(plan.cast);
  // A person's card opens the character's page only while Characters is public.
  const addressOf = (characterId: string) =>
    plan.areas.includes('characters') ? `${base}/characters/${characterId}` : null;
  if (kind === 'tree') {
    return <FamilyTreeView addressOf={addressOf} cast={plan.cast} words={words} />;
  }
  return (
    <div className="flex min-w-0 flex-col gap-6">
      <RelationshipMap addressOf={addressOf} cast={plan.cast} words={words} />
      <PublicRelationshipList
        relationships={plan.cast.relationships}
        words={words}
        guards={plan.itemGuards}
        isPreview={isPreview}
      />
    </div>
  );
}
