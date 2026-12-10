/**
 * PremiumTestNotice: the small "Free while we test. … will be part of premium later. What premium
 * adds" notice (story PREMIUM-1; board E44, class pm-test; Robert, 30 Nov 2026).
 *
 * Until payments exist every premium feature is open to everyone, and each one says so under its
 * page title or above its main button, so testers can judge it. It is a note, never a pop-up, and
 * it never stops anything. Who shows it: the series Atlas, the Atlas download, Story stats and
 * FreeLimitNotice. What it calls: nothing; the sentence comes from the caller.
 * The look (NEWLOOK-8a, kit `.freenote` on boards E20, E39, E40 and E44): a gift icon, the
 * sentence in the meta type on the lilac hero tint with its line, 12 px corners, and "What
 * premium adds" as an underlined raspberry link.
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
      className="m-0 flex w-fit max-w-full items-start gap-2 rounded-field border border-hero-line bg-hero px-4 py-3 type-meta text-ink-heading"
    >
      <ActionIcon name="gift" size={18} className="shrink-0" />
      <span>
        <strong className="font-semibold">{t('freeWhileTesting')}</strong> {sentence}{' '}
        <Link to={premiumHelpPath} className="whitespace-nowrap text-link underline">
          {t('whatPremiumAdds')}
        </Link>
      </span>
    </p>
  );
}
