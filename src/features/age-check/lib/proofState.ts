/**
 * proofState: small facts about a member's proof of age, shared by the proof pages (DIDIT-1b).
 *
 * Who calls it: ProofNeededPanel ("Proof received" or Send proof), AgeCheckNotice and ProofSentPage (board H22).
 * What it reads: AgeProofState from my_age_check() (api/ageCheck.ts); it calls nothing.
 */
import type { AgeProofState } from '../api/ageCheck';

/** The page where a member sends proof of age. */
export const ageProofPath = '/age-check/proof';

/**
 * Whether proof was sent and is still waiting for a person.
 *
 * @param proof - the member's proof state, or null when there is none
 * @returns true while the file is kept (sent, and not yet deleted)
 */
export function isProofWaiting(proof: AgeProofState | null): boolean {
  return proof !== null && proof.sentAt !== null && proof.deletedAt === null;
}
