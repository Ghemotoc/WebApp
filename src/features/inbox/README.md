# Inbox

The Inbox at `/inbox`: messages, notes (notifications) and message requests in one list, with the
open chat or note in a panel beside it (bundle NEWLOOK-9a; new-look boards E11-Inbox,
E11-Inbox-Night, E12-InboxNote, E13-InboxChat, E14-InboxNewChat, E15-InboxSettings,
E16-InboxDeleteChat and E17-InboxDecision). The old `/messages`, `/messages/:handle` and
`/notifications` addresses forward here (`ForwardToInbox`).

- `components/`: `InboxHeaderLink` (the quiet Inbox button in the top bar and the phone header,
  one count for chats and notes, board A01), the page, the list column, the filter buttons, the three kinds of row, the panel
  with its chat, note and decision views (`InboxDecisionPanel`, E17), the rules box, the note's
  reply form, New chat (`InboxNewChatDialog`, `InboxNewChatPeople`, E14), Inbox settings
  (`InboxSettingsPanel`, `InboxEmailChoices`, E15), More with Delete chat (`InboxChatMoreMenu`,
  E16) and `ForwardToInbox`.
- `hooks/`: `useInbox` (merges the Messages and Notifications lists), `useRequestAnswer` (Accept
  or Decline from a row), `useNoteReply` (a reply into the chapter's notes) and `useStartChat`
  (New chat's first message).
- `lib/`: `inboxItems` (merging, filters, counts and addresses) and `shortAgo` (the short times).

First readers (S1-E3-24) add a row for a chapter shared before it is published, the request under
Requests and a reader's answers in the panel (`InboxFirstReader…`); their words and rules live in
`src/features/first-readers/`.

Nothing here stores anything new: it reads and acts through the messages, notifications and
comments APIs.
