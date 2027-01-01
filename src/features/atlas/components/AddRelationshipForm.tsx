/**
 * AddRelationshipForm: "Add a relationship" on a character sheet and on the Connections page
 * (story S1-E17-14: "when I pick another character, a relationship type and an optional note,
 * then the relationship is saved"; bundle G10 ATLAS, part b, handoff A4 and A5).
 *
 * On a sheet the first character is the sheet's own, shown read-only with its face; on the
 * Relationships page both are picked. In the sheet's dialog (user stories bundle 6, story 6.5,
 * board E24) Relationship (the twelve kinds, Cousin of and Custom) and Other character sit side
 * by side under it; at the foot of the Relationships page (story 6.6, board E25) the three
 * pickers sit side by side, and the "Read it from the first character…" hint shows for the first
 * three visits only. A cousin also says which cousin; Custom asks for the writer's own label both
 * ways. The note is one line. When the new relationship clashes with one already there, a yellow
 * box explains it under the note and the buttons turn to Save anyway and Go back: it is advice,
 * never a block. In the
 * dialog, Go back closes it (onCancel). A relationship is saved once: a double click saves once,
 * and one that is already there is refused in plain words (GAPS-3 break test, 10 Nov 2026).
 * The same form changes a relationship (S1-E17-41): it opens filled in, the two characters stay,
 * and the button says Save. Who uses it: AddRelationshipDialog and ChangeRelationshipDialog. What
 * it calls: RelationshipPickers, useRelationshipAdd
 * (which calls the onAdd prop, useRelationshipChangers' relate), findClash and
 * useRelationshipWords for the warning's sentences.
 */
import { useState } from 'react';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { TextInput } from '@/components/ui/TextInput';

import type { CharacterRelationship, NewRelationship, StoryCast } from '../api/characters';
import { toneOf, useRelationshipAdd } from '../hooks/useRelationshipAdd';
import { useRelationshipWords } from '../hooks/useRelationshipWords';
import { findClash } from '../lib/relationshipClash';
import { draftFromRelationship } from '../lib/relationshipDraft';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { CousinPickers } from './CousinPickers';
import { RelationshipClashPanel } from './RelationshipClashPanel';
import { RelationshipOwnWords } from './RelationshipOwnWords';
import { RelationshipPickers } from './RelationshipPickers';

/** What the form needs. */
export interface AddRelationshipFormProps {
  /** Makes the field ids unique when two forms could share a page. */
  idPrefix: string;
  cast: StoryCast;
  /** The sheet's character; left out on the Connections page, where both are picked. */
  fixedFromId?: string;
  /** The relationship being changed; left out when a new one is added (S1-E17-41). */
  changing?: CharacterRelationship;
  /** 'row' puts the three pickers side by side from 768 px (board E25); 'stacked' by default. */
  layout?: 'stacked' | 'row';
  /** False once the writer has seen the hint for three visits (story 6.6). */
  showsHint?: boolean;
  /** Saves the relationship; throws when it can't. */
  onAdd: (relationship: NewRelationship) => Promise<void>;
  /** In the dialog: Go back, beside Add relationship, closes it (story 6.5). */
  onCancel?: () => void;
}

/** A blank form: a first cousin, not removed, is ready in case the writer picks "Cousin of". */
const emptyDraft: NewRelationship = {
  fromId: '',
  toId: '',
  kind: 'parent_of',
  customLabel: '',
  reverseLabel: '',
  cousinDegree: 1,
  cousinRemoved: 0,
  note: '',
};

/**
 * What is missing before the draft can be saved, as a text key, or null when it is ready.
 *
 * @param draft - what the writer has filled in so far
 */
function missingPart(draft: NewRelationship): string | null {
  if (draft.fromId === '' || draft.toId === '') return 'connections.add.pickBoth';
  if (draft.kind === 'custom' && draft.customLabel.trim() === '') {
    return 'connections.add.labelRequired';
  }
  return null;
}

/** Which characters the writer picks: both, only the other one on a sheet, or the direction. */
function picksFor(changing: CharacterRelationship | undefined, fixedFromId: string | undefined) {
  if (changing !== undefined) return 'direction';
  return fixedFromId === undefined ? 'both' : 'other';
}

/** The draft as a relationship, so the warning can put it into words. */
function asRelationship(draft: NewRelationship): CharacterRelationship {
  return { ...draft, id: '', fromSeries: false };
}

/** What the type's own fields need. */
interface KindDetailsProps {
  idPrefix: string;
  cast: StoryCast;
  draft: NewRelationship;
  change: (part: Partial<NewRelationship>) => void;
}

/** A cousin's degree, or "Other"'s own words; nothing for the other types. */
function KindDetails({ idPrefix, cast, draft, change }: KindDetailsProps) {
  const { t } = useAtlasTranslation();
  const words = useRelationshipWords(cast);
  if (draft.kind === 'cousin_of') {
    return (
      <CousinPickers
        idPrefix={idPrefix}
        degree={draft.cousinDegree}
        removed={draft.cousinRemoved}
        change={change}
      />
    );
  }
  if (draft.kind !== 'custom') return null;
  // A name reads better than "the first character", once one is picked.
  const fromName = words.nameOf(draft.fromId) || t('connections.add.firstStandIn');
  const toName = words.nameOf(draft.toId) || t('connections.add.secondStandIn');
  return (
    <RelationshipOwnWords
      idPrefix={idPrefix}
      fromName={fromName}
      toName={toName}
      customLabel={draft.customLabel}
      reverseLabel={draft.reverseLabel}
      change={change}
    />
  );
}

/** What the form's lower part needs. */
interface NoteOrClashProps extends KindDetailsProps {
  clash: CharacterRelationship | null;
  /** True while a save is on its way: Add relationship waits. */
  isBusy: boolean;
  /** The main button's words: Add relationship, or Save for a change. */
  saveLabel: string;
  onBack: () => void;
  onSave: () => void;
  /** In the dialog: Go back beside Add relationship closes it. */
  onCancel?: () => void;
}

/**
 * The note, then Add relationship or, on a clash, the warning with Save anyway and Go back. The
 * note stays above the warning (board E24): it is the relationship's own private note, and the
 * writer can say there how both are true.
 */
function NoteOrClash(props: NoteOrClashProps) {
  const { idPrefix, cast, draft, clash, isBusy, saveLabel, change, onBack, onSave, onCancel } =
    props;
  const { t } = useAtlasTranslation();
  const words = useRelationshipWords(cast);
  const note = (
    <TextInput
      id={`${idPrefix}-note`}
      label={t('connections.add.note')}
      placeholder={t('connections.add.notePlaceholder')}
      maxLength={1000}
      value={draft.note}
      onChange={(event) => change({ note: event.target.value })}
    />
  );
  if (clash !== null) {
    return (
      <>
        {note}
        <RelationshipClashPanel
          existing={words.sentence(clash)}
          proposed={words.sentence(asRelationship(draft))}
          onBack={() => {
            // Back to the pickers: the Relationship drop-down takes the focus once the warning closes.
            onBack();
            requestAnimationFrame(() => document.getElementById(`${idPrefix}-kind`)?.focus());
          }}
          onSave={onSave}
        />
      </>
    );
  }
  return (
    <>
      {note}
      {/* The main button first, then Go back in the dialog (ButtonRow; design books item 8). */}
      <ButtonRow>
        <Button type="submit" disabled={isBusy}>
          {saveLabel}
        </Button>
        {onCancel !== undefined && (
          <Button type="button" variant="secondary" onClick={onCancel}>
            {t('connections.clash.back')}
          </Button>
        )}
      </ButtonRow>
    </>
  );
}

/** The state of one form: the draft, the message, and the clash being shown. */
function useRelationshipDraft(
  fixedFromId: string | undefined,
  changing: CharacterRelationship | undefined,
) {
  // A change opens with the relationship as it is. On a sheet the first character is the sheet's
  // own; after a save the form starts blank.
  const freshDraft =
    changing === undefined
      ? { ...emptyDraft, fromId: fixedFromId ?? '' }
      : draftFromRelationship(changing);
  const [draft, setDraft] = useState<NewRelationship>(freshDraft);
  const [message, setMessage] = useState<{ tone: 'error' | 'success'; text: string } | null>(null);
  const [clash, setClash] = useState<CharacterRelationship | null>(null);
  /** Changes one part of the draft; a change to the pickers closes the warning. */
  const change = (part: Partial<NewRelationship>) => {
    setDraft({ ...draft, ...part });
    if (!('note' in part)) setClash(null);
  };
  const reset = () => {
    setDraft(freshDraft);
    setClash(null);
  };
  return { draft, change, reset, message, setMessage, clash, setClash };
}

/**
 * Renders the form.
 *
 * @returns the pickers, the type's own fields, the note, Add relationship and, on a clash, the
 *   warning
 */
export function AddRelationshipForm({
  idPrefix,
  cast,
  fixedFromId,
  changing,
  layout = 'stacked',
  showsHint = true,
  onAdd,
  onCancel,
}: AddRelationshipFormProps) {
  const { t } = useAtlasTranslation();
  const { draft, change, reset, message, setMessage, clash, setClash } = useRelationshipDraft(
    fixedFromId,
    changing,
  );

  // The relationship being changed is neither its own double nor its own clash.
  const others = cast.relationships.filter((one) => one.id !== changing?.id);
  const { isBusy, addOnce } = useRelationshipAdd(others, onAdd);
  // What every part of the form shares.
  const shared = { idPrefix, cast, draft, change };

  /** Saves the relationship once and starts a fresh form, or says why not. */
  async function save() {
    const outcome = await addOnce(draft);
    // Another save is still running (a double click): this one did nothing.
    if (outcome === 'busy') return;
    if (outcome === 'added') reset();
    setMessage({ tone: toneOf(outcome), text: t(`connections.add.${outcome}`) });
  }

  /** Add relationship: checks what is missing, then any clash, then saves. */
  async function add() {
    setMessage(null);
    const missing = missingPart(draft);
    if (missing !== null) return setMessage({ tone: 'error', text: t(missing) });
    // A clash is advice: the warning opens, and Save anyway still saves.
    const found = findClash(others, draft);
    if (found !== null) return setClash(found);
    await save();
  }

  return (
    <form
      className="flex flex-col gap-4"
      onSubmit={(event) => {
        event.preventDefault();
        void add();
      }}
    >
      {showsHint && <p className="m-0 type-meta">{t('connections.add.hint')}</p>}
      <RelationshipPickers {...shared} picks={picksFor(changing, fixedFromId)} layout={layout} />
      <KindDetails {...shared} />
      <NoteOrClash
        {...shared}
        clash={clash}
        isBusy={isBusy}
        saveLabel={t(changing === undefined ? 'connections.add.button' : 'connections.change.save')}
        onBack={() => setClash(null)}
        onSave={() => void save()}
        onCancel={onCancel}
      />
      <div aria-live="polite">
        {message !== null && <Notice tone={message.tone}>{message.text}</Notice>}
      </div>
    </form>
  );
}
