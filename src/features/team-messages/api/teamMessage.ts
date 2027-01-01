/**
 * A member's own message from the team (story S1-E10-41): reading it and deleting it.
 *
 * Who calls it: hooks/useTeamMessage.ts. What it calls next: my_team_message() and
 * delete_my_team_message() (…_s1_e10_41_team_message.sql), which answer the member it was sent to
 * and nobody else.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

/** One message: its words and when it was sent. */
export interface TeamMessage {
  words: string;
  /** An ISO time. */
  sentAt: string;
}

/** What my_team_message() answers; null when the message is gone. */
const answerSchema = z.object({ words: z.string(), sent_at: z.string() }).nullable();

/**
 * Reads the message that a notification is about.
 *
 * @param client - the shared Supabase client
 * @param notificationId - the member's own team_message notification
 * @returns the message, or null when it was deleted
 * Errors: throws an error without the message's words when the database can't be reached.
 */
export async function fetchTeamMessage(
  client: AppSupabaseClient,
  notificationId: string,
): Promise<TeamMessage | null> {
  const { data, error } = await client.rpc('my_team_message', {
    target_notification_id: notificationId,
  });
  if (error !== null) throw new Error(`The team message couldn't be read: ${error.code}`);
  const answer = answerSchema.safeParse(data);
  // The parser's own error could hold the words, so it never leaves this function (PRIVACY).
  if (!answer.success) throw new Error('The team message has an unknown shape.');
  return answer.data === null ? null : { words: answer.data.words, sentAt: answer.data.sent_at };
}

/**
 * Deletes the message and its notification for good.
 *
 * @param client - the shared Supabase client
 * @param notificationId - the member's own team_message notification
 * Errors: throws when the database refuses or can't be reached.
 */
export async function deleteTeamMessage(
  client: AppSupabaseClient,
  notificationId: string,
): Promise<void> {
  const { error } = await client.rpc('delete_my_team_message', {
    target_notification_id: notificationId,
  });
  if (error !== null) throw new Error(`The team message couldn't be deleted: ${error.code}`);
}
