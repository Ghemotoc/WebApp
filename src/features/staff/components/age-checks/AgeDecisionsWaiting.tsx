/**
 * AgeDecisionsWaiting: accounts whose age check failed and that have no open request, or had 14 days and
 * sent no proof, outside the countries with an age check by law (story S1-E2-32; Laura, LEGAL, and Vera,
 * PRIVACY, 23 Dec 2026). Nothing is deleted there by itself, so staff must see them.
 *
 * Who shows it: ManualAgeChecksPage, which reads the list. What it calls: nothing; each row leads to the
 * account page, where CloseForAge closes an account. It draws nothing when nobody waits.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { LabelRows } from '@/components/ui/LabelRows';
import { dateLocaleFor } from '@/lib/romania-time';

import type { AgeDecisionWaiting } from '../../api/ageDecisions';

/**
 * One account: whose, from where, when we asked, why it is here and the day to decide by.
 *
 * @returns the card
 */
function WaitingAccountCard({ account }: { account: AgeDecisionWaiting }) {
  const { t, i18n } = useTranslation('staff');
  const countryName = new Intl.DisplayNames([i18n.language], { type: 'region' });
  // Noon UTC is the same calendar day in Bucharest in every season.
  const dayText = (day: string) =>
    new Intl.DateTimeFormat(dateLocaleFor(i18n.language), {
      dateStyle: 'long',
      timeZone: 'Europe/Bucharest',
    }).format(new Date(day.length === 10 ? `${day}T12:00:00Z` : day));
  const handle = account.handle ?? account.userId;
  return (
    <li className="rounded-card border border-border bg-surface p-4">
      <Link
        to={`/staff/users/${account.userId}`}
        className="font-semibold break-words text-link underline"
        aria-label={t('manualChecks.waiting.openAccount', { handle })}
      >
        @{handle}
      </Link>
      <LabelRows
        rows={[
          {
            label: t('manualChecks.waiting.country'),
            value: account.countryCode === null ? '-' : countryName.of(account.countryCode),
          },
          {
            label: t('manualChecks.waiting.asked'),
            value:
              account.askedAt === null
                ? t('manualChecks.waiting.neverAsked')
                : dayText(account.askedAt),
          },
          {
            label: t('manualChecks.waiting.state'),
            value: t(`manualChecks.waiting.${account.isProofMissing ? 'proofMissing' : 'other'}`),
          },
          { label: t('manualChecks.waiting.decideBy'), value: dayText(account.decideBy) },
        ]}
      />
    </li>
  );
}

/**
 * Renders the list.
 *
 * @param props.accounts - the accounts that wait
 * @returns the section, or null when nobody waits
 */
export function AgeDecisionsWaiting({ accounts }: { accounts: AgeDecisionWaiting[] }) {
  const { t } = useTranslation('staff');
  if (accounts.length === 0) return null;
  return (
    <section aria-labelledby="age-decisions-heading" className="flex flex-col gap-4">
      <h2 id="age-decisions-heading" className="m-0 type-heading text-ink-heading">
        {t('manualChecks.waiting.heading')}
      </h2>
      <p className="m-0 text-ink-muted">{t('manualChecks.waiting.intro')}</p>
      <ul className="m-0 flex list-none flex-col gap-4 p-0">
        {accounts.map((account) => (
          <WaitingAccountCard key={account.userId} account={account} />
        ))}
      </ul>
    </section>
  );
}
