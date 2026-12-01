/**
 * GuideTryIt: a guide's "Try it" exercise band (story GUIDES-2; boards A13 and A14).
 *
 * A tinted band with the label "Try it · 10 minutes", the exercise's title (h2) and words, and one
 * main button. A signed-in member gets "Start a draft", which opens a new private draft with the
 * exercise above it (/write/new?guide=<address>, GuideExerciseNote). A visitor gets "Join to try
 * it": sign-up remembers the same address (?next=), so the exercise waits for them in a new draft
 * once they are in (BOOKS-A10, rememberPathAfterSignUp). Pressing the button counts
 * guide_exercise_started for the guide (GUIDES-6; docs/analytics-events.md).
 * Who shows it: GuidePage. What it calls: useSession, trackEvent.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { useSession } from '@/features/auth/hooks/useSession';
import { withBrand } from '@/features/website/lib/brandText';
import { trackEvent } from '@/lib/analytics/track';
import type { GuideTryIt as GuideTryItContent } from '@/schemas/guides';

import { exerciseDraftPath } from '../lib/guideAddresses';
import { useGuidesTranslation } from '../registerGuidesTranslations';

/** What the band needs. */
interface GuideTryItProps {
  tryIt: GuideTryItContent;
  guideKey: string;
}

/**
 * Renders the band.
 *
 * @param props.tryIt - the exercise
 * @param props.guideKey - the guide's address, for the draft
 * @returns the section
 */
export function GuideTryIt({ tryIt, guideKey }: GuideTryItProps) {
  const { t } = useGuidesTranslation();
  const { userId } = useSession();
  // Step 1: a member starts the draft; a visitor joins first and lands on the same draft.
  const draftPath = exerciseDraftPath(guideKey);
  const isMember = userId !== null;
  const to = isMember ? draftPath : `/sign-up?next=${encodeURIComponent(draftPath)}`;
  return (
    <section
      aria-labelledby="guide-try-it"
      className="flex flex-col gap-3 rounded-card bg-tint p-6 sm:p-8"
    >
      <p className="eyebrow m-0">{t('guides.tryLabel', { count: tryIt.minutes })}</p>
      <h2 id="guide-try-it" className="m-0 font-heading type-heading font-bold text-ink-heading">
        {withBrand(tryIt.title)}
      </h2>
      <p className="m-0 type-long text-ink">{withBrand(tryIt.text)}</p>
      {/* Step 2: the button and the line that says what it does. */}
      <div className="mt-2 flex flex-wrap items-center gap-x-4 gap-y-2">
        <Link
          to={to}
          className={buttonClassName({ variant: 'primary' })}
          onClick={() => trackEvent('guide_exercise_started', { guide: guideKey })}
        >
          {t(isMember ? 'guides.startDraft' : 'guides.joinToTry')}
        </Link>
        <p className="m-0 type-meta text-ink-muted">
          {t(isMember ? 'guides.startDraftNote' : 'guides.joinToTryNote')}
        </p>
      </div>
    </section>
  );
}
