/**
 * Who and what stands out on the relationship map (story S1-E17-39). At rest nobody does. Pointing
 * at a name or picking it brings out that person, the people they know and the lines between them.
 * Picking a kind of relationship brings out only the lines of that kind.
 *
 * Who calls it: useCastFocus and CastDrawing. What it calls: nothing.
 */
import type { MapLine } from './castMap';
import type { RelationshipCategory } from './relationshipCategories';

/** What the reader picked: a person, a kind of relationship, or nothing. */
export type CastPick =
  { type: 'person'; id: string } | { type: 'kind'; category: RelationshipCategory } | null;

/** What stands out now; null while the map is at rest. */
export interface CastHighlight {
  /** The people who don't fade. */
  people: Set<string>;
  /** The categories each line shows in color, by its place in the list; the other lines fade. */
  lines: Map<number, RelationshipCategory[]>;
}

/** The kinds one line shows: every kind for a picked person's line, only itself for a picked kind. */
function shownKinds(line: MapLine, pick: NonNullable<CastPick>): RelationshipCategory[] {
  if (pick.type === 'kind') {
    return line.categories.filter((category) => category === pick.category);
  }
  return line.ids.includes(pick.id) ? line.categories : [];
}

/**
 * Works out what stands out.
 *
 * @param lines - the map's lines
 * @param pick - the person or the kind
 * @returns the people and lines that stand out, or null at rest
 */
export function highlightOf(lines: MapLine[], pick: CastPick): CastHighlight | null {
  if (pick === null) return null;
  const highlight: CastHighlight = {
    people: new Set(pick.type === 'person' ? [pick.id] : []),
    lines: new Map(),
  };
  lines.forEach((line, index) => {
    const shown = shownKinds(line, pick);
    if (shown.length === 0) return;
    highlight.lines.set(index, shown);
    line.ids.forEach((id) => highlight.people.add(id));
  });
  return highlight;
}
