/**
 * Forum threads and posts: reading a forum's threads and a thread's posts, and starting,
 * replying, editing and deleting (bundle FORUMS-1, part b; story S1-E8-02; board 5.2). Part c
 * adds each post's quotes (S1-E8-03); part d, whether a thread is new to the reader (S1-E8-04).
 * FORUMS-2 adds each post's signature (S1-E8-08) and its author's rank (S1-E8-09). IDEAS-3f adds
 * the reply the thread's starter marked "This answered it" (IDEA-20261102-8). GAPS-9 adds the
 * forum's rules thread and where a locked thread carries on.
 *
 * Who calls it: hooks/useForumThreads.ts. What it calls next: forum_thread_list(),
 * forum_thread(), start_forum_thread(), reply_to_forum_thread(), edit_forum_post(),
 * delete_forum_post() and forum_post_history() in
 * supabase/migrations/…_forums1_b_threads_and_posts.sql. The database never answers a user ID;
 * this file turns its JSON into the app's shapes, and its refusals into ForumWriteError.
 */
import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

import { rankFrom, type WriterRank } from '../lib/writerRanks';

import { signatureFrom, type ForumSignature } from './forumSignatures';

/** A person as the forums show them; null for a deleted account. */
export type ForumPerson = { handle: string; displayName: string; isStaff: boolean } | null;

/** What a reader sees in a post's place (forum_post_state_for_caller()). */
export type ForumPostState = 'live' | 'hidden' | 'removed' | 'deleted';

/**
 * What a quote shows (forum_quote_json()): the quoted post's words, a marker when its author
 * deleted it or staff removed it, or "unavailable" when this reader can't read it (S1-E8-03).
 */
export type ForumQuoteState = 'live' | 'deleted' | 'removed' | 'unavailable';

/** One quoted post inside a reply, drawn from the quoted post as it is now (S1-E8-03). */
export interface ForumQuote {
  /** The quoted post's number, for the link back to it. */
  number: number;
  /** Null for a deleted account, and when the quote is unavailable. */
  author: ForumPerson;
  state: ForumQuoteState;
  /** The words, only when live. */
  body: string | null;
  /**
   * Where the quoted post is now (GAPS-10): a space's moderator may have moved it to another
   * thread. Both are null when the quote is unavailable; the link then stays in this thread.
   */
  threadNumber: number | null;
  forumSlug: string | null;
}

/**
 * The vote chip under a post (GAPS-16c): the number of upvotes, the reader's own vote and whether
 * they may vote. There is never a downvote count (Q22: downvotes are private).
 */
export interface ForumPostVotes {
  up: number;
  mine: 'up' | 'down' | null;
  canVote: boolean;
}

/** One post in a thread. */
export interface ForumPost {
  id: string;
  /** Its place in the thread: #1, #2… (never reused). */
  number: number;
  author: ForumPerson;
  isStarter: boolean;
  isMine: boolean;
  createdAt: string;
  /** When its author last changed it; null when never. */
  editedAt: string | null;
  state: ForumPostState;
  /** The words, only for live and hidden posts. */
  body: string | null;
  /** The posts it quotes, in thread order (S1-E8-03). */
  quotes: ForumQuote[];
  canEdit: boolean;
  canDelete: boolean;
  /** Moderators only: the post has earlier versions to read. */
  hasHistory: boolean;
  /** Its author's forum signature (S1-E8-08), or null when they have none. */
  signature: ForumSignature | null;
  /** Its author's writer rank (S1-E8-09), or null before their first published chapter. */
  authorRank: WriterRank | null;
  /** The thread's starter marked this reply "This answered it" (IDEAS-3f). */
  isAnswer: boolean;
  /** The reader is the thread's starter and may mark this reply, or take the mark away. */
  canMarkAnswer: boolean;
  /** Who hid a hidden post (GAPS-10): the space's moderators or our team; null when not hidden. */
  hiddenBy: 'space' | 'team' | null;
  /** A space's moderator moved this reply here from another thread (GAPS-10). */
  wasMoved: boolean;
  /** The reader may hide, show again or move this reply in its space (GAPS-10). */
  canSpaceModerate: boolean;
  /** The vote chip (GAPS-16c); null for a deleted or removed post. */
  votes: ForumPostVotes | null;
}

/** The space a thread lives in (FORUMS-2a, S1-E8-06): its address and name. */
export interface ForumThreadSpace {
  slug: string;
  name: string;
}

/** A thread's heading and side panel. */
export interface ForumThreadHeader {
  id: string;
  number: number;
  title: string;
  forumSlug: string;
  author: ForumPerson;
  isMine: boolean;
  /** The reader follows it and hears about new replies (GAPS-16a); false when signed out. */
  isFollowing: boolean;
  state: 'live' | 'hidden';
  createdAt: string;
  replyCount: number;
  writerCount: number;
  lastPostAt: string;
  /** How many times the thread was opened (GAPS-16d): a total only, never who. */
  viewCount: number;
  /** A class assignment's due moment (ISO), or null (MUST-1d; a moment since CALM-7d). */
  dueAt: string | null;
  /** The first post new to the reader when the page loaded (board F05), or null. */
  firstUnreadPost: number | null;
  /** Pinned to the top of its forum by a moderator (S1-E8-05). */
  isSticky: boolean;
  /** Null while open; when and why the moderation team locked it (S1-E8-05). */
  lock: ForumThreadLock | null;
  /** Signed in, allowed to write, and the thread is open. */
  canReply: boolean;
  /** Moderation staff: shows Make sticky, Lock and Unlock (the server checks again). */
  canModerate: boolean;
  /** The space whose forum holds the thread, or null for a thread in the main forums. */
  space: ForumThreadSpace | null;
  /** The reply that answered it, linked at the top (IDEAS-3f); null when none is marked. */
  answer: ForumThreadAnswer | null;
  /** This thread holds its forum's rules (GAPS-9). */
  isRules: boolean;
  /** The forum's rules thread, for the strip above this one; null when none, or this is it. */
  rules: ForumThreadPointer | null;
}

/**
 * Another thread as this one links to it (GAPS-9): the forum's rules thread, or where a locked
 * thread carries on. The server leaves it out when the reader may not open that thread.
 */
export interface ForumThreadPointer {
  number: number;
  title: string;
  forumSlug: string;
  /** A short plain line of its first post; null when the reader can't read that post. */
  summary: string | null;
  isLocked: boolean;
}

/** The reply a thread's starter marked as the answer: its number and who wrote it. */
export interface ForumThreadAnswer {
  number: number;
  author: ForumPerson;
}

/** Why a thread is locked; never who locked it (the page says "the moderation team"). */
export interface ForumThreadLock {
  lockedAt: string;
  reason: string;
  /** Where the conversation carries on (GAPS-9); null when nowhere the reader can open. */
  next: ForumThreadPointer | null;
}

/** One read of a thread: the heading, some posts in order, and whether more come after. */
export interface ForumThreadPage {
  thread: ForumThreadHeader;
  posts: ForumPost[];
  hasMore: boolean;
  /**
   * A visitor who isn't logged in read the opening post and 2 replies, and the thread has more
   * that only members get (GROWTH-4).
   */
  moreForMembers: boolean;
}

/** One thread in a forum's list. */
export interface ForumThreadSummary {
  number: number;
  title: string;
  author: ForumPerson;
  createdAt: string;
  replyCount: number;
  lastPostAt: string;
  /** When it last moved up the list; "Show more threads" carries on from here (S1-E8-05). */
  bumpedAt: string;
  lastPoster: ForumPerson;
  /** Whether it has posts new to the reader (S1-E8-04); null for a visitor. */
  isUnread: boolean | null;
  /** The first post new to the reader, where the list opens it; null when none is. */
  firstUnreadPost: number | null;
  /** How many posts are new to the reader (board F03's "3 new"); 0 when none, null for a visitor. */
  newCount: number | null;
  /** Pinned to the top of its forum (S1-E8-05). */
  isSticky: boolean;
  /** Locked: readable, no replies (S1-E8-05). */
  isLocked: boolean;
  /** Its starter marked a reply that answered it (IDEAS-3f, criterion 1). */
  isAnswered: boolean;
}

/** One read of a forum's list. */
export interface ForumThreadListPage {
  threads: ForumThreadSummary[];
  hasMore: boolean;
  /** How many threads the reader may open in the forum, pinned ones included (board F03). */
  total: number;
}

/** The orders a forum's threads come in (boards F03 and F08, BOOKS-7). */
export const threadSorts = ['latest', 'newest', 'replies'] as const;

/** One of threadSorts. */
export type ThreadSort = (typeof threadSorts)[number];

/** One earlier version of an edited post (moderators only). */
export interface ForumPostVersion {
  body: string;
  /** The thread's title before an edit of post #1 changed it; null otherwise. */
  title: string | null;
  writtenAt: string;
}

/** A JSON object as the database sends it. */
type JsonObject = Record<string, Json | undefined>;

/**
 * Reads a JSON value as an object.
 *
 * @param value - any JSON value
 * @returns the object, or an empty one for anything else
 */
function objectOf(value: Json | undefined): JsonObject {
  if (value === null || value === undefined || typeof value !== 'object' || Array.isArray(value))
    return {};
  return value;
}

/**
 * Reads a JSON value as a list of objects.
 *
 * @param value - any JSON value
 * @returns the objects, or an empty list
 */
function listOf(value: Json | undefined): JsonObject[] {
  return Array.isArray(value) ? value.map(objectOf) : [];
}

/**
 * Reads an optional text field.
 *
 * @param value - a JSON value
 * @returns the text, or null when it is missing or null
 */
function textOrNull(value: Json | undefined): string | null {
  return typeof value === 'string' ? value : null;
}

/**
 * Reads a person.
 *
 * @param value - forum_person_json()'s answer
 * @returns the person, or null for a deleted account
 */
export function personFrom(value: Json | undefined): ForumPerson {
  const person = objectOf(value);
  if (typeof person['handle'] !== 'string') return null;
  return {
    handle: person['handle'],
    displayName: String(person['display_name'] ?? person['handle']),
    isStaff: person['is_staff'] === true,
  };
}

/** The quote states the database sends; anything else reads as unavailable. */
const quoteStates: ForumQuoteState[] = ['live', 'deleted', 'removed', 'unavailable'];

/**
 * Reads one quote.
 *
 * @param row - forum_quote_json()'s answer
 * @returns the quote
 */
export function quoteFrom(row: JsonObject): ForumQuote {
  const state = quoteStates.find((known) => known === row['state']) ?? 'unavailable';
  return {
    number: Number(row['number']),
    author: personFrom(row['author']),
    state,
    body: state === 'live' ? textOrNull(row['body']) : null,
    threadNumber: typeof row['thread_number'] === 'number' ? row['thread_number'] : null,
    forumSlug: textOrNull(row['forum_slug']),
  };
}

/**
 * Reads who hid a post.
 *
 * @param value - forum_post_json()'s "hidden_by"
 * @returns 'space', 'team' or null
 */
function hiddenByFrom(value: Json | undefined): 'space' | 'team' | null {
  return value === 'space' || value === 'team' ? value : null;
}

/**
 * Reads a post's vote chip.
 *
 * @param value - forum_post_json()'s "votes": {up, mine, can_vote}, or null
 * @returns the chip, or null when the post shows none
 */
function votesFrom(value: Json | undefined): ForumPostVotes | null {
  const votes = objectOf(value);
  if (typeof votes['up'] !== 'number') return null;
  const mine = votes['mine'] === 'up' || votes['mine'] === 'down' ? votes['mine'] : null;
  return { up: votes['up'], mine, canVote: votes['can_vote'] === true };
}

/**
 * Reads one post.
 *
 * @param row - forum_post_json()'s answer
 * @returns the post
 */
export function postFrom(row: JsonObject): ForumPost {
  return {
    id: String(row['id']),
    number: Number(row['number']),
    author: personFrom(row['author']),
    isStarter: row['is_starter'] === true,
    isMine: row['is_mine'] === true,
    createdAt: String(row['created_at']),
    editedAt: textOrNull(row['edited_at']),
    state: String(row['state']) as ForumPostState,
    body: textOrNull(row['body']),
    quotes: listOf(row['quotes']).map(quoteFrom),
    canEdit: row['can_edit'] === true,
    canDelete: row['can_delete'] === true,
    hasHistory: row['has_history'] === true,
    signature: signatureFrom(row['signature']),
    authorRank: rankFrom(row['author_rank']),
    isAnswer: row['is_answer'] === true,
    canMarkAnswer: row['can_mark_answer'] === true,
    hiddenBy: hiddenByFrom(row['hidden_by']),
    wasMoved: row['was_moved'] === true,
    canSpaceModerate: row['can_space_moderate'] === true,
    votes: votesFrom(row['votes']),
  };
}

/**
 * Reads the space a thread lives in (FORUMS-2a): forum_thread_header_json() gives {slug, name}
 * for a thread in a space's forum and null otherwise.
 *
 * @param value - the header's "space" field
 * @returns the space, or null
 */
function spaceOfThread(value: Json | undefined): ForumThreadSpace | null {
  const space = objectOf(value);
  if (typeof space['slug'] !== 'string' || typeof space['name'] !== 'string') return null;
  return { slug: space['slug'], name: space['name'] };
}

/**
 * Reads a thread's heading.
 *
 * @param row - forum_thread_header_json()'s answer
 * @returns the heading
 */
function headerFrom(row: JsonObject): ForumThreadHeader {
  return {
    id: String(row['id']),
    number: Number(row['number']),
    title: String(row['title']),
    forumSlug: String(row['forum_slug']),
    author: personFrom(row['author']),
    isMine: row['is_mine'] === true,
    isFollowing: row['is_following'] === true,
    state: row['state'] === 'hidden' ? 'hidden' : 'live',
    createdAt: String(row['created_at']),
    replyCount: Number(row['reply_count']),
    writerCount: Number(row['writer_count']),
    lastPostAt: String(row['last_post_at']),
    viewCount: Number(row['view_count'] ?? 0),
    dueAt: typeof row['due_at'] === 'string' ? row['due_at'] : null,
    firstUnreadPost: typeof row['first_unread_post'] === 'number' ? row['first_unread_post'] : null,
    isSticky: row['is_sticky'] === true,
    lock: lockFrom(row['lock']),
    canReply: row['can_reply'] === true,
    canModerate: row['can_moderate'] === true,
    space: spaceOfThread(row['space']),
    answer: answerFrom(row['answer']),
    isRules: row['is_rules'] === true,
    rules: pointerFrom(row['rules']),
  };
}

/**
 * Reads a link to another thread (GAPS-9).
 *
 * @param value - forum_thread_pointer_json()'s answer: null when there is none to show
 * @returns the pointer, or null
 */
function pointerFrom(value: Json | undefined): ForumThreadPointer | null {
  const pointer = objectOf(value);
  if (typeof pointer['number'] !== 'number' || typeof pointer['title'] !== 'string') return null;
  return {
    number: pointer['number'],
    title: pointer['title'],
    forumSlug: String(pointer['forum_slug']),
    summary: textOrNull(pointer['summary']),
    isLocked: pointer['is_locked'] === true,
  };
}

/**
 * Reads the thread's marked answer (IDEAS-3f).
 *
 * @param value - the header's "answer" field: {number, author}, or null when none is marked
 * @returns the answer, or null
 */
function answerFrom(value: Json | undefined): ForumThreadAnswer | null {
  const answer = objectOf(value);
  if (typeof answer['number'] !== 'number') return null;
  return { number: answer['number'], author: personFrom(answer['author']) };
}

/**
 * Reads a thread's lock.
 *
 * @param value - the header's "lock" field: null while open
 * @returns the lock, or null when the thread is open
 */
function lockFrom(value: Json | undefined): ForumThreadLock | null {
  const lock = objectOf(value);
  if (typeof lock['locked_at'] !== 'string') return null;
  return {
    lockedAt: lock['locked_at'],
    reason: String(lock['reason'] ?? ''),
    next: pointerFrom(lock['next']),
  };
}

/**
 * Reads one thread of a forum's list.
 *
 * @param row - forum_thread_summary_json()'s answer
 * @returns the thread
 */
function summaryFrom(row: JsonObject): ForumThreadSummary {
  return {
    number: Number(row['number']),
    title: String(row['title']),
    author: personFrom(row['author']),
    createdAt: String(row['created_at']),
    replyCount: Number(row['reply_count']),
    lastPostAt: String(row['last_post_at']),
    bumpedAt: String(row['bumped_at'] ?? row['last_post_at']),
    lastPoster: personFrom(row['last_poster']),
    isUnread: typeof row['is_unread'] === 'boolean' ? row['is_unread'] : null,
    firstUnreadPost: typeof row['first_unread_post'] === 'number' ? row['first_unread_post'] : null,
    newCount: typeof row['new_count'] === 'number' ? row['new_count'] : null,
    isSticky: row['is_sticky'] === true,
    isLocked: row['is_locked'] === true,
    isAnswered: row['is_answered'] === true,
  };
}

/**
 * Reads one page of a forum's threads: pinned ones first on the first page, then the others in
 * the order the reader picked.
 *
 * @param client - the Supabase client
 * @param forumSlug - the forum's address
 * @param sort - latest activity, newest or most replies first
 * @param skip - how many threads that aren't pinned are already shown
 * @returns the page, or null for no such forum
 * @throws Error when the database can't be reached
 */
export async function fetchThreadList(
  client: AppSupabaseClient,
  forumSlug: string,
  sort: ThreadSort,
  skip: number,
): Promise<ForumThreadListPage | null> {
  const { data, error } = await client.rpc('forum_thread_list', {
    forum_slug: forumSlug,
    sort,
    skip,
  });
  if (error) throw new Error(`Could not load the threads: ${error.message}`);
  if (data === null) return null;
  const page = objectOf(data);
  return {
    threads: listOf(page['threads']).map(summaryFrom),
    hasMore: page['has_more'] === true,
    total: typeof page['total'] === 'number' ? page['total'] : 0,
  };
}

/** Which posts of a thread to read. */
export interface ThreadReadRange {
  /** 0 for the first posts; the last shown post's number for the next ones. */
  afterPost: number;
  /** A permalink's post number: the read reaches at least that far. */
  upToPost: number | null;
}

/**
 * Reads a thread with some of its posts.
 *
 * @param client - the Supabase client
 * @param threadNumber - the number in the thread's address
 * @param range - which posts
 * @returns the page, or null when the reader may not open the thread
 * @throws Error when the database can't be reached
 */
export async function fetchThread(
  client: AppSupabaseClient,
  threadNumber: number,
  range: ThreadReadRange,
): Promise<ForumThreadPage | null> {
  const upTo = range.upToPost === null ? {} : { up_to_post: range.upToPost };
  const { data, error } = await client.rpc('forum_thread', {
    thread_number: threadNumber,
    after_post: range.afterPost,
    ...upTo,
  });
  if (error) throw new Error(`Could not load the thread: ${error.message}`);
  if (data === null) return null;
  const page = objectOf(data);
  return {
    thread: headerFrom(objectOf(page['thread'])),
    posts: listOf(page['posts']).map(postFrom),
    hasMore: page['has_more'] === true,
    moreForMembers: page['more_for_members'] === true,
  };
}
