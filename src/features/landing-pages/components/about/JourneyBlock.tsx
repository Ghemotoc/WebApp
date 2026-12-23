/**
 * JourneyBlock: "The journey so far, and what's next" on the About us page (ABOUT-3, board v5.8;
 * Robert, 19 Dec 2026, 15:34-16:33 UTC): the thread from Robert writing at 14, through today's
 * Stage 1 ("We are here"), to Stages 2 to 7 and an open end ("Not written yet", a dashed "?").
 *
 * The thread glides down as the visitor scrolls (JourneyThreadLine), and each stop's words unfold
 * when the line reaches its dot, one stop after the other; opened stops stay open (Robert, 22 Dec
 * 2026, 20:33 UTC). Stops already scrolled past open at once, and the journey plays again on every
 * visit (20:45 UTC). With less motion asked for, nothing opens on its own.
 * The section's id is the block's anchor, so the hero's "Follow the thread" lands here.
 * Who draws it: AboutBlockView. What it calls: parseStops(), useJourneyStops(), JourneyThreadLine
 * and JourneyStop.
 */
import { useRef } from 'react';

import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { useJourneyStops } from '../../hooks/useJourneyStops';
import { landingBlockAnchor } from '../../lib/anchors';
import { parseStops, type AboutStop } from '../../lib/aboutLines';
import { wordsOf } from '../../lib/blocks';

import { AboutMotionStyles } from './AboutMotionStyles';
import { AboutSectionHeading } from './AboutSectionHeading';
import { JourneyStop, type JourneyStopPlace } from './JourneyStop';
import { JourneyThreadLine } from './JourneyThreadLine';

/** What the section needs. */
interface JourneyBlockProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/**
 * Where a stop sits against today's stop.
 *
 * @param position - the stop's place
 * @param nowIndex - today's place, or -1 when no stop is today's
 * @returns past, now or future
 */
function placeOf(position: number, nowIndex: number): JourneyStopPlace {
  if (nowIndex < 0) return 'future';
  if (position < nowIndex) return 'past';
  if (position === nowIndex) return 'now';
  return 'future';
}

/**
 * Renders the section.
 *
 * @returns the section
 */
export function JourneyBlock({ block, language }: JourneyBlockProps) {
  const words = (field: string) => wordsOf(block, language, field);
  const stops: AboutStop[] = parseStops(words('stops'));
  // Today's stop; with none marked every stop looks still to come and the red part has no length.
  const markedNow = stops.findIndex((stop) => stop.isNow);
  const nowIndex = Math.max(markedNow, 0);
  // The open end is drawn as one more stop after the last one, when staff gave it a title.
  const endStop = {
    icon: null,
    when: words('end_when'),
    title: words('end_title'),
    words: words('end_words'),
    isNow: false,
  };
  const shownStops = endStop.title === '' ? stops : [...stops, endStop];
  const { stops: shown, toggle, ...glideEvents } = useJourneyStops();
  const listRef = useRef<HTMLOListElement>(null);
  const dotRefs = useRef<(HTMLSpanElement | null)[]>([]);
  const anchor = landingBlockAnchor(block);
  const endIndex = endStop.title === '' ? -1 : stops.length;
  return (
    <section id={anchor} className="flex flex-col gap-10">
      <AboutMotionStyles />
      <AboutSectionHeading heading={words('heading')} intro={words('intro')} />
      <ol ref={listRef} className="relative m-0 flex list-none flex-col gap-4 p-0">
        <JourneyThreadLine
          listRef={listRef}
          dotRefs={dotRefs}
          stopCount={stops.length}
          nowIndex={nowIndex}
          {...glideEvents}
        />
        {shownStops.map((stop, position) => (
          <JourneyStop
            key={`${position}-${stop.title}`}
            wordsId={`${anchor}-stop-${position}`}
            icon={stop.icon}
            when={stop.when}
            title={stop.title}
            words={stop.words}
            place={position === endIndex ? 'end' : placeOf(position, markedNow)}
            isOpen={shown.open.has(position)}
            hasArrived={shown.arrived.has(position)}
            hereLabel={words('here_label')}
            dotRef={(dot) => {
              dotRefs.current[position] = dot;
            }}
            onToggle={() => toggle(position)}
          />
        ))}
      </ol>
    </section>
  );
}
