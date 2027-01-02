/**
 * SignUpCardPlaceholder: grey blocks in the shape of the sign-up card, while the page does not yet
 * know whether joining is by invitation (S1-E2-37).
 *
 * Who shows it: SignUpPage, inside the card.
 * What it calls: nothing.
 */
import { useTranslation } from 'react-i18next';

/**
 * Renders the card's waiting shapes: a heading, three fields and the button.
 *
 * @returns the aria-busy block
 */
export function SignUpCardPlaceholder() {
  const { t } = useTranslation();
  return (
    <div aria-busy="true" data-testid="sign-up-placeholder">
      <p className="sr-only">{t('loading.page')}</p>
      <div aria-hidden="true" className="flex flex-col gap-4">
        <div className="skeleton h-8 w-1/2 rounded-field" />
        <div className="skeleton h-12 w-full rounded-field" />
        <div className="skeleton h-12 w-full rounded-field" />
        <div className="skeleton h-12 w-full rounded-field" />
        <div className="skeleton h-12 w-full rounded-field" />
      </div>
    </div>
  );
}
