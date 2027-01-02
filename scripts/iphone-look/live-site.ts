/**
 * Asks the live site as any visitor does, for the pictures of the iPhone app.
 *
 * Who calls it: server.ts.
 * What it calls next: the website's own files, where every browser finds the database's address and
 * its public key; then the database, with that public key. It only reads.
 */
import { brand } from '../../src/config/brand.ts';
import type { AskLiveSite, Json } from './answers.ts';

/** Where the database is, and the public key that every browser gets. */
export interface PublicDatabase {
  address: string;
  publicKey: string;
}

/** The scripts that the website's first page names. */
export function scriptsOf(page: string): string[] {
  return [...new Set(page.match(/\/assets\/[\w.-]+\.js/g) ?? [])];
}

/** The address and the public key in a script, or null when this script has only one or none of them. */
export function databaseIn(script: string): PublicDatabase | null {
  const address = /https:\/\/[a-z]{20}\.supabase\.co/.exec(script)?.[0];
  const publicKey = /sb_publishable_[\w-]+/.exec(script)?.[0];
  return address && publicKey ? { address, publicKey } : null;
}

/** The text at an address. It fails when the site doesn't give it. */
async function textAt(address: string): Promise<string> {
  const answer = await fetch(address, { signal: AbortSignal.timeout(30_000) });
  if (!answer.ok)
    throw new Error(`The website answered ${String(answer.status)} for one of its own files.`);
  return answer.text();
}

/** Finds the database in the live website's files. It fails when no file names it any more. */
export async function findPublicDatabase(website = brand.siteUrl): Promise<PublicDatabase> {
  for (const script of scriptsOf(await textAt(`${website}/`))) {
    const database = databaseIn(await textAt(`${website}${script}`));
    if (database) return database;
  }
  throw new Error(
    "The website's files no longer name the database. Look at how the website reads it now.",
  );
}

/** A way to ask that database. Each question fails with its name and the number of the problem only. */
export function askerOf({ address, publicKey }: PublicDatabase): AskLiveSite {
  return async (question, input) => {
    const answer = await fetch(`${address}/rest/v1/rpc/${question}`, {
      method: 'POST',
      headers: { apikey: publicKey, 'content-type': 'application/json' },
      body: JSON.stringify(input),
      signal: AbortSignal.timeout(30_000),
    });
    if (!answer.ok) throw new Error(`${question} answered ${String(answer.status)}`);
    return (await answer.json()) as Json;
  };
}
