# Messages from the team

One kind message from the team to a member, on a safeguarding case that ends with "No action"
(story S1-E10-41). It is no decision, warning or strike.

- `api/teamMessage.ts`: reads and deletes the member's own message (`my_team_message()` and
  `delete_my_team_message()`).
- `hooks/useTeamMessage.ts`: the message open in the Inbox, and deleting it.
- `components/TeamMessagePanel.tsx`: the message beside the Inbox list.
- `lib/readyMessage.ts`: the ready words that staff can add to the form, in the member's language
  and with the numbers of their country. `DecisionForm` in `src/features/moderation/` shows them.

The words live in one table, `case_messages`, for 90 days (PRIVACY, 1 January 2027;
`docs/retention.md`). They never go into a log, a notification, an email or an error report.
