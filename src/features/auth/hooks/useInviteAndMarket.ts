/**
 * useInviteAndMarket: the sign-up page's invite and country together (S1-E2-01, S1-E2-10).
 *
 * Who calls it: SignUpPage. What it calls: useSignUpMarket (the connection's country, S1-E2-10)
 * and useInviteCheck (check_invite, S1-E2-01). The database makes the same decisions again in
 * create_profile_from_sign_up(), so this hook only decides what the page shows.
 * Rules: the code in the address is read while invite_only or the waiting list is on. Every
 * country may sign up (Robert, 30 Nov 2026; MARKETS-3), so an invite no longer needs to open a
 * closed country (that was INVITE-MARKET, 26 Nov 2026).
 */
import { useInviteCheck } from './useInviteCheck';
import { useSignUpMarket, type SignUpMarket } from './useSignUpMarket';

/** The flags the page has already read. */
export interface InviteAndMarketFlags {
  isInviteOnly: boolean;
  isWaitlistOn: boolean;
  isAdultsOnly: boolean;
}

/** What the page needs to know. */
export interface InviteAndMarket {
  market: SignUpMarket;
  invite: ReturnType<typeof useInviteCheck>;
  /** The code from the address the page uses, or null. */
  inviteCode: string | null;
}

/**
 * Reads the country and the invite.
 *
 * @param code - the code from the /join/<code> address, or undefined
 * @param flags - invite_only, the waiting list and adults_only
 * @returns the market, the invite check and the code in use
 */
export function useInviteAndMarket(
  code: string | undefined,
  flags: InviteAndMarketFlags,
): InviteAndMarket {
  // Step 1: the country of the connection; every country may join (Robert, 30 Nov 2026).
  const market = useSignUpMarket();
  // Step 2: the code is read only while a flag needs it.
  const readsCode = flags.isInviteOnly || flags.isWaitlistOn;
  const inviteCode = readsCode ? (code ?? null) : null;
  const invite = useInviteCheck(inviteCode);
  return { market, invite, inviteCode };
}
