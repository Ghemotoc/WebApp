/**
 * RelationshipPickers: who is connected to whom, and how, at the top of the relationship form
 * (story S1-E17-14; boards E24 and E25). Three ways to stand:
 * - on a character's sheet, the sheet's character is fixed and the other one is picked;
 * - on the Relationships page, both are picked;
 * - when a relationship is changed (S1-E17-41), the two characters stay and the first drop-down
 *   only says which of them the sentence starts with, so picking the other one turns it round.
 * Who uses it: AddRelationshipForm. What it calls: Select, RelationshipKindPicker and
 * CharacterFace.
 */
import { Select } from '@/components/ui/Select';

import type { NewRelationship, StoryCast } from '../api/characters';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { CharacterFace } from './CharacterFace';
import { RelationshipKindPicker } from './RelationshipKindPicker';

/** The "Pick a character" option, then every character except the one to leave out. */
function characterOptions(cast: StoryCast, leaveOutId: string, pickLabel: string) {
  return [
    { value: '', label: pickLabel },
    ...cast.characters
      .filter((character) => character.id !== leaveOutId)
      .map((character) => ({ value: character.id, label: character.name })),
  ];
}

/** What the pickers need. */
export interface RelationshipPickersProps {
  idPrefix: string;
  cast: StoryCast;
  draft: NewRelationship;
  /** 'both' are picked; 'other' on a sheet, whose character is fixed; 'direction' for a change. */
  picks: 'both' | 'other' | 'direction';
  layout: 'stacked' | 'row';
  change: (part: Partial<NewRelationship>) => void;
}

/** What the fixed first character needs. */
interface FixedCharacterProps {
  idPrefix: string;
  cast: StoryCast;
  characterId: string;
  /** Which of the two it is: "Character" or "Other character". */
  side: 'from' | 'to';
}

/**
 * A character that can't be changed, read-only: its face and name in a field-like box under its
 * label (board E24 draws it this way instead of a drop-down with one choice). Its label and height are
 * those of Select, so the two line up side by side.
 */
function FixedCharacter({ idPrefix, cast, characterId, side }: FixedCharacterProps) {
  const { t } = useAtlasTranslation();
  const labelId = `${idPrefix}-${side}-label`;
  const character = cast.characters.find((candidate) => candidate.id === characterId) ?? null;
  const name = character?.name ?? '';
  return (
    <div role="group" aria-labelledby={labelId} className="flex flex-col gap-2">
      <span id={labelId} className="type-label font-semibold text-ink-heading">
        {t(`connections.add.${side}`)}
      </span>
      <span className="field-box flex h-11 items-center gap-3 px-4 type-body">
        <CharacterFace id={characterId} name={name} character={character} />
        {name}
      </span>
    </div>
  );
}

/**
 * The first character of a relationship being changed: a drop-down with its two characters.
 * Picking the other one turns the sentence round; no third character can join.
 */
function DirectionPicker({
  idPrefix,
  cast,
  draft,
  change,
}: Omit<RelationshipPickersProps, 'picks' | 'layout'>) {
  const { t } = useAtlasTranslation();
  const nameOf = (id: string) => cast.characters.find((one) => one.id === id)?.name ?? '';
  return (
    <Select
      id={`${idPrefix}-from`}
      label={t('connections.add.from')}
      isLabelVisible
      isLabelAbove
      options={[draft.fromId, draft.toId].map((id) => ({ value: id, label: nameOf(id) }))}
      value={draft.fromId}
      onChange={(fromId) => {
        // The one that isn't first comes second, so the pair stays the same.
        if (fromId !== draft.fromId) change({ fromId, toId: draft.fromId });
      }}
    />
  );
}

/**
 * The first character, the relationship and the other one. In a dialog with a fixed character
 * (board E24, and a change) the first one stands alone, with Relationship and Other character side
 * by side under it from 640 px; where both are picked they stand under each other, or side by side
 * from 768 px (board E25).
 *
 * @returns the three fields
 */
export function RelationshipPickers(props: RelationshipPickersProps) {
  const { idPrefix, cast, draft, picks, layout, change } = props;
  const { t } = useAtlasTranslation();
  const pickLabel = t('connections.add.pickCharacter');
  const toPicker = (
    <Select
      id={`${idPrefix}-to`}
      label={t('connections.add.to')}
      isLabelVisible
      isLabelAbove
      options={characterOptions(cast, draft.fromId, pickLabel)}
      value={draft.toId}
      onChange={(toId) => change({ toId })}
    />
  );
  const kindPicker = (
    <RelationshipKindPicker idPrefix={idPrefix} kind={draft.kind} change={change} />
  );
  if (picks !== 'both') {
    const fixed = { idPrefix, cast };
    const isChange = picks === 'direction';
    return (
      <>
        {isChange ? (
          <DirectionPicker {...fixed} draft={draft} change={change} />
        ) : (
          <FixedCharacter {...fixed} characterId={draft.fromId} side="from" />
        )}
        <div className="grid items-start gap-x-6 gap-y-4 min-[640px]:grid-cols-2">
          {kindPicker}
          {isChange ? <FixedCharacter {...fixed} characterId={draft.toId} side="to" /> : toPicker}
        </div>
      </>
    );
  }
  return (
    <div
      className={
        layout === 'row'
          ? 'grid items-start gap-4 min-[768px]:grid-cols-3'
          : 'flex flex-col items-start gap-4'
      }
    >
      <Select
        id={`${idPrefix}-from`}
        label={t('connections.add.from')}
        isLabelVisible
        isLabelAbove
        options={characterOptions(cast, draft.toId, pickLabel)}
        value={draft.fromId}
        onChange={(fromId) => change({ fromId })}
      />
      {kindPicker}
      {toPicker}
    </div>
  );
}
