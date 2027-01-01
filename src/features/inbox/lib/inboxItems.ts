/**
 * The Inbox's rows: today's chats, message requests and notifications in one list, newest first,
 * and how many each filter holds (bundle NEWLOOK-9a; boards E11 to E13 of the new look).
 *
 * Nothing new is stored: a message row is a chat from my_conversations(), a request row is a
 * chat still waiting for the reader's answer, and a note row is a notification from
 * my_notifications(). This file only merges and counts them, so it is plain functions that the
 * tests can check without a browser.
 * Who calls it: hooks/useInbox.ts. What it calls: nothing.
 */
import type { ConversationSummary } from '@/features/messages/api/messages';
import type { AppNotification } from '@/features/notifications/api/notifications';
import { shareParameter } from '@/lib/storyLinks';

/** The four filter buttons over the list (board E11): Everything first. */
export const inboxFilters = ['everything', 'messages', 'notes', 'requests'] as const;

/** One of the four filters. */
export type InboxFilter = (typeof inboxFilters)[number];

/** A chat with someone the reader already talks to, or one the reader started. */
export interface InboxMessageItem {
  kind: 'message';
  key: string;
  at: string;
  isUnread: boolean;
  chat: ConversationSummary;
}

/** A first message from someone who isn't followed yet, waiting for Accept, Decline or Block. */
export interface InboxRequestItem {
  kind: 'request';
  key: string;
  at: string;
  isUnread: boolean;
  chat: ConversationSummary;
}

/** A notification: a new chapter, a note on a chapter, a follower, a decision and so on. */
export interface InboxNoteItem {
  kind: 'note';
  key: string;
  at: string;
  isUnread: boolean;
  notification: AppNotification;
}

/** One row of the Inbox. */
export type InboxItem = InboxMessageItem | InboxRequestItem | InboxNoteItem;

/** How many rows each filter holds, for the numbers on the buttons ("Everything 9"). */
export type InboxCounts = Record<InboxFilter, number>;

/**
 * Turns a chat into its row: a request while it waits for the reader's answer, a message
 * otherwise.
 *
 * @param chat - one chat from the chats list
 * @returns the row
 */
function itemFromChat(chat: ConversationSummary): InboxMessageItem | InboxRequestItem {
  const shared = {
    key: `chat:${chat.otherHandle.toLowerCase()}`,
    at: chat.lastMessageAt,
    isUnread: chat.hasUnread,
    chat,
  };
  return chat.isRequestToMe ? { kind: 'request', ...shared } : { kind: 'message', ...shared };
}

/**
 * Turns a notification into its row.
 *
 * @param notification - one notification from the list
 * @returns the row
 */
function itemFromNotification(notification: AppNotification): InboxNoteItem {
  return {
    kind: 'note',
    key: `note:${notification.id}`,
    at: notification.at,
    isUnread: !notification.isRead,
    notification,
  };
}

/**
 * Every row, newest first (board E11: "oldest at the bottom").
 *
 * @param chats - the reader's chats and requests
 * @param notifications - the notifications loaded so far
 * @returns the merged rows
 */
export function inboxItemsFrom(
  chats: ConversationSummary[],
  notifications: AppNotification[],
): InboxItem[] {
  const items: InboxItem[] = [
    ...chats.map(itemFromChat),
    ...notifications.map(itemFromNotification),
  ];
  // ISO times sort as text, so the newest comes first without parsing them.
  return items.sort((first, second) => second.at.localeCompare(first.at));
}

/**
 * True for a request to read a chapter before it is published that still waits for Read or No
 * thanks (S1-E3-24, board D21c): it is a notification, but it belongs under Requests.
 *
 * @param item - one row
 * @returns true while the reader has not answered it
 */
function isReadingRequest(item: InboxItem): boolean {
  return item.kind === 'note' && item.notification.firstReader?.isAsked === true;
}

/**
 * The filter a row belongs to, besides Everything.
 *
 * @param item - one row
 * @returns messages, notes or requests
 */
function filterOf(item: InboxItem): Exclude<InboxFilter, 'everything'> {
  if (item.kind === 'message') return 'messages';
  if (item.kind === 'request' || isReadingRequest(item)) return 'requests';
  return 'notes';
}

/**
 * The rows a filter shows.
 *
 * @param items - every row
 * @param filter - the filter button pressed
 * @returns the rows to show, in the same order
 */
export function itemsForFilter(items: InboxItem[], filter: InboxFilter): InboxItem[] {
  if (filter === 'everything') return items;
  return items.filter((item) => filterOf(item) === filter);
}

/**
 * The numbers on the four buttons. Notes count every notification the reader has, not only the
 * page loaded so far, so the number matches the total the database gives; a request to read a
 * chapter counts under Requests instead.
 *
 * @param items - every row loaded
 * @param notesTotal - every notification the reader has, from the first page's counts
 * @returns the four numbers
 */
export function inboxCounts(items: InboxItem[], notesTotal: number): InboxCounts {
  const messages = itemsForFilter(items, 'messages').length;
  const requests = itemsForFilter(items, 'requests').length;
  const notes = Math.max(0, notesTotal - items.filter(isReadingRequest).length);
  return { everything: messages + requests + notes, messages, notes, requests };
}

/**
 * Reads the filter from the address (?show=messages); anything else means Everything.
 *
 * @param value - the show parameter, or null
 * @returns the filter
 */
export function filterFromAddress(value: string | null): InboxFilter {
  return inboxFilters.find((filter) => filter === value) ?? 'everything';
}

/**
 * What the Inbox address can carry: the filter, one chat or one note open in the panel, Inbox
 * settings in the panel (board E15, ?panel=settings) and the New chat dialog (board E14,
 * ?dialog=new-chat).
 */
export interface InboxPlace {
  filter: InboxFilter;
  chat?: string | null;
  note?: string | null;
  /** One first reader's answers open in the panel (S1-E3-24, board D21e). */
  answers?: string | null;
  panel?: 'settings' | null;
  dialog?: 'new-chat' | null;
  /** A story path being sent into a chat (GAPS-7a), kept while a chat is picked. */
  share?: string | null;
}

/**
 * The address of an Inbox view: /inbox, /inbox?show=notes, /inbox?show=messages&chat=bookfox.
 *
 * @param place - the filter and what is open
 * @returns the path and query
 */
export function inboxHref(place: InboxPlace): string {
  const query = new URLSearchParams();
  if (place.filter !== 'everything') query.set('show', place.filter);
  if (place.chat) query.set('chat', place.chat);
  if (place.note) query.set('note', place.note);
  if (place.answers) query.set('answers', place.answers);
  if (place.panel) query.set('panel', place.panel);
  if (place.dialog) query.set('dialog', place.dialog);
  if (place.share) query.set(shareParameter, place.share);
  const text = query.toString();
  return text === '' ? '/inbox' : `/inbox?${text}`;
}

/**
 * True when a note opens in the panel beside the list: a note on a chapter, which the reader can
 * answer there (board E12), and a decision about the reader's post, with its reasons and the way
 * to ask for another look (board E17), and a request to read a chapter before it is published
 * (S1-E3-24, board D21c). Other notes (a new chapter, a follower) open their own page straight
 * away.
 *
 * @param notification - the note
 * @returns true for a note on a chapter that is still up, a decision or a request to read
 */
export function opensInPanel(notification: AppNotification): boolean {
  if (notification.kind === 'moderation_decision') return true;
  // A message from the team shows its words only there (S1-E10-41).
  if (notification.kind === 'team_message') return true;
  if (notification.firstReader?.isAsked === true) return true;
  const isNote =
    notification.kind === 'comment_on_chapter' || notification.kind === 'comment_reply';
  return (
    isNote &&
    notification.commentId !== null &&
    notification.story !== null &&
    notification.chapter !== null
  );
}

/** What decides whether the panel holds something. */
interface PanelContent {
  isSettingsOpen: boolean;
  chatHandle: string | null;
  note: AppNotification | null;
  answersId: string | null;
}

/**
 * True while the panel beside the list holds something: on phones it then takes the whole width.
 *
 * @param content - what the address names, with the note once it is loaded
 * @returns true for settings, a chat, a note or a first reader's answers
 */
export function isPanelInUse(content: PanelContent): boolean {
  if (content.isSettingsOpen) return true;
  return content.chatHandle !== null || content.note !== null || content.answersId !== null;
}
