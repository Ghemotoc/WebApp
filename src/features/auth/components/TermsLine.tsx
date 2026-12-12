/**
 * TermsLine: "By joining you agree to the Terms. The Privacy notice explains how we use your
 * data." right above "Join free" (stories S1-E2-01 and S1-E14-01; board H01d, join layout brief
 * of 12 Dec 2026).
 *
 * No tick-box (LEGAL, 12 Dec 2026): joining is agreeing to the Terms (a contract, not consent),
 * and the Privacy notice is information, so the line never asks anyone to "agree" to it. Nothing
 * optional rides along: news emails stay their own unticked box. The sign-up trigger still
 * records which Terms and Privacy versions were shown, with the time. The links open the Legal
 * centre in a new tab, so nothing typed is lost, and say so to screen readers.
 * Who uses it: SignUpForm.
 */
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

/**
 * One link to a legal document, opening in a new tab.
 *
 * @returns the link
 */
function LegalLink({ slug, text }: { slug: string; text: string }) {
  const { t } = useAuthTranslation();
  return (
    <a
      href={`/legal/${slug}`}
      target="_blank"
      rel="noopener"
      className="text-link underline hover:text-link-hover"
    >
      {text}
      <span className="sr-only"> {t('signUp.terms.newTab')}</span>
    </a>
  );
}

/**
 * Renders the line.
 *
 * @returns the sentence with its two links
 */
export function TermsLine() {
  const { t } = useAuthTranslation();
  return (
    <p className="m-0 type-meta text-ink-muted">
      {t('signUp.terms.before')} <LegalLink slug="terms" text={t('signUp.terms.termsLink')} />
      {t('signUp.terms.middle')} <LegalLink slug="privacy" text={t('signUp.terms.privacyLink')} />{' '}
      {t('signUp.terms.after')}
    </p>
  );
}
