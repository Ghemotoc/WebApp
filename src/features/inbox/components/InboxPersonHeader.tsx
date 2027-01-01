/**
 * InboxPersonHeader: the head of a panel about one person, on the box colour, with Profile and
 * Block, and Report on a request (story S1-E3-24, boards D21c and D21e; the chat's own header has
 * More as well).
 *
 * Who shows it: InboxFirstReaderRequest and InboxFirstReaderAnswers. What it calls:
 * ChatBlockDialog.
 */
import { useState, type ReactNode } from 'react';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { ChatBlockDialog } from '@/features/messages/components/ChatBlockDialog';
import { useMessagesTranslation } from '@/features/messages/registerMessagesTranslations';

import { useInboxTranslation } from '../registerInboxTranslations';

/** What the header needs. */
export interface InboxPersonHeaderProps {
  person: { handle: string; displayName: string };
  /** The heading, which also names the panel. */
  heading: string;
  /** A quiet line under it, or null. */
  line: string | null;
  /** The Report button, on a panel with something of theirs to report. */
  report?: ReactNode;
}

/**
 * Renders the header.
 *
 * @returns the person with the two buttons
 */
export function InboxPersonHeader({ person, heading, line, report }: InboxPersonHeaderProps) {
  const { t } = useInboxTranslation();
  const messages = useMessagesTranslation();
  const [isBlockOpen, setIsBlockOpen] = useState(false);
  return (
    <header className="flex min-h-20 flex-wrap items-center gap-3 bg-surface px-6 py-3">
      <PersonAvatar name={person.displayName} handle={person.handle} size="card" />
      <div className="flex min-w-0 flex-1 basis-40 flex-col">
        <h2 id="inbox-panel-heading" className="m-0 type-label wrap-anywhere text-ink-heading">
          {heading}
        </h2>
        {line !== null && <p className="m-0 type-meta">{line}</p>}
      </div>
      {/* One group, so the buttons wrap under the name together. */}
      <div className="flex flex-wrap items-center gap-3">
        <Link
          to={`/u/${encodeURIComponent(person.handle)}`}
          className={buttonClassName({ variant: 'secondary' })}
        >
          {t('panel.profile')}
        </Link>
        {report}
        <Button
          variant="secondary"
          aria-haspopup="dialog"
          aria-label={messages.t('block.open', { name: person.displayName })}
          onClick={() => setIsBlockOpen(true)}
        >
          {messages.t('block.button')}
        </Button>
      </div>
      <ChatBlockDialog
        isOpen={isBlockOpen}
        onClose={() => setIsBlockOpen(false)}
        handle={person.handle}
        name={person.displayName}
        afterBlockTo="/inbox"
      />
    </header>
  );
}
