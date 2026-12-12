/**
 * StaffGoogleButton: the one "Continue with Google" button on the staff sign-in page (board
 * S13-StaffSignIn, NEWLOOK-14).
 *
 * Who uses it: StaffSignInPage.
 * What it calls: nothing; the page passes what a press does.
 * It keeps Google's own light button unchanged (white fill, the #747775 edge, #1F1F1F words and the
 * full-colour G), as Google's brand guidelines ask and the DoD says for every provider button
 * (Robert, canvas comment, 17 Oct 2026); that is why this file may paint its own colours
 * (src/test/designRules.test.ts lists it). It is the full width of the box and 52 px tall (S13's
 * .stg), the same height as a hero button.
 */
import googleLogo from '@/assets/brands/google.svg';

/** What the button needs. */
export interface StaffGoogleButtonProps {
  /** The words on the button ("Continue with Google"). */
  label: string;
  /** True while the page is leaving for Google, so a second press does nothing. */
  isBusy: boolean;
  /** Leaves for Google. */
  onPress: () => void;
}

/**
 * Renders Google's button.
 *
 * @returns the button with the G and its words
 */
export function StaffGoogleButton({ label, isBusy, onPress }: StaffGoogleButtonProps) {
  return (
    <button
      type="button"
      disabled={isBusy}
      onClick={onPress}
      className="inline-flex h-13 w-full items-center justify-center gap-3 rounded-field border border-[#747775] bg-white px-4 type-label font-semibold text-[#1F1F1F] hover:bg-[#F4F0EC] disabled:opacity-60"
    >
      {/* Google's full-colour G, unchanged (brand kit); the words name the button. */}
      <img src={googleLogo} alt="" aria-hidden="true" width={22} height={22} />
      {label}
    </button>
  );
}
