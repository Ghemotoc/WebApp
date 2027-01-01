/**
 * ForumIcon: the icon a forum or a space shows beside its name (S1-E20-28).
 *
 * Each of the 62 icons is a separate small download, so a page loads only the ones it shows
 * (story: "Together loads only the icons it shows"). A name that isn't one of the 62 (an older
 * page with a newer database) shows chats-circle. Decorative: the name beside it says what it is.
 * Who calls it: ForumIconTile, SpaceTile and the icon choice. What it calls: PhosphorIcon, with the
 * drawing generated from Phosphor's own file (regular style).
 */
import { useEffect, useState } from 'react';

import { defaultForumIcon, forumIconNames } from '@/lib/forumIcons';

import { PhosphorIcon, type IconProps } from './PhosphorIcon';

/**
 * One loader per icon, from the files `npm run icons:draw` writes (phosphor/forum/<name>.ts), so a
 * page downloads only the icons it shows.
 */
const drawings = import.meta.glob<string>('./phosphor/forum/*.ts', { import: 'default' });

/** Drawings already loaded, so a second row with the same icon shows it at once. */
const loaded = new Map<string, string>();

/**
 * Loads one drawing, once.
 *
 * @param name - the icon
 * @returns its path data, or the empty string when it can't be loaded
 */
async function loadDrawing(name: string): Promise<string> {
  const load = drawings[`./phosphor/forum/${name}.ts`];
  if (load === undefined) return '';
  const path = await load();
  loaded.set(name, path);
  return path;
}

/**
 * The drawing of an icon, loading it when it isn't in yet.
 *
 * @returns the path data, or undefined while it loads
 */
function useDrawing(name: string): string | undefined {
  const [path, setPath] = useState<string | undefined>(loaded.get(name));
  useEffect(() => {
    let isGone = false;
    // A failed download leaves the tile empty; the row's words still say what it is.
    loadDrawing(name).then(
      (drawing) => !isGone && setPath(drawing),
      () => !isGone && setPath(undefined),
    );
    return () => {
      isGone = true;
    };
  }, [name]);
  return loaded.get(name) ?? path;
}

/**
 * Draws the icon in the current text color.
 *
 * @param props.name - one of the 62 names
 * @param props.size - width and height in pixels
 * @returns the SVG element
 */
export function ForumIcon({ name, size = 22, ...iconProps }: IconProps & { name: string }) {
  const known = forumIconNames.includes(name) ? name : defaultForumIcon;
  const path = useDrawing(known);
  return <PhosphorIcon drawing={{ regular: path ?? '' }} size={size} {...iconProps} />;
}
