/**
 * BanHoldNotice: a ban on a translated case waits for a second yes (story S1-E18-04, part 2).
 *
 * A machine can mistake one word for another, so the first "Ban" only suspends the account. This notice
 * says so above the Decision form, and who can close the account: another moderator, or the same one
 * after 24 hours while there is only one. Before the first yes it says that a ban will ask for it.
 * Who shows it: CasePage, in "Decide", on an open case. What it needs: useCaseTranslation().
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import { dateLocaleFor } from '@/lib/romania-time';

import type { CaseTranslationState } from '../api/caseTranslation';

/** How long the same moderator waits before the second yes. */
const waitMs = 24 * 60 * 60 * 1000;

/**
 * Which sentence says who can close the account.
 *
 * @param state - the case's state, with a ban asked for
 * @returns the text's key
 */
function whoConfirms(state: CaseTranslationState) {
  if (state.mayConfirmBan) return 'translation.hold.confirm' as const;
  if (state.needsAnotherModerator) return 'translation.hold.another' as const;
  return 'translation.hold.wait' as const;
}

/**
 * Renders the notice.
 *
 * @param props.state - the case's translation state, or null until it is known
 * @returns the notice, or null on a case nobody had translated
 */
export function BanHoldNotice({ state }: { state: CaseTranslationState | null }) {
  const { t, i18n } = useTranslation('moderation');
  if (state === null) return null;
  if (state.banAskedAt === null) {
    if (state.translatedAt === null) return null;
    return <Notice tone="info">{t('translation.hold.before')}</Notice>;
  }
  const from = new Intl.DateTimeFormat(dateLocaleFor(i18n.language), {
    dateStyle: 'medium',
    timeStyle: 'short',
  }).format(new Date(new Date(state.banAskedAt).getTime() + waitMs));
  return (
    <Notice tone="info">
      {t('translation.hold.suspended')} {t(whoConfirms(state), { when: from })}
    </Notice>
  );
}
