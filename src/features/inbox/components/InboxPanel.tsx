/**
 * InboxPanel: the bordered panel beside the Inbox list (NEWLOOK-9a; boards E11 to E13, kit
 * .ixp: the page colour, a 1 px line, 16 px corners). It holds the chat or the note the address
 * names, or a line asking the reader to pick one. On phones and tablets it takes the whole width
 * while something is open, under a "Back to the Inbox" link (CLAUDE.md rule 21: one thing at a
 * time below 1024 px).
 * Who shows it: InboxPage. What it calls: InboxChatPanel, InboxNotePanel and InboxDecisionPanel
 * (a decision about the reader's post, board E17).
 */
import { Link } from 'react-router';

import type { AppNotification } from '@/features/notifications/api/notifications';
import { cn } from '@/lib/utils';

import { inboxHref, type InboxFilter } from '../lib/inboxItems';
import { useInboxTranslation } from '../registerInboxTranslations';

import { InboxChatPanel } from './InboxChatPanel';
import { InboxDecisionPanel } from './InboxDecisionPanel';
import { InboxNotePanel } from './InboxNotePanel';

/** What the panel needs. */
export interface InboxPanelProps {
  filter: InboxFilter;
  /** The chat open, by the other person's username, or null. */
  chatHandle: string | null;
  /** The note open, once it is among the notes loaded, or null. */
  note: AppNotification | null;
  ownHandle: string | null;
  onOpenNote: (notificationId: string) => void;
}

/**
 * What sits inside the panel.
 *
 * @returns the chat, the decision, the note or the line asking to pick one
 */
function PanelInside(props: InboxPanelProps) {
  const { t } = useInboxTranslation();
  if (props.chatHandle !== null) {
    return (
      <InboxChatPanel
        key={props.chatHandle.toLowerCase()}
        handle={props.chatHandle}
        afterBlockTo={inboxHref({ filter: props.filter })}
      />
    );
  }
  if (props.note !== null && props.note.kind === 'moderation_decision') {
    return (
      <InboxDecisionPanel key={props.note.id} notification={props.note} onOpen={props.onOpenNote} />
    );
  }
  if (props.note !== null) {
    return (
      <InboxNotePanel
        key={props.note.id}
        notification={props.note}
        ownHandle={props.ownHandle}
        onOpen={props.onOpenNote}
      />
    );
  }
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
  const isSomethingOpen = props.chatHandle !== null || props.note !== null;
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
