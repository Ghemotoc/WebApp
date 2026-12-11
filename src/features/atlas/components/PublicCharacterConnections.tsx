/**
 * PublicCharacterConnections: how one character is connected to the others readers can see
 * (user stories bundle 6, story 6.18, board E37).
 *
 * Rows between hairlines (kit .rels, board E37): the relationship in words as a link to the other
 * character's page, and its category in bold at the row's end ("Family", "Allies"). The plan only carries relationships between
 * characters readers can see, so every row's other character has a page. Who uses it:
 * PublicCharacter. What it calls: useRelationshipWords, categoryOf and PlanGuardPill.
 */
import { Link } from 'react-router';

import type { PublicPlan } from '../api/publicPlan';
import { useRelationshipWords } from '../hooks/useRelationshipWords';
import { categoryOf } from '../lib/relationshipCategories';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { PlanGuardPill } from './PlanGuardPill';

/** What the list needs. */
export interface PublicCharacterConnectionsProps {
  plan: PublicPlan;
  characterId: string;
  /** The base address of the readers' (or the preview's) pages. */
  base: string;
}

/**
 * Renders the connections.
 *
 * @returns the heading and the rows, or nothing when the character has none shown
 */
export function PublicCharacterConnections({
  plan,
  characterId,
  base,
}: PublicCharacterConnectionsProps) {
  const { t } = useAtlasTranslation();
  const words = useRelationshipWords(plan.cast);
  // Step 1: the relationships this character is part of, either way round.
  const own = plan.cast.relationships.filter(
    (relationship) => relationship.fromId === characterId || relationship.toId === characterId,
  );
  if (own.length === 0) return null;
  // Step 2: one row each, the sentence told from this character's side where it can be.
  return (
    <section aria-labelledby="atlas-public-links-heading" className="flex min-w-0 flex-col gap-3">
      <h3
        id="atlas-public-links-heading"
        className="m-0 font-heading type-subheading font-semibold text-ink-heading"
      >
        {t('publicPlan.character.connections')}
      </h3>
      <ul className="m-0 flex list-none flex-col p-0">
        {own.map((relationship) => {
          const otherId =
            relationship.fromId === characterId ? relationship.toId : relationship.fromId;
          return (
            <li
              key={relationship.id}
              className="flex min-w-0 flex-wrap items-center gap-x-3 gap-y-1 border-t border-hairline py-2 first:border-t-0"
            >
              <Link
                to={`${base}/characters/${otherId}`}
                className="min-w-0 flex-1 type-body wrap-anywhere text-ink no-underline hover:underline"
              >
                {words.sentence(relationship, characterId)}
              </Link>
              <div className="empty:hidden">
                <PlanGuardPill guard={plan.itemGuards[relationship.id]} />
              </div>
              <span className="type-meta font-semibold text-ink-heading">
                {t(`connections.categories.${categoryOf(relationship.kind)}`)}
              </span>
            </li>
          );
        })}
      </ul>
    </section>
  );
}
