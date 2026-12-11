/**
 * printedNameOf: the name a certificate prints for a pupil, worked out on the screen for the
 * teacher's preview (bundle CERT-1, board G14 V55).
 *
 * Why: a certificate prints the pen name, or the @username without one (Robert, 11 Dec 2026,
 * 14:11 UTC). The class lists give each pupil a display name, which is the pen name, or the bare
 * username when there is none; this adds the @ in that case, as certificate_shown_name() does in
 * the database.
 * Who calls it: ClassResultsForm and CompetitionCertificatesForm, for CertificateLookPreview.
 */

/**
 * The printed name: the display name, or "@username" when the display name is the username.
 *
 * @param pupil - the pupil's username and display name
 * @returns the name the certificate prints
 */
export function printedNameOf(pupil: { handle: string; displayName: string }): string {
  return pupil.displayName === pupil.handle ? `@${pupil.handle}` : pupil.displayName;
}
