/**
 * FreeLimitRefusal: the Premium note shown right under an Add button the database refused because
 * a free writer is at a free limit (story PREMIUM-1; board E44, "Later: a limit, met while
 * adding"). Premium has to be closed for this to happen; while it is open to all, nothing is
 * limited.
 *
 * Who shows it: the Atlas's add buttons, when the refusal's hint is free_limit (freeLimitHint).
 * What it calls: useMyPremium for the number, PremiumNote for the shape.
 */
import type { FreeLimitKind } from '../api/premium';
import { useMyPremium } from '../hooks/usePremium';
import { usePremiumTranslation } from '../registerPremiumTranslations';

import { PremiumNote } from './PremiumNote';

/**
 * Renders the note for one kind of Atlas item.
 *
 * @param kind - which limit the database named
 * @returns the Premium note, with the line that nothing made before is lost
 */
export function FreeLimitRefusal({ kind }: { kind: FreeLimitKind }) {
  const { t } = usePremiumTranslation();
  const { premium } = useMyPremium();
  const limit = premium?.freeLimits[kind] ?? 0;
  return <PremiumNote sentence={t(`limitMet.${kind}`, { limit })} detail={t('nothingLost')} />;
}
