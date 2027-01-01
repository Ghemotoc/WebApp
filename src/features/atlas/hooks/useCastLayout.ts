/**
 * useCastLayout: everything the relationship map draws, for the width its box has now (story
 * S1-E17-39).
 *
 * The box is measured, the cast is turned into faces and lines for that width, and the background
 * worker finds the places. While it works after a change of width, the old map stays.
 * Who calls it: CastDrawing. What it calls: castMapOf and makeCastLayout.
 */
import { useEffect, useMemo, useState, type RefObject } from 'react';

import type { CharacterRelationship, StoryCharacter } from '../api/characters';
import type { CastLayout, LayoutOrder } from '../lib/castLayout';
import { castMapOf, layoutOrderOf, type CastMap } from '../lib/castMap';
import { keptCastLayout, makeCastLayout } from '../lib/makeCastLayout';

/** A map with everybody's place. */
export interface PlacedCastMap extends CastMap, CastLayout {
  width: number;
}

/** The map gets a new layout only when its box grows or shrinks by this much, in pixels. */
const widthStep = 8;
/** The narrowest map, so a box that isn't on screen yet never asks for an impossible one. */
const narrowestMap = 240;

/** The width of the box, rounded down so a small change of size doesn't move everybody. */
function useBoxWidth(boxRef: RefObject<HTMLElement | null>): number | null {
  const [width, setWidth] = useState<number | null>(null);
  useEffect(() => {
    const box = boxRef.current;
    if (box === null) return undefined;
    const measure = () =>
      setWidth(Math.max(narrowestMap, Math.floor(box.clientWidth / widthStep) * widthStep));
    measure();
    if (typeof ResizeObserver === 'undefined') return undefined;
    const observer = new ResizeObserver(measure);
    observer.observe(box);
    return () => observer.disconnect();
  }, [boxRef]);
  return width;
}

/** The map without places, and what the layout needs to know of it. */
interface OrderedMap {
  map: CastMap;
  order: LayoutOrder;
}

/**
 * Places the cast in the box.
 *
 * @param boxRef - the box the map is drawn in
 * @param characters - the characters on the map
 * @param relationships - the story's relationships
 * @returns the map with everybody's place, or null while the first one is being worked out
 */
export function useCastLayout(
  boxRef: RefObject<HTMLElement | null>,
  characters: StoryCharacter[],
  relationships: CharacterRelationship[],
): PlacedCastMap | null {
  const width = useBoxWidth(boxRef);
  const [placed, setPlaced] = useState<PlacedCastMap | null>(null);
  // Step 1: the faces and lines for this width.
  const ordered = useMemo<OrderedMap | null>(() => {
    if (width === null) return null;
    const map = castMapOf(characters, relationships, width);
    return { map, order: layoutOrderOf(map, width) };
  }, [characters, relationships, width]);
  // Step 2: the places, kept from before or worked out in the background.
  useEffect(() => {
    if (ordered === null) return undefined;
    const { map, order } = ordered;
    const stopper = new AbortController();
    const show = (layout: CastLayout) => {
      if (!stopper.signal.aborted) setPlaced({ ...map, ...layout, width: order.width });
    };
    const kept = keptCastLayout(order);
    if (kept !== null) show(kept);
    else void makeCastLayout(order, stopper.signal).then(show);
    return () => stopper.abort();
  }, [ordered]);
  return placed;
}
