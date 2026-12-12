/**
 * AddActForm: "Add act" on the chapter board (bundle GAPS-2a; story 6.9, board E28).
 *
 * AddActButton is the quiet "Add act" at the right of the Storyline heading (board E28,
 * NEWLOOK-8b); pressed, it opens AddActForm under the view switch: a small form with the act's
 * name, "Add" and "Cancel". The new act
 * comes after the story's other acts, as a column before "No act". The cap of 12 acts went in
 * PREMIUM-1; FreeLimitNotice says where the story stands against the free plan's 3, and a refused
 * add shows the Premium note. "Add" waits while a save is on its way and a name another act has is
 * refused in plain words (break test, 10 Nov 2026). Who uses it: StorylinePage, on the Board view.
 * What it calls: useStoryline's addAct.
 */
import { useEffect, useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { TextInput } from '@/components/ui/TextInput';
import { freeLimitHint } from '@/features/premium/api/premium';
import { FreeLimitNotice } from '@/features/premium/components/FreeLimitNotice';

import { refusalHintOf } from '../api/checkedAnswer';
import { actFailureKey } from '../api/storyline';
import { useOneAtATime } from '../hooks/useOneAtATime';
import { useStoryline } from '../hooks/useStoryline';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AddFormMessage } from './AddFormMessage';

/** The ID of the name box, so opening the form can put the cursor in it. */
const boxId = 'atlas-add-act-name';

/**
 * "Add act", the quiet button at the right of the Storyline heading (board E28).
 *
 * @param props.onOpen - opens the form
 * @param props.isPart - true for a book of poems: "Add a part" (board E38)
 * @returns the button
 */
export function AddActButton({ onOpen, isPart = false }: { onOpen: () => void; isPart?: boolean }) {
  const { t } = useAtlasTranslation();
  return (
    <Button variant="secondary" onClick={onOpen}>
      <ActionIcon name="plus" size={16} />
      {t(isPart ? 'poetry.parts.add' : 'storyline.board.acts.add')}
    </Button>
  );
}

/**
 * Renders where the story stands against the free plan's acts (PREMIUM-1), or the form while it
 * is open.
 *
 * @param props.slug - the story's address
 * @param props.isOpen - true once "Add act" was pressed
 * @param props.onClose - closes the form
 * @param props.isPart - true for a book of poems: the box says "Part name" (board E38)
 * @returns the notice, or the form
 */
export function AddActForm({
  slug,
  isOpen,
  onClose,
  isPart = false,
}: {
  slug: string;
  isOpen: boolean;
  onClose: () => void;
  isPart?: boolean;
}) {
  const { storyline } = useStoryline(slug);
  if (!isOpen) return <FreeLimitNotice kind="acts" count={storyline?.acts.length ?? 0} />;
  // Mounted afresh at each opening, so the form always starts empty.
  return <OpenAddActForm slug={slug} onClose={onClose} isPart={isPart} />;
}

/**
 * The open form: the act's name, "Add" and "Cancel", with its message.
 *
 * @param props.slug - the story's address
 * @param props.onClose - closes the form
 * @param props.isPart - true for a book of poems: the box says "Part name" (board E38)
 * @returns the form
 */
function OpenAddActForm(props: { slug: string; onClose: () => void; isPart: boolean }) {
  const { slug, onClose, isPart } = props;
  const { t } = useAtlasTranslation();
  const { addAct } = useStoryline(slug);
  const [name, setName] = useState('');
  const [message, setMessage] = useState<string | null>(null);
  // True when the database refused the act at the free plan's limit (PREMIUM-1).
  const [isAtFreeLimit, setIsAtFreeLimit] = useState(false);
  const { isBusy, run } = useOneAtATime();

  // Opening the form puts the cursor in its box, so the keyboard carries on from the button.
  useEffect(() => {
    document.getElementById(boxId)?.focus();
  }, []);

  /** Adds the act and closes, or says why not. */
  async function add() {
    setMessage(null);
    setIsAtFreeLimit(false);
    if (name.trim() === '') return setMessage(t('storyline.board.acts.nameRequired'));
    await run(() => addAct(name))
      .then((hasRun) => hasRun && onClose())
      .catch((error: unknown) => {
        if (refusalHintOf(error) === freeLimitHint) return setIsAtFreeLimit(true);
        setMessage(t(actFailureKey(error, 'addFailed')));
      });
  }

  return (
    <form
      className="flex max-w-xl min-w-0 flex-col gap-3"
      onSubmit={(event) => {
        event.preventDefault();
        void add();
      }}
    >
      <div className="flex flex-wrap items-end gap-3">
        <div className="min-w-0 flex-1 basis-48">
          <TextInput
            id={boxId}
            label={t(isPart ? 'poetry.parts.name' : 'storyline.board.acts.name')}
            maxLength={80}
            value={name}
            onChange={(event) => setName(event.target.value)}
          />
        </div>
        <Button type="submit" disabled={isBusy}>
          {t('storyline.board.acts.addSubmit')}
        </Button>
        <Button variant="secondary" onClick={onClose}>
          {t('storyline.board.acts.cancel')}
        </Button>
      </div>
      <AddFormMessage message={message} isAtFreeLimit={isAtFreeLimit} kind="acts" />
    </form>
  );
}
