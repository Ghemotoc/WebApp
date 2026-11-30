/**
 * PremiumTestNotice: the small "Free while we test. … will be part of premium later. What premium
 * adds" notice (story PREMIUM-1; board E44, class pm-test; Robert, 30 Nov 2026).
 *
 * Until payments exist every premium feature is open to everyone, and each one says so under its
 * page title or above its main button, so testers can judge it. It is a note, never a pop-up, and
 * it never stops anything. Who shows it: the series Atlas, the Atlas download, Story stats and
 * FreeLimitNotice. What it calls: nothing; the sentence comes from the caller.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';

import { usePremiumTranslation } from '../registerPremiumTranslations';

/** Where "What premium adds" leads: a help page staff write in the CMS (S1-E11-12). */
export const premiumHelpPath = '/help/premium';

/**
 * Renders the notice.
 *
 * @param sentence - what will be part of premium later, already translated
 * @returns the notice, as a note
 */
export function PremiumTestNotice({ sentence }: { sentence: string }) {
  const { t } = usePremiumTranslation();
  return (
    <p
      role="note"
      data-testid="premium-test-notice"
      className="m-0 flex w-fit max-w-full items-start gap-2 rounded-field border border-border bg-surface px-3 py-2 type-body text-ink-heading"
    >
      <ActionIcon name="star" size={16} className="mt-1 shrink-0 text-link" />
      <span>
        <strong className="font-semibold">{t('freeWhileTesting')}</strong> {sentence}{' '}
        <Link
          to={premiumHelpPath}
          className="font-semibold whitespace-nowrap text-ink-heading underline"
        >
          {t('whatPremiumAdds')}
        </Link>
      </span>
    </p>
  );
}
