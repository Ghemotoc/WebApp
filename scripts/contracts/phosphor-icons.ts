/**
 * Reads Phosphor's original icon files (S1-E16-63; Robert, 1 Jan 2027: Phosphor on the website and
 * on Android).
 *
 * What is different: our older icons are lines on a 24 px grid. Phosphor's are filled shapes on a
 * 256 grid, and a thicker icon is another file ("house-bold"), never a wider line.
 * How an icon says where it comes from: a comment `// Phosphor: house` just above its drawing names
 * the file in src/components/icons/phosphor/. Those files are unchanged copies of version 2.1.1.
 * Who calls it: scripts/contracts/app-icons.ts, when it reads the website's icon files.
 */
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

/** Where the unchanged copies of Phosphor's files live, with their license. */
export const phosphorFolder = 'src/components/icons/phosphor';

/** The width and height of Phosphor's drawing grid. */
export const phosphorGrid = 256;

/**
 * Finds the Phosphor file an icon says it comes from.
 *
 * @param part the source of one icon, its comments included.
 * @returns the file's name without `.svg`, such as "house-bold", or undefined for our own drawing.
 */
export function phosphorNameOf(part: string): string | undefined {
  return /^\s*\/\/ Phosphor: ([a-z0-9-]+)\s*$/m.exec(part)?.[1];
}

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
 * Checks that an icon's drawing is Phosphor's own, and gives back its shapes.
 *
 * @param root the repository root.
 * @param name the Phosphor file's name, without `.svg`.
 * @param written the path data that the website's icon file holds.
 * @returns the path data of Phosphor's file.
 * @throws Error when the file is missing, or when the drawing was changed.
 */
export function checkedPhosphorPaths(root: string, name: string, written: string[]): string[] {
  const file = join(root, phosphorFolder, `${name}.svg`);
  if (!existsSync(file))
    throw new Error(`Copy Phosphor's file ${name}.svg (version 2.1.1) to ${phosphorFolder}.`);
  const original = phosphorPathsOf(readFileSync(file, 'utf8'));
  if (original.join('\n') !== written.join('\n'))
    throw new Error(
      `The icon marked "Phosphor: ${name}" differs from ${phosphorFolder}/${name}.svg. Copy the paths from that file, unchanged.`,
    );
  return original;
}
