/**
 * InboxPanel: the bordered panel beside the Inbox list (NEWLOOK-9a; boards E11 to E13, kit
 * .ixp: the page colour, a 1 px line, 16 px corners). It holds the chat or the note the address
 * names, or a line asking the reader to pick one. On phones and tablets it takes the whole width
 * while something is open, under a "Back to the Inbox" link (CLAUDE.md rule 21: one thing at a
 * time below 1024 px).
 * Who shows it: InboxPage. What it calls: InboxChatPanel, InboxNotePanel, InboxDecisionPanel (a
 * decision about the reader's post, board E17), InboxFirstReaderRequest and
 * InboxFirstReaderAnswers (S1-E3-24, boards D21c and D21e), TeamMessagePanel (S1-E10-41) and InboxSettingsPanel (board E15).
 */
import { Link } from 'react-router';

import type { AppNotification } from '@/features/notifications/api/notifications';
import { TeamMessagePanel } from '@/features/team-messages/components/TeamMessagePanel';
import { cn } from '@/lib/utils';

import { inboxHref, isPanelInUse, type InboxFilter } from '../lib/inboxItems';
import { useInboxTranslation } from '../registerInboxTranslations';

import { InboxChatPanel } from './InboxChatPanel';
import { InboxDecisionPanel } from './InboxDecisionPanel';
import { InboxFirstReaderAnswers } from './InboxFirstReaderAnswers';
import { InboxFirstReaderRequest } from './InboxFirstReaderRequest';
import { InboxNotePanel } from './InboxNotePanel';
import { InboxSettingsPanel } from './InboxSettingsPanel';

/** What the panel needs. */
export interface InboxPanelProps {
  filter: InboxFilter;
  /** The chat open, by the other person's username, or null. */
  chatHandle: string | null;
  /** The note open, once it is among the notes loaded, or null. */
  note: AppNotification | null;
  /** The first reader's answers open, or null (S1-E3-24). */
  answersId: string | null;
  ownHandle: string | null;
  onOpenNote: (notificationId: string) => void;
  /** True while Inbox settings are open in the panel (board E15, ?panel=settings). */
  isSettingsOpen: boolean;
}

/**
 * A note open in the panel, drawn by the component for its kind.
 *
 * @returns the decision, the message from the team, the request to read a chapter, or the note on a chapter
 */
function NoteInside({ note, ...props }: InboxPanelProps & { note: AppNotification }) {
  if (note.kind === 'moderation_decision') {
    return <InboxDecisionPanel key={note.id} notification={note} onOpen={props.onOpenNote} />;
  }
  if (note.kind === 'team_message') {
    return (
      <TeamMessagePanel
        key={note.id}
        notification={note}
        onOpen={props.onOpenNote}
        afterDeleteTo={inboxHref({ filter: props.filter })}
      />
    );
  }
  if (note.kind === 'first_reader_invited') {
    return <InboxFirstReaderRequest key={note.id} notification={note} onOpen={props.onOpenNote} />;
  }
  return (
    <InboxNotePanel
      key={note.id}
      notification={note}
      ownHandle={props.ownHandle}
      onOpen={props.onOpenNote}
    />
  );
}

/**
 * What sits inside the panel.
 *
 * @returns the settings, the chat, the answers, the note or the line asking to pick one
 */
function PanelInside(props: InboxPanelProps) {
  const { t } = useInboxTranslation();
  // Step 1: Inbox settings cover whatever was open; "Back to chat" goes back to it.
  if (props.isSettingsOpen) {
    const backTo = inboxHref({
      filter: props.filter,
      chat: props.chatHandle,
      note: props.note?.id,
      answers: props.answersId,
    });
    return <InboxSettingsPanel backTo={backTo} />;
  }
  if (props.chatHandle !== null) {
    return (
      <InboxChatPanel
        key={props.chatHandle.toLowerCase()}
        handle={props.chatHandle}
        afterBlockTo={inboxHref({ filter: props.filter })}
      />
    );
  }
  if (props.answersId !== null) {
    return (
      <InboxFirstReaderAnswers
        key={props.answersId}
        answersId={props.answersId}
        notification={props.note}
        onOpen={props.onOpenNote}
      />
    );
  }
  if (props.note !== null) return <NoteInside {...props} note={props.note} />;
  return (
    <div className="flex flex-1 items-center justify-center p-12">
      <p className="m-0 type-body text-ink-muted">{t('panel.pick')}</p>
    </div>
  );
}

/**
 * Renders the panel.
 *
 * @returns the panel, with the Back link on phones while something is open
 */
export function InboxPanel(props: InboxPanelProps) {
  const { t } = useInboxTranslation();
  const isSomethingOpen = isPanelInUse(props);
  return (
    <div className={cn('min-w-0 flex-col gap-4', isSomethingOpen ? 'flex' : 'hidden lg:flex')}>
      {isSomethingOpen && (
        <>
          {/* The list column (and its title) is hidden on phones while something is open, so the
              page keeps its one heading for screen readers there. */}
          <h1 className="sr-only lg:hidden">{t('title')}</h1>
          <Link
            to={inboxHref({ filter: props.filter })}
            className="w-fit text-link underline lg:hidden"
          >
            {t('panel.back')}
          </Link>
        </>
      )}
      <section
        aria-labelledby={isSomethingOpen ? 'inbox-panel-heading' : undefined}
        aria-label={isSomethingOpen ? undefined : t('panel.pick')}
        className="flex min-h-[640px] flex-col overflow-hidden rounded-card border border-border bg-page"
      >
        <PanelInside {...props} />
      </section>
    </div>
  );
}
