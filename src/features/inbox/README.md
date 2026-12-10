# Inbox

The Inbox at `/inbox`: messages, notes (notifications) and message requests in one list, with the
open chat or note in a panel beside it (bundle NEWLOOK-9a; new-look boards E11-Inbox,
E11-Inbox-Night, E12-InboxNote and E13-InboxChat).

- `components/`: `InboxHeaderLink` (the quiet Inbox button in the top bar and the phone header,
  one count for chats and notes, board A01), the page, the list column, the filter buttons, the three kinds of row, the panel
  with its chat and note views, the rules box and the note's reply form.
- `hooks/`: `useInbox` (merges the Messages and Notifications lists), `useRequestAnswer` (Accept
  or Decline from a row) and `useNoteReply` (a reply into the chapter's notes).
- `lib/`: `inboxItems` (merging, filters, counts and addresses) and `shortAgo` (the short times).

Nothing here stores anything new: it reads and acts through the messages, notifications and
comments APIs.
