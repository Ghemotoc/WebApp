/**
 * AddActForm: "Add act" under the chapter board's hint (bundle GAPS-2a; story 6.9, board E28).
 *
 * One button; pressed, it opens a small form with the act's name, "Add" and "Cancel". The new act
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
 * The closed state: where the story stands against the free plan's acts (PREMIUM-1), then "Add act".
 *
 * @param props.actCount - how many acts the story has
 * @param props.onOpen - opens the form
 * @returns the notice and the button
 */
function ClosedAddAct({ actCount, onOpen }: { actCount: number; onOpen: () => void }) {
  const { t } = useAtlasTranslation();
  return (
    <>
      <FreeLimitNotice kind="acts" count={actCount} />
      {/* Board E28: a quiet button of its own size, on its own line under the hint. */}
      <Button variant="secondary" className="self-start" onClick={onOpen}>
        <ActionIcon name="plus" size={16} />
        {t('storyline.board.acts.add')}
      </Button>
    </>
  );
}

/**
 * Renders the button or the open form.
 *
 * @param props.slug - the story's address
 * @returns "Add act", or the form with its message
 */
export function AddActForm({ slug }: { slug: string }) {
  const { t } = useAtlasTranslation();
  const { addAct, storyline } = useStoryline(slug);
  const [isOpen, setIsOpen] = useState(false);
  const [name, setName] = useState('');
  const [message, setMessage] = useState<string | null>(null);
  // True when the database refused the act at the free plan's limit (PREMIUM-1).
  const [isAtFreeLimit, setIsAtFreeLimit] = useState(false);
  const { isBusy, run } = useOneAtATime();

  // Opening the form puts the cursor in its box, so the keyboard carries on from the button.
  useEffect(() => {
    if (isOpen) document.getElementById(boxId)?.focus();
  }, [isOpen]);

  /** Closes the form and empties it. */
  function close() {
    setIsOpen(false);
    setName('');
    setMessage(null);
    setIsAtFreeLimit(false);
  }

  /** Adds the act and closes, or says why not. */
  async function add() {
    setMessage(null);
    setIsAtFreeLimit(false);
    if (name.trim() === '') return setMessage(t('storyline.board.acts.nameRequired'));
    await run(() => addAct(name))
      .then((hasRun) => hasRun && close())
      .catch((error: unknown) => {
        if (refusalHintOf(error) === freeLimitHint) return setIsAtFreeLimit(true);
        setMessage(t(actFailureKey(error, 'addFailed')));
      });
  }

  if (!isOpen) {
    return <ClosedAddAct actCount={storyline?.acts.length ?? 0} onOpen={() => setIsOpen(true)} />;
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
            label={t('storyline.board.acts.name')}
            maxLength={80}
            value={name}
            onChange={(event) => setName(event.target.value)}
          />
        </div>
        <Button type="submit" disabled={isBusy}>
          {t('storyline.board.acts.addSubmit')}
        </Button>
        <Button variant="secondary" onClick={close}>
          {t('storyline.board.acts.cancel')}
        </Button>
      </div>
      <AddFormMessage message={message} isAtFreeLimit={isAtFreeLimit} kind="acts" />
    </form>
  );
}
