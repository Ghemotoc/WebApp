/**
 * Reads the two lists of the icons we use from Phosphor (S1-E16-63, S1-E16-67).
 *
 * What it reads, in src/components/icons/phosphor/: icon-sets.json (each icon of the website, its name
 * in Phosphor and its styles) and app-only-icons.json (what only the apps show).
 * Who calls it: phosphor-drawings.ts, which writes the website's drawings, and
 * scripts/contracts/app-icons.ts, which writes the apps' icons. So both come from the same lists.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

import { phosphorFolder, type IconWeight } from '../contracts/phosphor-icons';

/** One set of icons: what it is for, whether the apps draw it too, and its icons. */
export interface IconSet {
  about: string;
  forApps: boolean;
  /** True for a set too large to load whole: each icon gets a file of its own (S1-E20-28). */
  oneFilePerIcon?: boolean;
  /** Each icon: its name in Phosphor, then the styles that the website shows. */
  icons: Record<string, [string, ...IconWeight[]]>;
}

/**
 * Reads the list of the website's icons.
 *
 * @param root the repository root.
 * @returns each set by its name.
 * @throws Error when the file is missing or isn't JSON.
 */
export function readIconSets(root: string): Record<string, IconSet> {
  // The file is ours and the tests read every entry of it, so its shape is trusted here.
  return JSON.parse(readFileSync(join(root, phosphorFolder, 'icon-sets.json'), 'utf8')) as Record<
    string,
    IconSet
  >;
}

/**
 * Reads the list of the icons that only the apps show. They are not in a set, because every page
 * downloads the whole set it uses.
 *
 * @param root the repository root.
 * @returns each app icon: its name in Phosphor and its one style.
 * @throws Error when the file is missing or isn't JSON.
 */
export function readAppOnlyIcons(root: string): Record<string, [string, IconWeight]> {
  return JSON.parse(
    readFileSync(join(root, phosphorFolder, 'app-only-icons.json'), 'utf8'),
  ) as Record<string, [string, IconWeight]>;
}
