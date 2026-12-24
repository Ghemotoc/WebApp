/**
 * A banned person's data copy, front end (S1-E13-10; GDPR art. 15 and 20). Works signed out: the token
 * from the email is the key.
 *
 * Who calls it: hooks/useAccountCopy.ts. What it calls: banned_copy_link() and open_banned_copy()
 * (supabase/migrations/…_s1_e13_10_banned_account_data_copy.sql), and POST /api/account-copy/picture
 * (server/account-copy-picture.ts) for the chapter pictures.
 */
import { z } from 'zod';

import type { DataExportDocument, ExportedPicture } from '@/features/data-export/api/dataExport';
import type { AppSupabaseClient } from '@/lib/supabase';

import { leftOutItemsSchema, type LeftOutItem } from './leftOutItems';

/** Where a link stands: not opened yet, in its hour, used, or never opened in its days. */
export type AccountCopyState = 'ready' | 'open' | 'used' | 'expired';

/** The shape banned_copy_link() answers. */
const linkSchema = z.discriminatedUnion('outcome', [
  z.object({ outcome: z.literal('gone') }),
  z.object({
    outcome: z.literal('ok'),
    state: z.enum(['ready', 'open', 'used', 'expired']),
    language: z.string(),
    expires_at: z.string(),
    hours: z.number(),
    left_out: leftOutItemsSchema,
  }),
]);

/** What the page shows about a link. */
export interface AccountCopyLink {
  state: AccountCopyState;
  /** The interface language the person used. */
  language: string;
  expiresAt: string;
  /** How many hours the link works after the first press. */
  hours: number;
  leftOut: LeftOutItem[];
}

/** The page couldn't read the link or the copy. */
export class AccountCopyError extends Error {
  constructor() {
    super('The data copy could not be read.');
    this.name = 'AccountCopyError';
  }
}

/**
 * What a link points to. Reading it changes nothing.
 *
 * @param token - the token from the link
 * @returns the link, or null for one that doesn't work
 * Errors: throws AccountCopyError when the database can't be reached.
 */
export async function fetchAccountCopyLink(
  client: AppSupabaseClient,
  token: string,
): Promise<AccountCopyLink | null> {
  const { data, error } = await client.rpc('banned_copy_link', { token });
  const parsed = linkSchema.safeParse(data);
  if (error !== null || !parsed.success) throw new AccountCopyError();
  if (parsed.data.outcome === 'gone') return null;
  const { state, language, hours } = parsed.data;
  return {
    state,
    language,
    hours,
    expiresAt: parsed.data.expires_at,
    leftOut: parsed.data.left_out,
  };
}

/** The shape open_banned_copy() answers; the document is Download my data's own file. */
const openedSchema = z.discriminatedUnion('outcome', [
  z.object({ outcome: z.enum(['gone', 'used', 'expired']) }),
  z.object({
    outcome: z.literal('ok'),
    open_until: z.string(),
    document: z.custom<DataExportDocument>((value) => typeof value === 'object' && value !== null),
  }),
]);

/** What pressing the button gives: the data file and until when, or why not. */
export type OpenedAccountCopy =
  | { outcome: 'ok'; openUntil: string; document: DataExportDocument }
  | { outcome: 'gone' | 'used' | 'expired' };

/**
 * Opens the copy: the first press starts the link's hour.
 *
 * @returns the data file, or why the link no longer opens
 * Errors: throws AccountCopyError when the database can't be reached.
 */
export async function openAccountCopy(
  client: AppSupabaseClient,
  token: string,
): Promise<OpenedAccountCopy> {
  const { data, error } = await client.rpc('open_banned_copy', { token });
  const parsed = openedSchema.safeParse(data);
  if (error !== null || !parsed.success) throw new AccountCopyError();
  if (parsed.data.outcome !== 'ok') return { outcome: parsed.data.outcome };
  return {
    outcome: 'ok',
    openUntil: parsed.data.open_until,
    document: parsed.data.document,
  };
}

/** The shape POST /api/account-copy/picture answers. */
const pictureAddressSchema = z.object({ address: z.string().url() });

/**
 * One chapter picture of the opened copy.
 *
 * @returns the file, or null when it can't be read: its Word file then says "Picture: <alt text>", as in
 *   Download my data
 */
export async function downloadCopyPicture(
  token: string,
  picture: ExportedPicture,
): Promise<Blob | null> {
  const answer = await fetch('/api/account-copy/picture', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ token, path: picture.path }),
  }).catch(() => null);
  if (answer === null || !answer.ok) return null;
  const parsed = pictureAddressSchema.safeParse(await answer.json().catch(() => null));
  if (!parsed.success) return null;
  const file = await fetch(parsed.data.address).catch(() => null);
  return file?.ok === true ? file.blob() : null;
}
