/**
 * Reads the list of the website's icons and Phosphor's original files (S1-E16-63).
 *
 * What it reads: src/components/icons/phosphor/icon-sets.json (which Phosphor file each icon comes
 * from, and in which weights) and the unchanged files beside it.
 * Who calls it: phosphor-drawings.ts, which writes the website's drawings, and
 * scripts/contracts/app-icons.ts, which writes the apps' icons. So both come from one list.
 */
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

import { phosphorFolder, phosphorPathsOf } from '../contracts/phosphor-icons';

/** Phosphor's weights that we use: lines, thicker lines for small icons, and filled for "on". */
export type IconWeight = 'regular' | 'bold' | 'fill';

/** One set of icons: what it is for, whether the apps draw it too, and its icons. */
export interface IconSet {
  about: string;
  forApps: boolean;
  /** Each icon: the name of Phosphor's file, then the weights that the website shows. */
  icons: Record<string, [string, ...IconWeight[]]>;
}

/**
 * Reads the list of icons.
 *
 * @param root the repository root.
 * @returns each set by its name.
 */
export function readIconSets(root: string): Record<string, IconSet> {
  // The file is ours and the tests read every entry of it, so its shape is trusted here.
  return JSON.parse(readFileSync(join(root, phosphorFolder, 'icon-sets.json'), 'utf8')) as Record<
    string,
    IconSet
  >;
}

/**
 * Gives the name of Phosphor's file for one weight: "house", "house-bold" or "house-fill".
 *
 * @returns the file's name without `.svg`.
 */
export function phosphorFileName(icon: string, weight: IconWeight): string {
  return weight === 'regular' ? icon : `${icon}-${weight}`;
}

/**
 * Reads the one shape of a Phosphor file.
 *
 * @param root the repository root.
 * @param fileName the file's name without `.svg`.
 * @returns its path data.
 * @throws Error when the file is missing or has more than one shape.
 */
export function phosphorPath(root: string, fileName: string): string {
  const file = join(root, phosphorFolder, `${fileName}.svg`);
  if (!existsSync(file))
    throw new Error(`Copy Phosphor's file ${fileName}.svg (version 2.1.1) to ${phosphorFolder}.`);
  const [path = '', ...others] = phosphorPathsOf(readFileSync(file, 'utf8'));
  if (others.length > 0) throw new Error(`${fileName}.svg has more than one shape.`);
  return path;
}
