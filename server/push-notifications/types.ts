/**
 * The shapes the phone notification sender works with (story S1-E16-42a).
 * Who uses it: server/push-notifications.ts, apns.ts and fcm.ts. What it calls: nothing.
 */

/** One phone of a recipient, as push_worker_claim() answers it. */
export interface Phone {
  id: string;
  address: string;
  platform: 'ios' | 'android';
}

/** One message to one recipient, as push_worker_claim() answers it. No user ID or username of theirs. */
export interface PhoneMessage {
  outbox_ids: string[];
  language: string;
  kind: 'new_chapter' | 'story_completed' | 'several';
  notification_id: string;
  /** The writer's pen name or username; null when several came together. */
  writer_name: string | null;
  /** The latest moment the phone may still get it (ISO time). */
  expires_at: string;
  phones: Phone[];
}

/** What is sent to a phone: the short text, the kind and the notification's ID (Vera, part 2). */
export interface PhonePayload {
  text: string;
  kind: PhoneMessage['kind'];
  notificationId: string;
  /** Apple and Google drop the message after this moment, so nothing arrives in quiet hours. */
  expiresAt: string;
}

/** 'dead': Apple or Google no longer knows the address, so it is deleted after this one try. */
export type SendOutcome = 'sent' | 'dead' | 'failed';

/** Sends one payload to one address. It never throws and never logs (CLAUDE.md rule 12). */
export type SendToPhone = (address: string, payload: PhonePayload) => Promise<SendOutcome>;
