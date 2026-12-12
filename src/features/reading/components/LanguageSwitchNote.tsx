/**
 * LanguageSwitchNote: "You stay on chapter 1. Your choice is remembered for this story.", told
 * to a screen reader right after a reader changed language with "Read in" (BOOKS B07, user story
 * 2.7). Since NEWLOOK-5b board B07 draws no note above the paper, so it is not shown.
 *
 * It also brings back the paragraph the reader was on (lib/languageSwitchPlace.ts): once the new
 * text is drawn, that paragraph is put at the top of the screen, under the bars, at once. The note is
 * a status (role="status"), so a screen reader hears it without losing its place.
 * It is fetched only after a change of language, so its text (the editions namespace) never
 * weighs on the reader's first download (S1-E4-01b).
 * Who uses it: ChapterReading, lazily, when languageSwitchFrom() finds a change in the
 * navigation's state.
 */
import { useEffect } from 'react';

import { blockAtOrBefore } from '../lib/languageSwitchPlace';
import { useEditionsTranslation } from '../registerEditionsTranslations';

import { chapterPhrase, type ChapterKindPlace } from '@/lib/chapter-kinds';

/**
 * How long, in milliseconds, to keep at it before giving up, whatever happens. The parts under the
 * text load after it, and until they are there the page can be too short to reach the paragraph:
 * on a slow computer that took longer than four seconds (CI, 6 Dec 2026: the reader stayed a few
 * paragraphs short), so the job waits up to ten, plus the hold after it (timeToHold). The reader
 * still takes over the moment they move.
 */
const mostTimeToTry = 15000;

/**
 * How long, in milliseconds, the paragraph is held in place after it first appears. The rest of
 * the page (the comments, the bars, the parts above and under the text) can still be drawing and
 * push it about well after the text itself is there, above all on a slow computer: a second and a
 * half was too short there (CI, 10 Dec 2026: something drawn above the text after the hold had
 * ended pushed the paragraph down, off the screen). Holding longer costs a reader nothing, because
 * the hold stops the moment they scroll, tap or press a key.
 */
const timeToHold = 5000;

/**
 * How long, in milliseconds, to wait for the paragraph itself before settling on the one before
 * it: a translation can have fewer paragraphs than the chapter the reader came from.
 */
const timeToAcceptEarlier = 3000;

/**
 * Whether a drawn block is the paragraph wanted (a block can cover several, from data-block to
 * data-block-end).
 *
 * @param element - the block found at or before the paragraph
 * @param wanted - the paragraph's number
 * @returns true when the block holds it
 */
function holdsParagraph(element: HTMLElement, wanted: number): boolean {
  const first = Number(element.dataset.block);
  const last = Number(element.dataset.blockEnd ?? element.dataset.block);
  return first <= wanted && wanted <= last;
}

/**
 * Whether the hold can start on this block: at once on the paragraph itself, on an earlier one
 * only once the paragraph has had time to appear.
 *
 * @param element - the block found at or before the paragraph
 * @param wanted - the paragraph's number
 * @param timeSoFar - milliseconds since the job started
 * @returns true when the hold starts now
 */
function holdStart(element: HTMLElement, wanted: number, timeSoFar: number): boolean {
  return holdsParagraph(element, wanted) || timeSoFar >= timeToAcceptEarlier;
}

/** How many frames in a row the paragraph must stay in place, after that, before the job is done. */
const framesToSettle = 10;

/**
 * Whether the job is done: held long enough, then still for a few frames.
 *
 * @param heldSince - when the hold started (performance.now()), or null when it hasn't yet
 * @param now - the time now, from performance.now()
 * @param framesInPlace - frames in a row the paragraph has stayed in its place
 * @returns true when the job can stop
 */
function hasSettled(heldSince: number | null, now: number, framesInPlace: number): boolean {
  if (heldSince === null) return false;
  return now - heldSince >= timeToHold && framesInPlace >= framesToSettle;
}

/** How far, in pixels, the paragraph may sit from its place and still count as there. */
const closeEnough = 4;

/** Space left above the paragraph for the bars at the top of the screen. */
const spaceForBars = 136;

/** Where the page should be scrolled, and whether the page is tall enough to get there. */
interface Place {
  /** The page's scroll position, in pixels. */
  top: number;
  /** False while the page is still too short to put the paragraph under the bars. */
  isReachable: boolean;
}

/**
 * Works out where the page should be scrolled so the paragraph sits under the bars.
 *
 * @param paragraph - the paragraph to bring back
 * @returns the scroll position, and whether the page can reach it yet
 */
function placeFor(paragraph: HTMLElement): Place {
  const wanted = paragraph.getBoundingClientRect().top + window.scrollY - spaceForBars;
  // While the rest of the page is still drawing, it can be too short to scroll that far: the
  // last screen is the closest for now (and at the end of a chapter it stays the closest).
  const furthest = Math.max(0, document.documentElement.scrollHeight - window.innerHeight);
  return {
    top: Math.max(0, Math.min(wanted, furthest)),
    isReachable: wanted <= furthest + closeEnough,
  };
}

/** Where the job stands while it keeps the paragraph in place. */
interface Hold {
  /** When to give up (performance.now()); a text drawn late pushes it back. */
  lastsUntil: number;
  /** The paragraph being held, or null before it is drawn. */
  paragraph: HTMLElement | null;
  /** When the hold started, or null when it hasn't yet. */
  foundAt: number | null;
  /** Frames in a row the paragraph has stayed in its place. */
  framesInPlace: number;
}

/**
 * Starts the hold again when the text on screen was swapped for another after it started: the
 * page of the language left behind can still be up for a moment, and the new paragraph needs its
 * own full hold (CI, 10 Dec 2026: the reader ended up at the top of the chapter).
 *
 * @param hold - where the job stands, changed in place
 * @param paragraph - the paragraph found on this frame
 * @param now - the time now, from performance.now()
 */
function followNewParagraph(hold: Hold, paragraph: HTMLElement, now: number) {
  if (paragraph === hold.paragraph) return;
  if (hold.paragraph !== null) hold.lastsUntil = Math.max(hold.lastsUntil, now + timeToHold + 1000);
  hold.paragraph = paragraph;
  hold.foundAt = null;
  hold.framesInPlace = 0;
}

/** What a reader does to scroll the page themselves. */
const readerScrollEvents = ['wheel', 'touchstart', 'keydown', 'pointerdown'] as const;

/**
 * Scrolls to the paragraph once it is drawn, then keeps it there while the page settles.
 *
 * The scroll is instant, not smooth: this puts the reader back where they were, like the
 * browser's own back button, and a smooth scroll can be cut short by anything else that moves
 * the page in the first moments (the rest of the chapter, the comments and the bars still
 * drawing). For five seconds afterwards (timeToHold) the paragraph is checked on every
 * frame and put back if the page moved under it (CI, 24 Nov 2026: the reader sometimes stayed
 * near the top of the chapter).
 * The moment the reader scrolls, taps or presses a key, the page is theirs and this stops.
 *
 * @param block - the paragraph's number, or null to stay at the top
 */
function useBackToParagraph(block: number | null) {
  useEffect(() => {
    if (block === null) return undefined;
    const startedAt = performance.now();
    const hold: Hold = {
      lastsUntil: startedAt + mostTimeToTry,
      paragraph: null,
      foundAt: null,
      framesInPlace: 0,
    };
    let frame = 0;
    /** One frame of the job: finds the paragraph, puts it back if it moved, and goes on or stops. */
    function keepParagraphInPlace() {
      if (block === null) return;
      const now = performance.now();
      const paragraph = blockAtOrBefore(block);
      // Step 1: the new text may still be drawing, so wait for it.
      if (paragraph === null) {
        if (now < hold.lastsUntil) frame = requestAnimationFrame(keepParagraphInPlace);
        return;
      }
      followNewParagraph(hold, paragraph, now);
      // The hold starts once the paragraph itself is drawn. An earlier one only counts after a
      // while, for a translation that is shorter than the chapter the reader came from (CI, 6 Dec
      // 2026: the job settled on an early paragraph while the rest of the text was still coming).
      hold.foundAt ??= holdStart(paragraph, block, now - startedAt) ? now : null;
      // Step 2: put the paragraph under the bars, unless it is already there. While the page is
      // still too short to reach it, it doesn't count as in place: what is drawn below makes room.
      const place = placeFor(paragraph);
      if (Math.abs(window.scrollY - place.top) > closeEnough) {
        window.scrollTo({ top: place.top, behavior: 'instant' });
        hold.framesInPlace = 0;
      } else if (place.isReachable) {
        hold.framesInPlace += 1;
      }
      // Step 3: done once it has been held for a while and has then stayed put for a few frames
      // (CI, 24 Nov 2026: the rest of the page moved the reader after an earlier, shorter job).
      const isSettled = hasSettled(hold.foundAt, now, hold.framesInPlace);
      if (!isSettled && now < hold.lastsUntil) {
        frame = requestAnimationFrame(keepParagraphInPlace);
      }
    }
    // The reader takes over as soon as they move the page themselves.
    function stop() {
      cancelAnimationFrame(frame);
    }
    for (const eventName of readerScrollEvents) {
      window.addEventListener(eventName, stop, { once: true, passive: true });
    }
    frame = requestAnimationFrame(keepParagraphInPlace);
    return () => {
      stop();
      for (const eventName of readerScrollEvents) window.removeEventListener(eventName, stop);
    };
  }, [block]);
}

/** What the note needs. */
export interface LanguageSwitchNoteProps {
  /** The chapter's kind and number, for "You stay on chapter n." or "on the prologue". */
  chapter: ChapterKindPlace;
  /** The paragraph to go back to, or null for the top of the chapter. */
  block: number | null;
}

/**
 * Renders the note and takes the reader back to their paragraph.
 *
 * @returns the information notice
 */
export function LanguageSwitchNote({ chapter, block }: LanguageSwitchNoteProps) {
  const { t } = useEditionsTranslation();
  useBackToParagraph(block);
  // NEWLOOK-5b, board B07: the new look draws no note above the paper (the open list already said
  // the chapter stays the same), so the words are for a screen reader only, which hears where it
  // is without losing its place.
  return (
    <div role="status" className="sr-only">
      {chapterPhrase(t, chapter, { numbered: 'staysOnChapter', named: 'staysOnChapterNamed' })}
    </div>
  );
}

export default LanguageSwitchNote;
