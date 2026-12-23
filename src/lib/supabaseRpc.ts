/**
 * The type of the Supabase client the app uses, with its own short type for database function calls.
 *
 * Built in S1-E2-32's release, when the database passed 2,100 functions.
 * Why it exists: the library's own type for `rpc()` compares every database function with every
 * other one. TypeScript stops at a fixed number of comparisons, so past about 2,100 functions the
 * type check fails on whichever call comes last ("Excessive complexity comparing types", TS2859),
 * although nothing is wrong with that call. The type here looks up only the one function that is
 * called, so the number of functions no longer matters.
 * Who calls it: src/lib/supabase.ts, which makes the client and exports AppSupabaseClient again for
 * the api/ files. What it calls next: nothing; it holds types only and adds no code to the bundle.
 * Limit: it gives one answer per function name. A database function with two versions (the same
 * name, other arguments) would accept a mix of both, so give each function its own name.
 */
import type { PostgrestFilterBuilder, SupabaseClient } from '@supabase/supabase-js';

import type { Database } from './database.types';

type PublicSchema = Database['public'];
type DatabaseFunctions = PublicSchema['Functions'];
type DatabaseFunctionName = string & keyof DatabaseFunctions;

/** The API version the library assumes for generated types that name none, as ours do. */
type ApiVersion = { PostgrestVersion: '12' };

/** One row of a function's answer: the item of a list, the object itself, or never for a plain value. */
type RowOf<Answer> = Answer extends (infer Row extends Record<string, unknown>)[]
  ? Row
  : Answer extends Record<string, unknown>
    ? Answer
    : never;

/**
 * Calls one database function by its name. The name, the arguments and the answer all come from the
 * generated types (CLAUDE.md rule 14), so a wrong name or argument fails the type check.
 */
export type CallDatabaseFunction = <Name extends DatabaseFunctionName>(
  name: Name,
  args?: DatabaseFunctions[Name]['Args'],
  options?: { head?: boolean; get?: boolean; count?: 'exact' | 'planned' | 'estimated' },
) => PostgrestFilterBuilder<
  ApiVersion,
  PublicSchema,
  RowOf<DatabaseFunctions[Name]['Returns']>,
  DatabaseFunctions[Name]['Returns'],
  Name,
  null,
  'RPC'
>;

/** The client type, typed from the generated database types (CLAUDE.md rule 14). */
export type AppSupabaseClient = Omit<SupabaseClient<Database>, 'rpc'> & {
  rpc: CallDatabaseFunction;
};
