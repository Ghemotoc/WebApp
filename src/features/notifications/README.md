# Notifications

In-app notifications (S1-E7-01), built by READ-3. Since NEWLOOK-9a they are the Inbox's notes (`src/features/inbox/`, boards E11, E12 and E17); `/notifications` forwards there (`ForwardToInbox`). This folder keeps the API, the words and the email settings.

- `components/NotificationRow.tsx` (`RowStart`, `RowWords`) and `NotificationIcon.tsx`: the start and the words of a note's row, drawn by the Inbox's `InboxNoteRow`. `lib/emphasisedWords.ts`: which words of a row's sentence are bold (who, and the titles), BOOKS-4.
- `lib/notificationText.ts`: what each kind says and where it leads (some kinds have a file of their own beside it, such as `lib/commentsResumedText.ts`, the quiet note when a pause of new comments ends, CALM-8).
- `api/notifications.ts` and the hooks: `my_notifications()`, `my_unread_notification_count()`, `mark_notifications_read()`. The Inbox's count asks every minute and on focus (no Realtime yet).
- `registerNotificationsTranslations.ts`: the `notifications` text namespace, added when the Inbox first renders.
- The database side: `supabase/migrations/…_s1_e7_01_notifications.sql`; tests `154-notifications.test.sql`, `e2e/notifications.spec.ts`.

Notification emails (S1-E7-02), built by READ-4e:

- `components/NotificationEmailsSection.tsx` and `NotificationEmailRow.tsx`: "Notifications" in Settings (board 6.3): Instant, Daily digest or Off per kind; account, safety and legal emails are always sent. The Inbox's settings panel (board E15, `InboxEmailChoices`) offers the same choices.
- `components/UnsubscribePage.tsx`: `/unsubscribe?key=…`, the page behind every optional email's link; one press stops every optional email, signed out.
- `api/emailSettings.ts` and `hooks/useEmailSettings.ts`: `my_notification_email_settings()`, `set_notification_email()`, `unsubscribe_from_emails()`.
- The sending: `server/notification-emails.ts` (`/api/notification-emails`, woken by pg_cron through pg_net, and `/api/unsubscribe`, the one-click header). Texts in `src/locales/*/email.json` under `notificationEmails`, editable by admins as `email:` overrides.
- The database side: `supabase/migrations/…_s1_e7_02_notification_emails.sql`; tests `183-notification-emails.test.sql`, `server/notification-emails.test.ts`, `e2e/notification-emails.spec.ts`.
- Paragraph links (IDEAS-1 part e): a row about a comment on a paragraph opens the chapter at that paragraph's thread (`#paragraph-4`, or `#paragraph-earlier` once the writer changed it), from `comment_place` in `notification_json()` and `src/lib/paragraph-link.ts`.
- Comment links (E11): a row about a comment on the whole chapter, or a reply, opens the chapter at that comment (`#comment-<id>`, from `comment_id` in `notification_json()` and `src/lib/comment-link.ts`); the comments under the chapter scroll to it and focus it (`comments/hooks/useLinkedComment.ts`).
