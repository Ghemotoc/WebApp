/**
 * The two values that tell the phones "this app belongs to this website" (story S1-E16-12).
 *
 * With them, Google and Apple sign-in and the age check come back to the app through an address on
 * our own website, which the phone checks: only the app signed with these values can open it. While
 * a value is empty, the apps on that phone keep the address that starts with their own identifier.
 * Both values are public: anyone can read them in the files this makes.
 * Where things go: server/app-return/association-files.ts writes the files both phones read, and
 * scripts/contracts/app-theme.ts carries the choice into the apps (`npm run apps:theme`).
 *
 * To switch one on: fill it in, run `npm run apps:theme`, and add the website's address
 * (signInReturnPath below) to the return addresses in Supabase Auth before the release. The steps
 * are in apps/kotlin/README.md.
 */

/** Who signs the apps. */
export interface AppSigning {
  /** The Apple developer account's Team ID: ten capital letters and digits. Empty until it exists. */
  appleTeamId: string;
  /**
   * The SHA-256 fingerprints of the keys that sign the Android app, as Google Play shows them
   * (Play Console, App signing): 32 pairs of capital letters and digits with colons between them.
   * Empty until the app is in Google Play.
   */
  androidFingerprints: readonly string[];
}

/** Today's values: none, because the store accounts don't exist yet. */
export const appSigning: AppSigning = { appleTeamId: '', androidFingerprints: [] };

/** Where Google's and Apple's sign-in ends when the phone checks the address. */
export const signInReturnPath = '/sign-in/app-return';

/** Where an age check started in an app ends (S1-E16-21). */
export const ageCheckReturnPath = '/age-check/app-return';
