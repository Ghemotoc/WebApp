/**
 * SharedLinkNotice: the notice while a story link is being sent into a chat (bundle GAPS-7, part
 * a; board 3.6 Share, "Send in Messages"). It shows the link, says what to do next (pick a chat,
 * or press Send once one is open) and offers "Don't send", which drops the link. Nothing is sent
 * until the reader presses Send in a chat.
 * NEWLOOK-9a moved it out of the old Messages page into the Inbox, above the list and the panel
 * (the boards don't draw it: docs/board-fixes.md).
 * Who shows it: InboxPage. What it calls: useSharedLink.
 */
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';

import { useSharedLink } from '../hooks/useSharedLink';
import { useMessagesTranslation } from '../registerMessagesTranslations';

/**
 * Renders the notice.
 *
 * @param props.hasOpenChat - true once a chat is open, when the link sits in the message box
 * @returns the notice, or nothing when no link is being shared
 */
export function SharedLinkNotice({ hasOpenChat }: { hasOpenChat: boolean }) {
  const { t } = useMessagesTranslation();
  const shared = useSharedLink();
  if (shared.link === null) return null;
  return (
    <Notice tone="info">
      <span className="flex flex-col gap-2">
        <span>{t(hasOpenChat ? 'share.ready' : 'share.pick')}</span>
        <span className="font-semibold [overflow-wrap:anywhere]">{shared.link}</span>
        <Button variant="secondary" className="w-fit" onClick={shared.clear}>
          {t('share.cancel')}
        </Button>
      </span>
    </Notice>
  );
}
