/**
 * FreeLimitNotice: what an Atlas list says about the free plan's limit (story PREMIUM-1; board
 * E44: "Now: a limit while we test" and "Later: a limit, met while adding").
 *
 * - While premium is open to all and the story has more than the free plan keeps: the small
 *   "Free while we test" notice ("More than 5 characters per story will be part of premium later").
 * - Once premium closes, for a free writer: "3 of 5 characters on the free plan", and at the limit
 *   the Premium note, with the line that nothing made before is lost.
 * - Otherwise (premium, or within the limit while testing): nothing.
 * The database refuses the add itself (hint free_limit); this only explains it.
 * Who shows it: the Atlas's cast, Story world, ideas, detail groups and storyline acts. What it
 * calls: useFreeLimit.
 */
import type { FreeLimitKind } from '../api/premium';
import { useFreeLimit } from '../hooks/usePremium';
import { usePremiumTranslation } from '../registerPremiumTranslations';

import { PremiumNote } from './PremiumNote';
import { PremiumTestNotice } from './PremiumTestNotice';

/** What the notice needs. */
interface FreeLimitNoticeProps {
  kind: FreeLimitKind;
  /** How many the story has now. */
  count: number;
}

/**
 * Renders the notice for one list.
 *
 * @returns the notice, the count line, the Premium note or nothing
 */
export function FreeLimitNotice({ kind, count }: FreeLimitNoticeProps) {
  const { t } = usePremiumTranslation();
  const { state, limit } = useFreeLimit(kind, count);
  if (state === 'overWhileTesting') {
    return <PremiumTestNotice sentence={t(`laterLimit.${kind}`, { limit })} />;
  }
  if (state === 'counting') {
    return <p className="m-0 type-meta text-ink-muted">{t(`count.${kind}`, { count, limit })}</p>;
  }
  if (state === 'atLimit') {
    return (
      <div className="flex flex-col gap-2">
        <p className="m-0 type-meta text-ink-muted">{t(`count.${kind}`, { count, limit })}</p>
        <PremiumNote sentence={t(`limitMet.${kind}`, { limit })} detail={t('nothingLost')} />
      </div>
    );
  }
  return null;
}
