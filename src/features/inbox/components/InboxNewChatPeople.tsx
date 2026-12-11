/**
 * InboxNewChatPeople: "To" in the Inbox's New chat dialog (NEWLOOK-9a; board E14-InboxNewChat):
 * a field that narrows the list by name, then the people found as a radio group; picking one
 * shows the message field under it.
 *
 * User story 4.2: the list holds only the people the reader follows whom the database says they
 * may write to now (new_chat_people(): can_message(), blocks and the under-18 rules); nobody else
 * can be found from here. The board also draws people who can't get a message, greyed with an i;
 * the database doesn't list them, so they don't show (docs/board-fixes.md).
 * Who shows it: InboxNewChatDialog. What it calls: useNewChatPeople.
 */
import { useState } from 'react';

import { choiceRowClassName } from '@/components/ui/choiceRowStyles';
import { Notice } from '@/components/ui/Notice';
import { TextInput } from '@/components/ui/TextInput';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import type { NewChatPerson } from '@/features/messages/api/messages';
import { useNewChatPeople } from '@/features/messages/hooks/useMessages';
import { useMessagesTranslation } from '@/features/messages/registerMessagesTranslations';

import { useInboxTranslation } from '../registerInboxTranslations';

/** What the picker needs. */
export interface InboxNewChatPeopleProps {
  /** The username picked, or null. */
  chosenHandle: string | null;
  onChoose: (person: NewChatPerson) => void;
  /** The message shown under the list after Send with nobody picked. */
  missingMessage: string | undefined;
}

/**
 * True when the person's name or username holds what was typed, ignoring case.
 *
 * @param person - one person in the list
 * @param typed - what is in the To field
 * @returns whether to show them
 */
function matches(person: NewChatPerson, typed: string): boolean {
  const wanted = typed.trim().toLowerCase();
  if (wanted === '') return true;
  return (
    person.handle.toLowerCase().includes(wanted) ||
    person.displayName.toLowerCase().includes(wanted)
  );
}

/**
 * The people found, as radio buttons.
 *
 * @returns the fieldset, or a line when nobody matches
 */
function PeopleChoices(props: InboxNewChatPeopleProps & { people: NewChatPerson[] }) {
  const { t } = useInboxTranslation();
  if (props.people.length === 0) {
    return <p className="m-0 type-body text-ink-muted">{t('newChat.nobodyFound')}</p>;
  }
  return (
    <fieldset
      className="m-0 flex flex-col gap-2 border-0 p-0"
      aria-describedby={props.missingMessage === undefined ? undefined : 'new-chat-who-missing'}
    >
      <legend className="sr-only">{t('newChat.peopleFound')}</legend>
      {props.people.map((person, index) => (
        <label key={person.handle} className={choiceRowClassName}>
          <span className="flex items-center gap-3">
            <input
              id={index === 0 ? 'new-chat-first-person' : undefined}
              type="radio"
              name="new-chat-person"
              value={person.handle}
              checked={props.chosenHandle === person.handle}
              onChange={() => props.onChoose(person)}
              className="size-6 shrink-0 cursor-pointer accent-(--link)"
            />
            <PersonAvatar name={person.displayName} handle={person.handle} size="small" />
            <span className="type-label text-ink-heading">{person.displayName}</span>
          </span>
        </label>
      ))}
      {props.missingMessage !== undefined && (
        <p id="new-chat-who-missing" className="m-0 type-meta text-destructive">
          {props.missingMessage}
        </p>
      )}
    </fieldset>
  );
}

/**
 * Renders To and the people found.
 *
 * @returns the field and the list, a line while nobody can be written to, or an error
 */
export function InboxNewChatPeople(props: InboxNewChatPeopleProps) {
  const { t } = useInboxTranslation();
  const messages = useMessagesTranslation();
  const [typed, setTyped] = useState('');
  const people = useNewChatPeople(true);
  if (people.isError) return <Notice tone="error">{messages.t('newChat.loadFailed')}</Notice>;
  if (people.data === undefined) return null;
  if (people.data.length === 0) {
    return <p className="m-0 type-body text-ink-muted">{messages.t('newChat.empty')}</p>;
  }
  return (
    <div className="flex flex-col gap-3">
      <TextInput
        id="new-chat-to"
        label={t('newChat.to')}
        hint={t('newChat.toHint')}
        value={typed}
        autoComplete="off"
        onChange={(event) => setTyped(event.target.value)}
      />
      <PeopleChoices {...props} people={people.data.filter((person) => matches(person, typed))} />
    </div>
  );
}
