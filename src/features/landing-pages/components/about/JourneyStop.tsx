/**
 * JourneyStop: one stop on the About us journey (ABOUT-3, board v5.8): a round dot on the thread
 * and an Isabelline card beside it. The card is a button that opens the stop's words; only one
 * stop is open at a time (JourneyBlock keeps which). Today's stop has a raspberry dot with a
 * pulsing ring, a white card with a 2 px raspberry edge and "We are here" beside its title (plain
 * text right by the chevron, no pill; Robert, 19 Dec 2026, 16:21 UTC). Stops already passed have
 * Revolver dots (violet at night), stops still to come white dots with the control edge, and the
 * open end a dashed raspberry dot with a "?".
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
function StopDot({ icon, place, dotRef }: Pick<JourneyStopProps, 'icon' | 'place' | 'dotRef'>) {
  return (
    <span
      ref={dotRef}
      aria-hidden="true"
      data-journey-dot=""
      className={`relative z-10 flex size-12 items-center justify-center rounded-full lg:size-16 ${dotLooks[place]}`}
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
 * Renders one stop.
 *
 * @returns the list item
 */
export function JourneyStop(props: JourneyStopProps) {
  const { wordsId, when, title, words, place, isOpen, hereLabel, onToggle } = props;
  const isNow = place === 'now';
  const cardLook = isNow ? 'border-2 border-link bg-surface-inner' : 'box-surface';
  return (
    <li className="grid grid-cols-[48px_minmax(0,1fr)] items-start gap-3 lg:grid-cols-[64px_minmax(0,1fr)] lg:gap-6">
      <StopDot icon={props.icon} place={place} dotRef={props.dotRef} />
      <div className={`rounded-card ${cardLook}`}>
        <button
          type="button"
          aria-expanded={isOpen}
          aria-controls={wordsId}
          onClick={onToggle}
          className="flex w-full flex-wrap items-center gap-x-4 gap-y-1 rounded-card p-4 text-left lg:px-6"
        >
          <span className="type-meta font-semibold text-link lg:min-w-28">{when}</span>
          <span className="m-0 flex-1 font-heading type-subheading text-ink-heading">{title}</span>
          {isNow && <span className="type-meta font-semibold text-link">{hereLabel}</span>}
          <span className={`text-ink-heading transition-transform ${isOpen ? 'rotate-180' : ''}`}>
            <AboutIcon name="chevron" size={20} />
          </span>
        </button>
        <p
          id={wordsId}
          hidden={!isOpen}
          className="m-0 max-w-none px-4 pb-4 type-long text-ink lg:px-6"
        >
          {words}
        </p>
      </div>
    </li>
  );
}
