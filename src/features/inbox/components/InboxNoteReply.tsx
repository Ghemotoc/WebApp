/**
 * InboxNoteReply: the reply box under a note open in the Inbox (NEWLOOK-9a; board E12: "a reply
 * that goes into the chapter's notes, not into Messages").
 *
 * A labelled box, the line saying where the reply goes, and Reply, the one raspberry button in the
 * panel. Reply stays pressable; pressed empty, it says what is missing beside the box and moves
 * the focus there (design books item 9). A refusal (comments paused, the account gate, the limit)
 * shows in plain words; the words stay in the box for another try.
 * Who shows it: InboxNotePanel. What it calls: useNoteReply.
 */
import { useState, type FormEvent } from 'react';

import { Button } from '@/components/ui/Button';
import { FieldProblem } from '@/components/ui/FieldProblem';
import { Notice } from '@/components/ui/Notice';
import { errorShownByHook } from '@/lib/errorShownByHook';
import { useMissingField } from '@/lib/forms/useMissingField';

import { useNoteReply, type NoteReplyTarget } from '../hooks/useNoteReply';
import { useInboxTranslation } from '../registerInboxTranslations';

/** The box's id, for its label, the missing line and the focus. */
const boxId = 'inbox-note-reply';

/**
 * Renders the form.
 *
 * @param props.target - the chapter and the comment the reply answers
 * @param props.name - who wrote the note, for the label
 * @returns the form
 */
export function InboxNoteReply({ target, name }: { target: NoteReplyTarget; name: string }) {
  const { t } = useInboxTranslation();
  const [body, setBody] = useState('');
  const reply = useNoteReply(target);
  const missing = useMissingField(body.trim() === '', boxId);

  /** Posts the reply and empties the box once it is saved; a failure keeps the words. */
  function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    void reply
      .reply(body.trim())
      .then(() => setBody(''))
      .catch(errorShownByHook);
  }

  return (
    <form
      noValidate
      onSubmit={missing.submitWhenReady(handleSubmit)}
      className="flex flex-col gap-2"
    >
      <label htmlFor={boxId} className="type-label text-ink-heading">
        {t('note.replyLabel', { name })}
      </label>
      <textarea
        dir="auto"
        id={boxId}
        rows={3}
        value={body}
        onChange={(event) => setBody(event.target.value)}
        aria-describedby={missing.isShown ? `${boxId}-missing ${boxId}-hint` : `${boxId}-hint`}
        aria-invalid={missing.isShown ? true : undefined}
        className="block w-full resize-y rounded-field border border-control-border bg-(--field) px-4 py-3 type-body text-ink focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-(--focus-ring)"
      />
      <FieldProblem id={`${boxId}-missing`} isShown={missing.isShown}>
        {t('note.missing')}
      </FieldProblem>
      <p id={`${boxId}-hint`} className="m-0 type-meta">
        {t('note.replyHint')}
      </p>
      <Button type="submit" className="w-fit" disabled={reply.isPosting}>
        {t('note.reply')}
      </Button>
      <div aria-live="polite">
        {reply.isPosted && body === '' && <p className="m-0 type-body">{t('note.sent')}</p>}
        {reply.isFailed && <Notice tone="error">{t('note.failed')}</Notice>}
      </div>
    </form>
  );
}
