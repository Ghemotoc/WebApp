/**
 * RelationshipList: relationships written out as sentences, each with Change and Delete (story S1-E17-14:
 * "it is listed on both [sheets], and I can delete it"; S1-E17-15: "the same relationships are
 * available as a list"; S1-E17-41: Change).
 *
 * Change opens the relationship filled in, in a dialog (ChangeRelationshipDialog). Delete deletes at once and the shared undo note offers "Undo" for 8 seconds, which puts the
 * relationship back exactly as it was (design books item 14: Undo instead of asking; it replaces
 * the Story Atlas principle of a second, confirming click; story 6.6: "Removed. Undo"). The
 * list's rows have a fine line between them (DoD: label rows), and Delete is a text button (board
 * E25). On the Connections page each sentence has its category under it, in bold after its colour
 * dot (board E25's meta line; CALM-9: the colour shows "on the list labels"). In a book of a
 * series each row also says "From the series" or "This book only" (PREMIUM-2b, board E42).
 * Who uses it: CharacterRelationshipsSection and ConnectionsMapView. What it calls: onDelete and
 * onChange (from useRelationshipChangers), ChangeRelationshipDialog and useUndo.
 */
import { useState, type ReactNode } from 'react';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { useUndo } from '@/lib/undo/useUndo';

import type { CharacterRelationship, StoryCast } from '../api/characters';
import type { RelationshipWords } from '../hooks/useRelationshipWords';
import { categoryOf, type RelationshipColours } from '../lib/relationshipCategories';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { CategoryDot } from './CategoryDot';
import {
  ChangeRelationshipDialog,
  type ChangeRelationshipDialogProps,
} from './ChangeRelationshipDialog';
import { SeriesItemLabel } from './SeriesItemLabel';

/** What the list needs. */
export interface RelationshipListProps {
  /** The story's characters and every relationship, for the Change dialog. */
  cast: StoryCast;
  relationships: CharacterRelationship[];
  words: RelationshipWords;
  /** Changes one relationship and returns how to put the old one back; throws when it can't. */
  onChange: ChangeRelationshipDialogProps['onChange'];
  /** Deletes one relationship and returns how to put it back; throws when it can't. */
  onDelete: (relationshipId: string) => Promise<() => Promise<void>>;
  /** Anything more under a relationship: "Keep private" on the Connections page (S1-E17-32). */
  extra?: (relationship: CharacterRelationship, sentence: string) => ReactNode;
  /** The sheet's character, so an "Other" relationship reads from their side (G10b). */
  viewpointId?: string;
  /** The writer's category colours: when given, each sentence starts with its colour dot. */
  colours?: RelationshipColours;
  /** True for a book in a series: each row says "From the series" or "This book only"
   * (PREMIUM-2b, board E42; a relationship is a series one when both its people are). */
  showsSeriesLabels?: boolean;
}

/** What one row needs: the list's props, for one relationship. */
interface RelationshipRowProps extends Omit<
  RelationshipListProps,
  'relationships' | 'cast' | 'onChange'
> {
  relationship: CharacterRelationship;
  /** Opens the Change dialog with this relationship. */
  onOpenChange: (relationship: CharacterRelationship) => void;
}

/** The sentence and, when the colours are given, its category under it with the colour dot. */
function RowSentence({
  relationship,
  sentence,
  colours,
}: {
  relationship: CharacterRelationship;
  sentence: string;
  colours: RelationshipColours | undefined;
}) {
  const { t } = useAtlasTranslation();
  const category = categoryOf(relationship.kind);
  return (
    <span className="flex min-w-0 flex-col gap-1">
      <span className="type-body break-words text-ink">{sentence}</span>
      {colours !== undefined && (
        <span className="flex items-center gap-2 type-meta font-semibold text-ink">
          <CategoryDot category={category} colours={colours} />
          {t(`connections.categories.${category}`)}
        </span>
      )}
    </span>
  );
}

/** One relationship's row: the sentence, Change and Delete, and the note. */
function RelationshipRow({
  relationship,
  words,
  onOpenChange,
  onDelete,
  extra,
  viewpointId,
  colours,
  showsSeriesLabels = false,
}: RelationshipRowProps) {
  const { t } = useAtlasTranslation();
  const { offerUndo } = useUndo();
  const [failed, setFailed] = useState(false);
  const sentence = words.sentence(relationship, viewpointId);

  /** Deletes at once, then offers Undo; or says plainly that it couldn't. */
  async function remove() {
    setFailed(false);
    let putBack: () => Promise<void>;
    try {
      putBack = await onDelete(relationship.id);
    } catch {
      setFailed(true);
      return;
    }
    offerUndo({ message: t('connections.list.deletedUndo', { sentence }), undo: putBack });
  }

  return (
    <li className="flex flex-col gap-2 border-b border-hairline py-3 last:border-b-0">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <RowSentence relationship={relationship} sentence={sentence} colours={colours} />
        {showsSeriesLabels && <SeriesItemLabel fromSeries={relationship.fromSeries} />}
        <span className="flex items-center gap-3">
          <Button variant="text" onClick={() => onOpenChange(relationship)}>
            {t('connections.change.open')}
            <span className="sr-only"> {sentence}</span>
          </Button>
          <Button variant="text" onClick={() => void remove()}>
            {t('connections.list.delete')}
            <span className="sr-only"> {sentence}</span>
          </Button>
        </span>
      </div>
      {relationship.note !== '' && (
        <p className="m-0 type-body break-words whitespace-pre-line text-ink-muted">
          {relationship.note}
        </p>
      )}
      {extra?.(relationship, sentence)}
      <div aria-live="polite">
        {failed && <Notice tone="error">{t('connections.list.failed')}</Notice>}
      </div>
    </li>
  );
}

/**
 * Renders the list, or a plain line when there is nothing in it.
 *
 * @returns the list of relationships
 */
export function RelationshipList({
  cast,
  relationships,
  onChange,
  ...rowProps
}: RelationshipListProps) {
  const { t } = useAtlasTranslation();
  // The relationship in the Change dialog, or null while it is closed.
  const [changing, setChanging] = useState<CharacterRelationship | null>(null);
  if (relationships.length === 0) {
    return <p className="m-0 text-ink-muted">{t('connections.list.none')}</p>;
  }
  return (
    <>
      <ul className="m-0 list-none p-0">
        {relationships.map((relationship) => (
          <RelationshipRow
            key={relationship.id}
            relationship={relationship}
            onOpenChange={setChanging}
            {...rowProps}
          />
        ))}
      </ul>
      {/* One dialog for the whole list. */}
      <ChangeRelationshipDialog
        relationship={changing}
        cast={cast}
        onClose={() => setChanging(null)}
        onChange={onChange}
      />
    </>
  );
}
