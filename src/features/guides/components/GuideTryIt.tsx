/**
 * GuideTryIt: a guide's exercise, the challenge after its steps (story GUIDES-2; redrawn in
 * S1-E11-123 to board A13n-Guide, the look Robert approved on 28 Dec 2026).
 *
 * A Revolver box across the page (the box color at night) with white words: the exercise's title
 * (h2), "Try it · 10 minutes" in bold, its words and one main button with a pen icon. A signed-in
 * member gets "Start a draft", which opens a new draft with the exercise above it
 * (/write/new?guide=<address>, GuideExerciseNote). A visitor gets "Join to try
 * it": sign-up remembers the same address (?next=), so the exercise waits for them in a new draft
 * once they are in (BOOKS-A10, rememberPathAfterSignUp). Pressing the button counts
 * guide_exercise_started for the guide (GUIDES-6; docs/analytics-events.md).
 * The words are Markdown and look like the words of a step, with their lists, paragraphs and links.
 * The box sets the text color of article words and quotes to white too, because the band's own
 * utility (genre-band) covers only headings, muted text and links.
 * Who shows it: GuidePage; the contents link to its heading. What it calls: CmsMarkdown, useSession, trackEvent.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { useSession } from '@/features/auth/hooks/useSession';
import { CmsMarkdown } from '@/features/website/components/CmsMarkdown';
import { withBrand } from '@/features/website/lib/brandText';
import { trackEvent } from '@/lib/analytics/track';
import { languageAttributes } from '@/lib/text-direction';
import type { GuideTryIt as GuideTryItContent } from '@/schemas/guides';

import { exerciseDraftPath } from '../lib/guideAddresses';
import { challengeAnchor } from '../lib/stepAnchors';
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
      aria-labelledby={challengeAnchor}
      className="genre-band flex flex-col gap-3 rounded-card bg-footer-band p-6 [--focus-halo:var(--footer-band)] [--ink:var(--band-text)] [--story-ink:var(--band-text)] sm:p-10 lg:p-14 [[data-theme=night]_&]:bg-surface"
    >
      <h2
        id={challengeAnchor}
        {...languageAttributes(language)}
        className="m-0 scroll-mt-8 type-title wrap-anywhere text-on-footer md:type-display md:text-on-footer"
      >
        {withBrand(tryIt.title)}
      </h2>
      <p className="m-0 type-long font-semibold text-on-footer">
        {t('guides.tryLabel', { count: tryIt.minutes })}
      </p>
      {/* The words, drawn as a step's words are: lists, paragraphs, links and italics. */}
      <CmsMarkdown markdown={tryIt.text} language={language} isArticle />
      {/* Step 2: the button and the line that says what it does. */}
      <div className="mt-5 flex flex-wrap items-center gap-4">
        <Link
          to={to}
          className={buttonClassName({ variant: 'primary' })}
          onClick={() => trackEvent('guide_exercise_started', { guide: guideKey })}
        >
          {isMember && <ActionIcon name="pen" size={20} />}
          {t(isMember ? 'guides.startDraft' : 'guides.joinToTry')}
        </Link>
        <p className="m-0 type-meta text-on-footer">
          {t(isMember ? 'guides.startDraftNote' : 'guides.joinToTryNote')}
        </p>
      </div>
    </section>
  );
}
