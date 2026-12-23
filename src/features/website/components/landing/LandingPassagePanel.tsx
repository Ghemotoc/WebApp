/**
 * LandingPassagePanel: the sky panel beside the landing's title (NEWLOOK-3b; board A02, "the sky
 * panel with its paper passage and bookmark").
 *
 * A passage on paper from the first chapter of a classic rated for all ages, with the raspberry
 * bookmark at its top right, then where it comes from (title and author), Read from here and
 * Another passage. The reader comment staff picked and its reader agreed to show (GAPS-13) sits at
 * the panel's bottom left, as the board's note beside the passage. The panel stays away while
 * there is neither a passage nor a comment.
 * Which story is this? (Robert, canvas comment 4 Dec 2026, 12:53 UTC) hides the source behind a
 * guess with three choices (HERO-1, LandingPassageGuess); only when the database sends fewer than
 * three choices does the source show under the passage straight away.
 * Who shows it: LandingHero. What it calls: useLandingPassage, useHomeComment, HomeCommentCard and
 * LandingPassageGuess.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { PassageLines } from '@/components/ui/PassageLines';
import { buttonClassName } from '@/components/ui/buttonStyles';

import type { LandingPassage } from '../../api/landingPassage';
import { useHomeComment } from '../../hooks/useHomeComment';
import { useLandingPassage } from '../../hooks/useLandingPassage';
import { HomeCommentCard } from '../HomeCommentCard';
import { LandingPassageGuess } from './LandingPassageGuess';

/** The guess needs the passage's story and two others (HERO-1). */
const choicesForAGuess = 3;

/**
 * The source under the passage, for a passage without three choices: title and author, Read from
 * here and Another passage.
 *
 * @returns the line
 */
function SourceLine({ passage, onAnother }: { passage: LandingPassage; onAnother: () => void }) {
  const { t } = useTranslation();
  return (
    <div className="flex flex-wrap items-center gap-x-4 gap-y-2 border-t border-hairline pt-4">
      <p className="m-0 min-w-0 flex-1 type-meta text-ink-muted">
        <b className="text-ink-heading">{passage.storyTitle}</b> · {passage.author}
      </p>
      <Link
        to={`/s/${encodeURIComponent(passage.storySlug)}/${encodeURIComponent(passage.chapterCode)}`}
        aria-label={t('website.landing.readFromHereLabel', { title: passage.storyTitle })}
        className="font-semibold text-link"
      >
        {t('website.landing.readFromHere')}
      </Link>
      <button
        type="button"
        onClick={onAnother}
        className={buttonClassName({ variant: 'secondary', size: 'small' })}
      >
        {t('website.landing.anotherPassage')}
      </button>
    </div>
  );
}

/**
 * The passage on its paper card, with the bookmark and the line under it.
 *
 * @param props.passage - the passage and its source
 * @param props.onAnother - asks for a passage from another story
 * @returns the card
 */
function PassageCard({ passage, onAnother }: { passage: LandingPassage; onAnother: () => void }) {
  const { t } = useTranslation();
  return (
    <article
      aria-labelledby="landing-passage-label"
      className="relative flex flex-col gap-4 rounded-card border border-hairline bg-story-paper p-6 lg:p-8"
    >
      {/* The bookmark: small, its notch on the card's top edge (the cover ribbon rule). */}
      <span
        aria-hidden="true"
        className="absolute top-0 right-8 h-[43px] w-4 bg-link [clip-path:polygon(0_0,100%_0,100%_100%,50%_calc(100%-7px),0_100%)]"
      />
      {/* The label names the card for screen readers only: no eyebrow on the page (Robert,
          14 Dec 2026, 09:17 UTC; canvas V109 drops "A passage from…"). */}
      <p id="landing-passage-label" className="sr-only">
        {t('website.landing.passageLabel')}
      </p>
      {/* The right padding keeps the first line clear of the bookmark. */}
      <blockquote className="m-0 pr-10 font-story type-reading text-ink-heading">
        <PassageLines passage={passage.passage} />
      </blockquote>
      {passage.choices.length >= choicesForAGuess ? (
        // A new passage starts a new guess: the key resets its state.
        <LandingPassageGuess key={passage.storySlug} passage={passage} onAnother={onAnother} />
      ) : (
        <SourceLine passage={passage} onAnother={onAnother} />
      )}
    </article>
  );
}

/**
 * Renders the panel.
 *
 * @returns the panel, or nothing while there is neither a passage nor a comment
 */
export function LandingPassagePanel() {
  const { passage, showAnother } = useLandingPassage();
  const { comment } = useHomeComment();
  if (passage === null && comment === null) return null;
  return (
    <div className="flex min-w-0 flex-col gap-6 rounded-card bg-card-sky p-6 lg:p-10">
      {passage !== null && <PassageCard passage={passage} onAnother={showAnother} />}
      <HomeCommentCard />
    </div>
  );
}
