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
 * A guide written as a challenge (S1-E11-126) also shows its limit in place of "Try it · 10 minutes", its
 * rules beside the words from 1024 px, its line in time, the question to check the answer with, and a
 * sample that is closed at first.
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
import { LineInTime } from './blocks/LineInTime';
import { ChallengeRules, ChallengeSample } from './GuideChallengeParts';

/** What the band needs. */
interface GuideTryItProps {
  tryIt: GuideTryItContent;
  guideKey: string;
  /** The guide's language, for the exercise's words. */
  language: string;
}

/**
 * The button that starts the exercise, and the line that says what it does.
 *
 * @param props.guideKey - the guide's address, for the draft
 * @returns the row
 */
function StartExercise({ guideKey }: { guideKey: string }) {
  const { t } = useGuidesTranslation();
  const { userId } = useSession();
  // A member starts the draft; a visitor joins first and lands on the same draft.
  const draftPath = exerciseDraftPath(guideKey);
  const isMember = userId !== null;
  const to = isMember ? draftPath : `/sign-up?next=${encodeURIComponent(draftPath)}`;
  return (
    <div className="flex flex-wrap items-center gap-4">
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
  );
}

/**
 * The title, how long it takes or its limit, and the words; the rules beside them.
 *
 * @param props.tryIt - the exercise
 * @param props.language - the guide's language
 * @returns the top of the band
 */
function ExerciseWords({ tryIt, language }: Omit<GuideTryItProps, 'guideKey'>) {
  const { t } = useGuidesTranslation();
  const { limit, rules = [] } = tryIt;
  return (
    <div className="flex flex-col gap-8 lg:flex-row lg:gap-16">
      <div className="flex min-w-0 flex-1 flex-col gap-3">
        <h2
          id={challengeAnchor}
          {...languageAttributes(language)}
          className="m-0 scroll-mt-8 type-title wrap-anywhere text-on-footer md:type-display md:text-on-footer"
        >
          {withBrand(tryIt.title)}
        </h2>
        <p className="m-0 type-long font-semibold text-on-footer">
          {limit ? withBrand(limit) : t('guides.tryLabel', { count: tryIt.minutes })}
        </p>
        {/* The words, drawn as a step's words are: lists, paragraphs, links and italics. */}
        <CmsMarkdown markdown={tryIt.text} language={language} isArticle />
      </div>
      {rules.length > 0 && (
        <div className="min-w-0 lg:flex-1">
          <ChallengeRules rules={rules} language={language} isOnBand />
        </div>
      )}
    </div>
  );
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
  const { timePoints = [], question } = tryIt;
  return (
    <section
      aria-labelledby={challengeAnchor}
      className="genre-band flex flex-col gap-8 rounded-card bg-footer-band p-6 [--focus-halo:var(--footer-band)] [--ink:var(--band-text)] [--story-ink:var(--band-text)] sm:p-10 lg:p-14 [[data-theme=night]_&]:bg-surface"
    >
      <ExerciseWords tryIt={tryIt} language={language} />
      {timePoints.length > 0 && <LineInTime points={timePoints} language={language} isOnBand />}
      {question && (
        <p className="m-0 max-w-none border-t border-on-footer/20 pt-6 type-long font-semibold wrap-anywhere text-on-footer">
          {withBrand(question)}
        </p>
      )}
      <StartExercise guideKey={guideKey} />
      <ChallengeSample tryIt={tryIt} language={language} />
    </section>
  );
}
