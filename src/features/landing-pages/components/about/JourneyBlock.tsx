/**
 * JourneyBlock: "The journey so far, and what's next" on the About us page (ABOUT-3, board v5.8;
 * Robert, 19 Dec 2026, 15:34-16:33 UTC): the thread from Robert writing at 14, through today's
 * Stage 1 ("We are here"), to Stages 2 to 7 and an open end ("Not written yet", a dashed "?").
 *
 * The thread is red up to today's stop and stops there (16:21 UTC), plum from today down to where
 * the visitor has scrolled, grey beyond, and dashed raspberry from the last stop to the open end.
 * Stops open one at a time: the first (age 14) is open when the page loads, and as the visitor
 * scrolls, each stop opens when its dot passes 60% of the screen, until they open one themselves;
 * from then on only their clicks change it. With less motion asked for, nothing opens on its own.
 * The section's id is the block's anchor, so the hero's "Follow the thread" lands here.
 * Who draws it: AboutBlockView. What it calls: parseStops(), useJourneyThread(), JourneyStop.
 */
import { useCallback, useRef, useState } from 'react';

import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { useJourneyThread, type JourneyThread } from '../../hooks/useJourneyThread';
import { landingBlockAnchor } from '../../lib/anchors';
import { parseStops, type AboutStop } from '../../lib/aboutLines';
import { wordsOf } from '../../lib/blocks';

import { AboutMotionStyles } from './AboutMotionStyles';
import { AboutSectionHeading } from './AboutSectionHeading';
import { JourneyStop, type JourneyStopPlace } from './JourneyStop';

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
 * One straight piece of the thread, drawn down the middle of the dots.
 *
 * @returns the piece, or null when it has no length
 */
function ThreadPiece({ from, to, look }: { from: number; to: number; look: string }) {
  if (to <= from) return null;
  return (
    <span
      aria-hidden="true"
      className={`absolute left-[22px] w-1 lg:left-[30px] ${look}`}
      style={{ top: from, height: to - from }}
    />
  );
}

/**
 * The thread's four pieces: grey under everything, red to today, plum to the scroll tip and
 * dashed to the open end.
 *
 * @returns the pieces
 */
function JourneyThreadLine({ thread }: { thread: JourneyThread | null }) {
  if (thread === null) return null;
  return (
    <>
      <ThreadPiece from={thread.start} to={thread.last} look="bg-hairline" />
      <ThreadPiece from={thread.start} to={thread.now} look="bg-link" />
      <ThreadPiece from={thread.now} to={thread.tip} look="bg-chip-on" />
      <ThreadPiece from={thread.last} to={thread.end} look="border-l-4 border-dashed border-link" />
    </>
  );
}

/**
 * Which stop is open, and how clicks and the scroll change it.
 *
 * @returns the open stop, a click handler and a scroll handler
 */
function useOpenStop() {
  const [openIndex, setOpenIndex] = useState<number | null>(0);
  // Once the visitor opens or closes a stop, the scroll stops choosing for them.
  const hasChosen = useRef(false);
  const toggle = useCallback((position: number) => {
    hasChosen.current = true;
    setOpenIndex((current) => (current === position ? null : position));
  }, []);
  const reach = useCallback((position: number) => {
    if (!hasChosen.current) setOpenIndex(position);
  }, []);
  return { openIndex, toggle, reach };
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
  const { openIndex, toggle, reach } = useOpenStop();
  const listRef = useRef<HTMLOListElement>(null);
  const dotRefs = useRef<(HTMLSpanElement | null)[]>([]);
  const thread = useJourneyThread({
    listRef,
    dotRefs,
    dotCount: shownStops.length,
    nowIndex,
    layoutKey: openIndex ?? -1,
    onReach: reach,
  });
  const anchor = landingBlockAnchor(block);
  const endIndex = endStop.title === '' ? -1 : stops.length;
  return (
    <section id={anchor} className="flex flex-col gap-10">
      <AboutMotionStyles />
      <AboutSectionHeading heading={words('heading')} intro={words('intro')} />
      <ol ref={listRef} className="relative m-0 flex list-none flex-col gap-4 p-0">
        <JourneyThreadLine thread={thread} />
        {shownStops.map((stop, position) => (
          <JourneyStop
            key={`${position}-${stop.title}`}
            wordsId={`${anchor}-stop-${position}`}
            icon={stop.icon}
            when={stop.when}
            title={stop.title}
            words={stop.words}
            place={position === endIndex ? 'end' : placeOf(position, markedNow)}
            isOpen={openIndex === position}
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
