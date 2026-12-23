/**
 * JourneyStop: one stop on the About us journey (ABOUT-3, board v5.8; ABOUT-5 to 5e, board v10):
 * a round dot on the thread and an Isabelline card beside it. The card's top line is a button that
 * unfolds the stop's words over 0.6 s (the about-fold rules in AboutMotionStyles); the journey
 * opens each stop once as the line reaches it and opened stops stay open (useJourneyStops).
 * Under 600 px the label has its own line with the title under it, the chevron always at the right
 * and "We are here" at the top right (Robert, 22 Dec 2026, 20:26 UTC).
 * Today's stop has a raspberry dot with a map pin and a pulsing ring, a white card with a 2 px
 * raspberry edge and "We are here" beside its title (plain text right by the chevron, no pill;
 * Robert, 19 Dec 2026, 16:21 UTC). Stops already passed have Revolver dots (violet at night),
 * stops still to come white dots with the control edge. The open end has a dashed raspberry dot
 * with a "?" and a dashed white card whose words always show.
 * Who draws it: JourneyBlock. What it calls: AboutIcon.
 */
import type { Ref } from 'react';

import { AboutIcon } from '@/components/icons/AboutIcon';

import type { AboutLineIcon } from '../../lib/aboutLines';

/** Where a stop sits against today. */
export type JourneyStopPlace = 'past' | 'now' | 'future' | 'end';

/** What a stop needs. */
export interface JourneyStopProps {
  /** The id its words get, for aria-controls. */
  wordsId: string;
  icon: AboutLineIcon | null;
  when: string;
  title: string;
  words: string;
  place: JourneyStopPlace;
  isOpen: boolean;
  /** True once the line has reached the stop, so its dot swells once. */
  hasArrived: boolean;
  /** "We are here", shown on today's stop only. */
  hereLabel: string;
  dotRef: Ref<HTMLSpanElement>;
  onToggle: () => void;
}

/** The dot's look for each place. */
const dotLooks: Record<JourneyStopPlace, string> = {
  past: 'bg-chip-on text-chip-on-text',
  now: 'bg-link text-on-primary',
  future: 'border-2 border-control-border bg-surface-inner text-ink-heading',
  end: 'border-2 border-dashed border-link bg-surface-inner text-link',
};

/**
 * The round dot on the thread, with today's pulsing ring.
 *
 * @returns the dot
 */
function StopDot({
  icon,
  place,
  hasArrived,
  dotRef,
}: Pick<JourneyStopProps, 'icon' | 'place' | 'hasArrived' | 'dotRef'>) {
  return (
    <span
      ref={dotRef}
      aria-hidden="true"
      data-journey-dot=""
      className={`relative z-10 flex size-12 items-center justify-center rounded-full lg:size-16 ${dotLooks[place]} ${hasArrived ? 'about-dot-arrived' : ''}`}
    >
      {place === 'now' && (
        <span className="about-now-ring absolute -inset-1 rounded-full border-2 border-link" />
      )}
      {icon === null ? (
        <span className="font-heading type-heading">?</span>
      ) : (
        <AboutIcon name={icon} size={24} />
      )}
    </span>
  );
}

/**
 * The card's top line: the button that opens and closes the stop's words.
 *
 * @returns the button
 */
function StopButton(props: JourneyStopProps) {
  const { wordsId, when, title, place, isOpen, hereLabel, onToggle } = props;
  return (
    <button
      type="button"
      aria-expanded={isOpen}
      aria-controls={wordsId}
      onClick={onToggle}
      // Phones: label and "We are here" on the first line, title and chevron on the second.
      className="grid w-full grid-cols-[minmax(0,1fr)_auto_auto] items-center gap-x-3 gap-y-1 rounded-card p-4 text-left min-[600px]:flex min-[600px]:gap-4 min-[600px]:px-6 min-[600px]:py-5"
    >
      <span className="type-meta font-semibold text-link min-[600px]:min-w-28">{when}</span>
      <span className="col-start-1 row-start-2 min-w-0 flex-1 font-heading type-subheading text-ink-heading wrap-anywhere">
        {title}
      </span>
      {place === 'now' && (
        <span className="col-span-2 col-start-2 row-start-1 justify-self-end type-meta font-semibold text-link">
          {hereLabel}
        </span>
      )}
      <span
        className={`col-start-3 row-start-2 text-ink-heading transition-transform ${isOpen ? 'rotate-180' : ''}`}
      >
        <AboutIcon name="chevron" size={24} />
      </span>
    </button>
  );
}

/**
 * The stop's words, in a fold that opens smoothly; from 600 px they start under the title.
 *
 * @returns the fold
 */
function StopWords({ wordsId, words, isOpen }: JourneyStopProps) {
  return (
    <div id={wordsId} className="about-fold" data-open={isOpen}>
      <div className="flex min-h-0 gap-4 overflow-hidden px-4 min-[600px]:px-6">
        <span aria-hidden="true" className="hidden min-w-28 min-[600px]:block" />
        <p className="m-0 max-w-none pb-5 type-long text-ink">{words}</p>
      </div>
    </div>
  );
}

/**
 * The open end's card: nothing to unfold, its words always show.
 *
 * @returns the card
 */
function OpenEndCard({ when, title, words }: JourneyStopProps) {
  return (
    <div className="flex flex-col gap-1 rounded-card border-2 border-dashed border-hairline bg-surface-inner p-4 min-[600px]:flex-row min-[600px]:gap-4 min-[600px]:p-6">
      <span className="type-meta font-semibold text-link min-[600px]:min-w-28 min-[600px]:pt-1">
        {when}
      </span>
      <div className="flex min-w-0 flex-col gap-2">
        <span className="font-heading type-subheading text-ink-heading">{title}</span>
        <p className="m-0 max-w-none type-long text-ink">{words}</p>
      </div>
    </div>
  );
}

/**
 * Renders one stop.
 *
 * @returns the list item
 */
export function JourneyStop(props: JourneyStopProps) {
  const { icon, place, hasArrived, dotRef } = props;
  const cardLook = place === 'now' ? 'border-2 border-link bg-surface-inner' : 'box-surface';
  return (
    <li className="grid grid-cols-[48px_minmax(0,1fr)] items-start gap-3 lg:grid-cols-[64px_minmax(0,1fr)] lg:gap-6">
      <StopDot icon={icon} place={place} hasArrived={hasArrived} dotRef={dotRef} />
      {place === 'end' ? (
        <OpenEndCard {...props} />
      ) : (
        <div className={`rounded-card ${cardLook}`}>
          <StopButton {...props} />
          <StopWords {...props} />
        </div>
      )}
    </li>
  );
}
