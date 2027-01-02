/**
 * LandingPassagePanel: the passage beside the home page's title (NEWLOOK-3b; redrawn in S1-E11-85,
 * the drawing Robert approved on 23 Dec 2026).
 *
 * A passage from any chapter of a classic, never one rated above 13+, on paper with the raspberry
 * bookmark at its top right and a big quotation mark behind the words. A poem keeps its lines.
 * Which story is this? (Robert, canvas comment 4 Dec 2026, 12:53 UTC) hides the source behind a
 * guess with three choices (HERO-1, LandingPassageGuess); only when the database sends fewer than
 * three choices does the source show under the passage straight away. After "Another one" it can also be
 * a paragraph that a member agreed to show, with a Report button (S1-E11-114). The reader comment staff
 * picked and its reader agreed to show (GAPS-13) sits under the paper. Nothing is drawn while
 * there is neither a passage nor a comment.
 * Who shows it: LandingHero. What it calls: useLandingPassage, useHomeComment, HomeCommentCard,
 * PassagePaper, LandingPassageGuess and ReportButton.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { ReportButton } from '@/features/reporting/components/ReportButton';

import type { LandingPassage } from '../../api/landingPassage';
import { useHomeComment } from '../../hooks/useHomeComment';
import { useLandingPassage } from '../../hooks/useLandingPassage';
import { HomeCommentCard } from '../HomeCommentCard';
import { LandingPassageGuess } from './LandingPassageGuess';
import { PassagePaper } from './PassagePaper';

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
    <div className="flex flex-wrap items-center gap-x-4 gap-y-2">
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
 * The passage on its paper card, and the line under it. A member's paragraph also has a small Report
 * (S1-E11-114): it reports the chapter, and its words don't give the title away.
 *
 * @param props.passage - the passage and its source
 * @param props.onAnother - asks for a passage from another story
 * @returns the card
 */
function PassageCard({ passage, onAnother }: { passage: LandingPassage; onAnother: () => void }) {
  const { t } = useTranslation();
  const isMembers = passage.memberChapterId !== null;
  return (
    <PassagePaper
      passage={passage.passage}
      label={t(isMembers ? 'website.landing.passageFromMember' : 'website.landing.passageLabel')}
    >
      {passage.choices.length >= choicesForAGuess ? (
        // A new passage starts a new guess: the key resets its state.
        <LandingPassageGuess key={passage.storySlug} passage={passage} onAnother={onAnother} />
      ) : (
        <SourceLine passage={passage} onAnother={onAnother} />
      )}
      {passage.memberChapterId !== null && (
        <div className="relative mt-2 flex justify-center">
          <ReportButton
            key={passage.memberChapterId}
            itemType="chapter"
            itemReference={passage.memberChapterId}
            itemLabel={t('website.landing.passageReported')}
            look="meta"
          />
        </div>
      )}
    </PassagePaper>
  );
}

/**
 * Renders the panel.
 *
 * @returns the panel, or nothing while there is neither a passage nor a comment
 */
export function LandingPassagePanel() {
  const { passage, showAnother } = useLandingPassage(undefined, 'game');
  const { comment } = useHomeComment();
  if (passage === null && comment === null) return null;
  return (
    <div className="flex min-w-0 flex-col gap-4 self-center lg:col-start-2 lg:row-span-2 lg:row-start-1">
      {passage !== null && <PassageCard passage={passage} onAnother={showAnother} />}
      <HomeCommentCard />
    </div>
  );
}
