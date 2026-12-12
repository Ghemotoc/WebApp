/**
 * Supabase Edge Function age-proofs: signs the upload addresses a parent or guardian needs to send
 * proof of age with the link from their email (DIDIT-1b, board H21). The logic is in uploads.ts,
 * shared with the tests.
 *
 * Supabase gives every Edge Function SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY; nothing else is
 * set by hand. Deployed with `npx supabase functions deploy age-proofs --no-verify-jwt`: the parent
 * or guardian has no account, so the link's token is the check, not a user's session.
 */
import { handleAgeProofUploads } from './uploads.ts';

/** The parts of Deno's global this file uses (declared here so the repository's type check reads it). */
declare const Deno: {
  serve: (handler: (request: Request) => Promise<Response>) => void;
  env: { get: (name: string) => string | undefined };
};

Deno.serve((request) =>
  handleAgeProofUploads(request, {
    supabaseUrl: Deno.env.get('SUPABASE_URL') ?? '',
    serviceRoleKey: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
  }),
);
