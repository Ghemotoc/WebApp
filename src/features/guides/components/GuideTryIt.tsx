/**
 * GuideTryIt: a guide's "Try it" exercise band (story GUIDES-2; redrawn in NEWLOOK-4d to boards
 * A13 and A14 .newch.tryit of the website new look).
 *
 * A sky card (Revolver words; dark grey with white words at night) with the label "Try it · 10
 * minutes", the exercise's title (h2, 28/34) and words, and one main button with a pen icon. A signed-in member gets "Start a draft", which opens a new private draft with the
 * exercise above it (/write/new?guide=<address>, GuideExerciseNote). A visitor gets "Join to try
 * it": sign-up remembers the same address (?next=), so the exercise waits for them in a new draft
 * once they are in (BOOKS-A10, rememberPathAfterSignUp). Pressing the button counts
 * guide_exercise_started for the guide (GUIDES-6; docs/analytics-events.md).
 * The words are Markdown and look like the words of a step, with their lists, paragraphs and links.
 * Who shows it: GuidePage. What it calls: CmsMarkdown, useSession, trackEvent.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { useSession } from '@/features/auth/hooks/useSession';
import { CmsMarkdown } from '@/features/website/components/CmsMarkdown';
import { withBrand } from '@/features/website/lib/brandText';
import { trackEvent } from '@/lib/analytics/track';
import type { GuideTryIt as GuideTryItContent } from '@/schemas/guides';

import { exerciseDraftPath } from '../lib/guideAddresses';
import { useGuidesTranslation } from '../registerGuidesTranslations';

/** What the band needs. */
interface GuideTryItProps {
  tryIt: GuideTryItContent;
  guideKey: string;
  /** The guide's language, for the exercise's words. */
  language: string;
}

/**
 * Renders the band.
 *
 * @param props.tryIt - the exercise
 * @param props.guideKey - the guide's address, for the draft
 * @param props.language - the guide's language, which screen readers need
 * @returns the section
 */
export function GuideTryIt({ tryIt, guideKey, language }: GuideTryItProps) {
  const { t } = useGuidesTranslation();
  const { userId } = useSession();
  // Step 1: a member starts the draft; a visitor joins first and lands on the same draft.
  const draftPath = exerciseDraftPath(guideKey);
  const isMember = userId !== null;
  const to = isMember ? draftPath : `/sign-up?next=${encodeURIComponent(draftPath)}`;
  return (
    <section
      aria-labelledby="guide-try-it"
      className="flex flex-col gap-2 rounded-card bg-card-sky p-6 text-on-card sm:p-8"
    >
      <p className="eyebrow-type m-0 text-on-card">
        {t('guides.tryLabel', { count: tryIt.minutes })}
      </p>
      <h2 id="guide-try-it" className="m-0 type-h2 text-on-card">
        {withBrand(tryIt.title)}
      </h2>
      {/* The words, drawn as a step's words are: lists, paragraphs, links and italics. */}
      <CmsMarkdown markdown={tryIt.text} language={language} isArticle />
      {/* Step 2: the button and the line that says what it does. */}
      <div className="mt-4 flex flex-wrap items-center gap-3">
        <Link
          to={to}
          className={buttonClassName({ variant: 'primary' })}
          onClick={() => trackEvent('guide_exercise_started', { guide: guideKey })}
        >
          {isMember && <ActionIcon name="pen" size={20} />}
          {t(isMember ? 'guides.startDraft' : 'guides.joinToTry')}
        </Link>
        <p className="m-0 type-meta text-on-card">
          {t(isMember ? 'guides.startDraftNote' : 'guides.joinToTryNote')}
        </p>
      </div>
    </section>
  );
}
