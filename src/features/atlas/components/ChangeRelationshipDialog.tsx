/**
 * ChangeRelationshipDialog: "Change a relationship", opened by Change in a list of relationships
 * (story S1-E17-41: "I don't delete it and type the note again").
 *
 * The same dialog and form as "Add a relationship", filled in with the relationship. Save changes
 * it, closes the dialog and offers "Relationship changed. Undo" for 8 seconds; Undo puts the old
 * one back. A double and a clash are answered inside the form, in the same words as for a new one.
 * Close, Esc or Go back leave everything as it was.
 * Who uses it: RelationshipList. What it calls: Sheet, AddRelationshipForm, isUnchanged, useUndo
 * and onChange (useRelationshipChangers' change).
 */
import { Sheet } from '@/components/ui/Sheet';
import { useUndo } from '@/lib/undo/useUndo';

import type { CharacterRelationship, NewRelationship, StoryCast } from '../api/characters';
import { isUnchanged } from '../lib/relationshipDraft';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AddRelationshipForm } from './AddRelationshipForm';

/** What the dialog needs. */
export interface ChangeRelationshipDialogProps {
  /** The relationship being changed, or null while the dialog is closed. */
  relationship: CharacterRelationship | null;
  cast: StoryCast;
  onClose: () => void;
  /** Saves the change and returns how to put the old one back; throws when it can't. */
  onChange: (before: CharacterRelationship, after: NewRelationship) => Promise<() => Promise<void>>;
}

/**
 * Renders the dialog; nothing shows while it is closed.
 *
 * @returns the Sheet with the filled-in form
 */
export function ChangeRelationshipDialog({
  relationship,
  cast,
  onClose,
  onChange,
}: ChangeRelationshipDialogProps) {
  const { t } = useAtlasTranslation();
  const { offerUndo } = useUndo();

  /** Saves, closes and offers Undo. A refusal goes back to the form, which says why. */
  async function save(before: CharacterRelationship, after: NewRelationship) {
    // Nothing changed: there is nothing to save or to undo.
    if (isUnchanged(before, after)) return onClose();
    const undo = await onChange(before, after);
    onClose();
    offerUndo({ message: t('connections.change.changedUndo'), undo });
  }

  return (
    <Sheet
      isOpen={relationship !== null}
      onClose={onClose}
      title={t('connections.change.heading')}
      placement="centre"
    >
      {/* Mounted only while open, so each opening starts from the relationship as it is. */}
      {relationship !== null && (
        <AddRelationshipForm
          idPrefix="atlas-change-relationship"
          cast={cast}
          changing={relationship}
          onAdd={(after) => save(relationship, after)}
          onCancel={onClose}
        />
      )}
    </Sheet>
  );
}
