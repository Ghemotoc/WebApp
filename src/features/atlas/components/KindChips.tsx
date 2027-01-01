/**
 * KindChips: one chip for each kind of relationship the story uses (story S1-E17-39). Pressing one
 * shows only the lines of that kind; pressing it again shows everybody. Each chip carries a piece
 * of its line, so the row is the map's key too; a pressed chip shows a tick in its place.
 *
 * It replaces the switches that hid a category (story S1-E17-15).
 * Who uses it: RelationshipMap. What it calls: the shared Chip and LineSample.
 */
import { Chip } from '@/components/ui/Chip';

import type { CharacterRelationship } from '../api/characters';
import {
  categoryOf,
  relationshipCategories,
  type RelationshipCategory,
  type RelationshipColours,
} from '../lib/relationshipCategories';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { LineSample } from './LineSample';

/** What the chips need. */
export interface KindChipsProps {
  relationships: CharacterRelationship[];
  /** The kind picked now, or null. */
  picked: RelationshipCategory | null;
  onToggle: (category: RelationshipCategory) => void;
  colours: RelationshipColours;
}

/**
 * Renders the chips.
 *
 * @returns the named group of chips
 */
export function KindChips({ relationships, picked, onToggle, colours }: KindChipsProps) {
  const { t } = useAtlasTranslation();
  const used = new Set(relationships.map((relationship) => categoryOf(relationship.kind)));
  return (
    <div
      role="group"
      aria-label={t('connections.map.categoriesLabel')}
      className="flex flex-wrap gap-2"
    >
      {relationshipCategories
        .filter((category) => used.has(category))
        .map((category) => (
          <Chip
            key={category}
            isPressed={picked === category}
            onPressedChange={() => onToggle(category)}
          >
            <span className="inline-flex items-center gap-3">
              {t(`connections.categories.${category}`)}
              {picked !== category && <LineSample category={category} colours={colours} />}
            </span>
          </Chip>
        ))}
    </div>
  );
}
