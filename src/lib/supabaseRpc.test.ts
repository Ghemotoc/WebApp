/**
 * Checks the short type for database function calls (src/lib/supabaseRpc.ts).
 * The type check (`npm run typecheck`) is what proves these; Vitest only runs the file.
 */
import { describe, expectTypeOf, it } from 'vitest';

import type { Database } from './database.types';
import type { AppSupabaseClient } from './supabaseRpc';

type LookupAnswer = Database['public']['Functions']['admin_user_lookup']['Returns'];

/** Calls that are only type checked, never made. */
function callsToCheck(client: AppSupabaseClient) {
  return {
    list: async () => (await client.rpc('admin_user_lookup', { search_text: 'inkwolf' })).data,
    oneRow: async () =>
      (await client.rpc('admin_user_lookup', { search_text: 'inkwolf' }).maybeSingle()).data,
    // @ts-expect-error -- no database function has this name
    wrongName: () => client.rpc('no_such_function'),
    // @ts-expect-error -- the search text is words, not a number
    wrongArgument: () => client.rpc('admin_user_lookup', { search_text: 7 }),
  };
}

describe('the type of a database function call', () => {
  it('gives the answer of the function that is called', () => {
    const calls = callsToCheck({} as AppSupabaseClient);
    expectTypeOf(calls.list).returns.resolves.toEqualTypeOf<LookupAnswer | null>();
    expectTypeOf(calls.oneRow).returns.resolves.toEqualTypeOf<LookupAnswer[number] | null>();
  });
});
