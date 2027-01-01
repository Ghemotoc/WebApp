/**
 * Reads the icon files of Phosphor's own package (S1-E16-63, S1-E16-67; Robert, 1 Jan 2027: Phosphor
 * on the website and on Android, in the style DESIGN chose).
 *
 * What is different: our older icons are lines on a 24 px grid. Phosphor's are filled shapes on a
 * 256 grid, and a thicker icon is another file ("house-bold"), never a wider line.
 * Where the files come from: the development package @phosphor-icons/core, at one exact version in
 * package.json. Only our commands read it, so no page and no app carries the package.
 * Who calls it: scripts/icons/phosphor-sets.ts.
 */
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

/** Where our list of icons, the drawings written from it and Phosphor's license live. */
export const phosphorFolder = 'src/components/icons/phosphor';

/** Where npm puts Phosphor's files: one folder for each style. */
export const phosphorPackageFolder = 'node_modules/@phosphor-icons/core/assets';

/** The width and height of Phosphor's drawing grid. */
export const phosphorGrid = 256;

/**
 * The three styles that we use (DESIGN, 1 Jan 2027): regular; bold for an icon under 20 px, where
 * thin lines disappear; fill for something that is on. Phosphor's other three are never used.
 */
export const iconWeights = ['regular', 'bold', 'fill'] as const;

/** One of the three styles that we use. */
export type IconWeight = (typeof iconWeights)[number];

/**
 * Reads the filled shapes of one Phosphor file.
 *
 * @param svg the file's text.
 * @returns the path data of each shape, in drawing order.
 * @throws Error when the file is not Phosphor's usual kind (filled paths on a 256 grid), so that an
 *   icon is never drawn half.
 */
export function phosphorPathsOf(svg: string): string[] {
  const start =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" fill="currentColor">';
  const paths = [...svg.matchAll(/<path d="([^"]+)"\/>/g)].map(([, pathData = '']) => pathData);
  // The file put together again from what was read has to be the file itself.
  const readAgain = `${start}${paths.map((pathData) => `<path d="${pathData}"/>`).join('')}</svg>`;
  if (paths.length === 0 || readAgain !== svg.trim())
    throw new Error('A Phosphor file is not made of filled paths on a 256 grid only.');
  return paths;
}

/**
 * Reads the one shape of an icon from Phosphor's package.
 *
 * @param root the repository root.
 * @param icon Phosphor's name for the icon, such as "house".
 * @param weight the style, as our list writes it.
 * @returns its path data.
 * @throws Error when the style isn't one of our three, when the package isn't installed, when
 *   Phosphor has no such icon, or when the file has more than one shape.
 */
export function phosphorPath(root: string, icon: string, weight: string): string {
  // Step 1: the style. The list is a JSON file, so TypeScript can't check it there.
  if (!iconWeights.some((each) => each === weight))
    throw new Error(
      `The icon "${icon}" asks for the style "${weight}". We only use ${iconWeights.join(', ')}.`,
    );
  // Step 2: the package and the file. Phosphor names a file "house", "house-bold" or "house-fill".
  if (!existsSync(join(root, phosphorPackageFolder)))
    throw new Error("Phosphor's package isn't installed. Run npm ci.");
  const fileName = weight === 'regular' ? icon : `${icon}-${weight}`;
  const file = join(root, phosphorPackageFolder, weight, `${fileName}.svg`);
  if (!existsSync(file))
    throw new Error(
      `Phosphor has no icon named "${icon}". Look up its name on phosphoricons.com and correct the list.`,
    );
  // Step 3: the shape.
  const [path = '', ...others] = phosphorPathsOf(readFileSync(file, 'utf8'));
  if (others.length > 0) throw new Error(`Phosphor's ${fileName}.svg has more than one shape.`);
  return path;
}
