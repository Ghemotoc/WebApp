/**
 * Turns the website's emblem and colour tokens into the Android app's launcher icon layers and
 * launch colours (APPS-2c add-on, asked for by APPS Android, 17 Dec 2026; ADR 0017: one source
 * of truth, never a hand-copied logo or colour).
 *
 * Who runs it: scripts/contracts/app-theme.ts, so `npm run apps:theme` writes these files and
 * `npm run apps:theme:check` (CI, job "checks") fails when they drift from their sources.
 * What it reads: the one `<path>` of public/brand/emblem-light.svg (the sleeping cat curled into
 * a G, bundle LOGO-2) and the day and night colours that app-theme.ts reads from tokens.css.
 * What it writes, into apps/kotlin/androidApp/src/main/res/ (the APPS Android folder; the files
 * are generated, the adaptive icon XML that uses them stays APPS Android's):
 * - drawable/ghemotoc_emblem.xml: the emblem alone, for the top of the tablet's menu.
 * - drawable/ic_notification.xml: the emblem small and in one colour, for the status bar
 *   (S1-E16-42). Its colour in the open notification is the day logo colour.
 * - drawable/ic_launcher_foreground.xml: the emblem in the day logo colour, on the 108 dp
 *   adaptive icon grid, scaled so every point of it sits inside the 66 dp safe circle that no
 *   launcher mask cuts (Android's adaptive icon rules).
 * - drawable/ic_launcher_monochrome.xml: the same shape for themed icons (Android 13+), where
 *   the launcher keeps only the shape and paints it in the wallpaper's colours.
 * - values/ghemotoc_launch_colors.xml and values-night/ghemotoc_launch_colors.xml: the launch
 *   screen's background (the page colour, --paper, by day and at night) and the icon's
 *   background (the day top bar colour, --nav-glass), which stays the same at night because a
 *   launcher icon doesn't change with the system's dark theme.
 * And for the iPad's menu (S1-E16-53), into the iPhone project's asset catalogue:
 * - ghemotoc.emblem.imageset: the emblem alone, which SwiftUI tints.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { iosAssetCatalog } from './app-icons';
import type { Rgba } from './app-theme';

/** The emblem the launcher icon draws: the website's light emblem, drawn in Revolver. */
export const emblemFile = 'public/brand/emblem-light.svg';

/** The Android app's resource folder (owned by APPS Android; these files are generated). */
export const androidResFolder = 'apps/kotlin/androidApp/src/main/res';

/** The adaptive icon grid and its safe circle, in dp (Android's adaptive icon rules). */
export const adaptiveIconSize = 108;
export const adaptiveIconSafeDiameter = 66;

/** The emblem's one path and the box it is drawn in. */
export type Emblem = {
  pathData: string;
  evenOdd: boolean;
  viewBoxWidth: number;
  viewBoxHeight: number;
};

/** How the emblem is placed on the icon grid: scaled first, then moved. */
export type EmblemPlacement = { scale: number; translateX: number; translateY: number };

/**
 * Reads the emblem's path, fill rule and view box from the SVG file.
 *
 * @param svg the SVG text.
 * @returns the emblem.
 * @throws Error when the file has no view box or not exactly one path, so a redrawn emblem with
 *   several shapes fails loudly here instead of losing parts in the app.
 */
export function readEmblem(svg: string): Emblem {
  const viewBox = /viewBox="0 0 ([\d.]+) ([\d.]+)"/.exec(svg);
  const paths = svg.match(/<path\b[^>]*>/g) ?? [];
  if (!viewBox || paths.length !== 1)
    throw new Error(`${emblemFile} must have a view box from 0 0 and exactly one path.`);
  const pathElement = paths[0] as string;
  const pathData = / d="([^"]+)"/.exec(pathElement)?.[1];
  if (!pathData) throw new Error(`The path in ${emblemFile} has no d attribute.`);
  return {
    pathData,
    evenOdd: /fill-rule="evenodd"/.test(pathElement),
    viewBoxWidth: Number(viewBox[1]),
    viewBoxHeight: Number(viewBox[2]),
  };
}

/**
 * Works out how to fit the emblem inside the safe circle, centred on the icon grid.
 *
 * Every number in the path is an end point or a control point (the emblem uses only absolute
 * M, C, L and Z), and a Bézier curve stays inside the shape its points span. So when every point
 * lies inside the circle, the whole drawing does, whatever mask the launcher uses.
 *
 * @param emblem the emblem.
 * @returns the scale and the move, in dp.
 * @throws Error when the path uses relative or arc commands, which this check can't read.
 */
export function placeEmblem(emblem: Emblem): EmblemPlacement {
  if (/[^MCLZ\d\s.,-]/.test(emblem.pathData))
    throw new Error(`${emblemFile} must use only absolute M, C, L and Z commands.`);
  // Step 1: the furthest point from the view box's centre sets the scale.
  const numbers = (emblem.pathData.match(/-?\d*\.?\d+/g) ?? []).map(Number);
  const centreX = emblem.viewBoxWidth / 2;
  const centreY = emblem.viewBoxHeight / 2;
  let furthest = 0;
  for (let index = 0; index + 1 < numbers.length; index += 2) {
    const distance = Math.hypot(
      (numbers[index] as number) - centreX,
      (numbers[index + 1] as number) - centreY,
    );
    furthest = Math.max(furthest, distance);
  }
  const scale = adaptiveIconSafeDiameter / 2 / furthest;
  // Step 2: move the scaled centre onto the grid's centre.
  const gridCentre = adaptiveIconSize / 2;
  return {
    scale,
    translateX: gridCentre - centreX * scale,
    translateY: gridCentre - centreY * scale,
  };
}

/**
 * Writes a colour as an Android colour resource value: #RRGGBB, or #AARRGGBB when see-through.
 *
 * @returns the value.
 */
export function androidColour(colour: Rgba): string {
  const byte = (value: number) => Math.round(value).toString(16).padStart(2, '0').toUpperCase();
  const alpha = colour.alpha < 1 ? byte(colour.alpha * 255) : '';
  return `#${alpha}${byte(colour.red)}${byte(colour.green)}${byte(colour.blue)}`;
}

/** Rounds a number for the XML, so the file stays the same on every machine. */
function fixed(value: number): string {
  return Number(value.toFixed(6)).toString();
}

/**
 * Writes the emblem as an Android vector drawable on the adaptive icon grid.
 *
 * @param emblem the emblem.
 * @param fillColour the Android colour to paint it in.
 * @param purpose one line for the file's header comment.
 * @returns the drawable XML.
 */
export function emblemDrawable(emblem: Emblem, fillColour: string, purpose: string): string {
  const placement = placeEmblem(emblem);
  const size = String(adaptiveIconSize);
  const fillType = emblem.evenOdd ? 'evenOdd' : 'nonZero';
  return [
    '<?xml version="1.0" encoding="utf-8"?>',
    `<!-- Generated by scripts/contracts/app-launcher.ts from ${emblemFile}. ${purpose} Don't edit: change the emblem or tokens.css and run npm run apps:theme. -->`,
    '<vector xmlns:android="http://schemas.android.com/apk/res/android"',
    `    android:width="${size}dp"`,
    `    android:height="${size}dp"`,
    `    android:viewportWidth="${size}"`,
    `    android:viewportHeight="${size}">`,
    '    <group',
    `        android:scaleX="${fixed(placement.scale)}"`,
    `        android:scaleY="${fixed(placement.scale)}"`,
    `        android:translateX="${fixed(placement.translateX)}"`,
    `        android:translateY="${fixed(placement.translateY)}">`,
    '        <path',
    `            android:fillColor="${fillColour}"`,
    `            android:fillType="${fillType}"`,
    `            android:pathData="${emblem.pathData}" />`,
    '    </group>',
    '</vector>',
    '',
  ].join('\n');
}

/** What Xcode reads about the emblem: a shape it may scale and SwiftUI may tint. */
const emblemImageContents = `${JSON.stringify(
  {
    images: [{ filename: 'emblem.svg', idiom: 'universal' }],
    info: { author: 'xcode', version: 1 },
    properties: {
      'preserves-vector-representation': true,
      'template-rendering-intent': 'template',
    },
  },
  null,
  2,
)}\n`;

/**
 * Writes the emblem as a plain SVG for the top of the iPad's menu.
 *
 * @param emblem the emblem.
 * @returns the SVG file's text.
 */
export function emblemSvg(emblem: Emblem): string {
  const fillRule = emblem.evenOdd ? 'evenodd' : 'nonzero';
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${emblem.viewBoxWidth}" height="${emblem.viewBoxHeight}" viewBox="0 0 ${emblem.viewBoxWidth} ${emblem.viewBoxHeight}"><path fill="#000" fill-rule="${fillRule}" d="${emblem.pathData}"/></svg>\n`;
}

/**
 * Writes the emblem alone, in its own box, for the top of the tablet's menu (S1-E16-18g). The app tints
 * it: dark by day, light at night.
 *
 * @param emblem the emblem.
 * @returns the drawable's XML.
 */
export function menuEmblemDrawable(emblem: Emblem): string {
  return [
    '<?xml version="1.0" encoding="utf-8"?>',
    `<!-- Generated by scripts/contracts/app-launcher.ts from ${emblemFile}. The cat in the tablet's menu, tinted by the app. Don't edit: change the emblem and run npm run apps:theme. -->`,
    '<vector xmlns:android="http://schemas.android.com/apk/res/android"',
    `    android:width="${emblem.viewBoxWidth}dp"`,
    `    android:height="${emblem.viewBoxHeight}dp"`,
    `    android:viewportWidth="${emblem.viewBoxWidth}"`,
    `    android:viewportHeight="${emblem.viewBoxHeight}">`,
    '    <path',
    '        android:fillColor="#FF000000"',
    `        android:fillType="${emblem.evenOdd ? 'evenOdd' : 'nonZero'}"`,
    `        android:pathData="${emblem.pathData}" />`,
    '</vector>',
    '',
  ].join('\n');
}

/** The size of a notification's icon and the clear edge around its drawing, in dp (Android's rules). */
const notificationIconSize = 24;
const notificationIconEdge = 1;

/**
 * Writes the emblem as the icon in the status bar, where Android keeps only the shape (S1-E16-42).
 *
 * @param emblem the emblem.
 * @returns the drawable's XML.
 */
export function notificationDrawable(emblem: Emblem): string {
  // The longer side fills the box up to the clear edge; the drawing stands in the middle.
  const room = notificationIconSize - 2 * notificationIconEdge;
  const scale = room / Math.max(emblem.viewBoxWidth, emblem.viewBoxHeight);
  const moveX = (notificationIconSize - emblem.viewBoxWidth * scale) / 2;
  const moveY = (notificationIconSize - emblem.viewBoxHeight * scale) / 2;
  return [
    '<?xml version="1.0" encoding="utf-8"?>',
    `<!-- Generated by scripts/contracts/app-launcher.ts from ${emblemFile}. The icon of a notification. Don't edit: change the emblem and run npm run apps:theme. -->`,
    '<vector xmlns:android="http://schemas.android.com/apk/res/android"',
    `    android:width="${notificationIconSize}dp"`,
    `    android:height="${notificationIconSize}dp"`,
    `    android:viewportWidth="${notificationIconSize}"`,
    `    android:viewportHeight="${notificationIconSize}">`,
    '    <group',
    `        android:scaleX="${fixed(scale)}"`,
    `        android:scaleY="${fixed(scale)}"`,
    `        android:translateX="${fixed(moveX)}"`,
    `        android:translateY="${fixed(moveY)}">`,
    '        <path',
    '            android:fillColor="#FFFFFFFF"',
    `            android:fillType="${emblem.evenOdd ? 'evenOdd' : 'nonZero'}"`,
    `            android:pathData="${emblem.pathData}" />`,
    '    </group>',
    '</vector>',
    '',
  ].join('\n');
}

/**
 * Writes one launch colours file.
 *
 * @param colours resource name to colour, in the order they are written.
 * @param when "by day" or "at night", for the header comment.
 * @returns the resources XML.
 */
export function launchColoursFile(colours: [string, string][], when: string): string {
  const lines = colours.map(([name, value]) => `    <color name="${name}">${value}</color>`);
  return [
    '<?xml version="1.0" encoding="utf-8"?>',
    `<!-- Generated by scripts/contracts/app-launcher.ts from src/styles/tokens.css (${when}). Don't edit: change the tokens and run npm run apps:theme. -->`,
    '<resources>',
    ...lines,
    '</resources>',
    '',
  ].join('\n');
}

/**
 * Picks a colour token, failing with a plain message when the tokens file lost it.
 *
 * @returns the colour.
 * @throws Error when the token is missing.
 */
function requiredColour(colours: Map<string, Rgba>, token: string): Rgba {
  const colour = colours.get(token);
  if (!colour) throw new Error(`The Android launcher needs the colour token --${token}.`);
  return colour;
}

/**
 * Works out every generated launcher file.
 *
 * @param root the repository root.
 * @param day the day colours, from app-theme.ts.
 * @param night the night colours, from app-theme.ts.
 * @returns a map from path (relative to the root) to contents.
 */
export function buildLauncherFiles(
  root: string,
  day: Map<string, Rgba>,
  night: Map<string, Rgba>,
): Map<string, string> {
  const emblem = readEmblem(readFileSync(join(root, emblemFile), 'utf8'));
  const logo = androidColour(requiredColour(day, 'logo'));
  const iconBackground = androidColour(requiredColour(day, 'nav-glass'));
  const dayPage = androidColour(requiredColour(day, 'paper'));
  const nightPage = androidColour(requiredColour(night, 'paper'));
  return new Map([
    [
      `${androidResFolder}/drawable/ic_launcher_foreground.xml`,
      emblemDrawable(emblem, logo, 'The launcher icon foreground, in the day logo colour.'),
    ],
    [
      `${androidResFolder}/drawable/ic_launcher_monochrome.xml`,
      // Themed icons keep only the shape; the launcher picks the colour.
      emblemDrawable(emblem, '#FF000000', 'The themed (monochrome) launcher icon.'),
    ],
    [`${androidResFolder}/drawable/ghemotoc_emblem.xml`, menuEmblemDrawable(emblem)],
    [`${androidResFolder}/drawable/ic_notification.xml`, notificationDrawable(emblem)],
    [`${iosAssetCatalog}/ghemotoc.emblem.imageset/Contents.json`, emblemImageContents],
    [`${iosAssetCatalog}/ghemotoc.emblem.imageset/emblem.svg`, emblemSvg(emblem)],
    [
      `${androidResFolder}/values/ghemotoc_launch_colors.xml`,
      launchColoursFile(
        [
          ['ghemotoc_launch_background', dayPage],
          ['ghemotoc_icon_background', iconBackground],
          ['ghemotoc_notification', logo],
        ],
        'by day',
      ),
    ],
    [
      `${androidResFolder}/values-night/ghemotoc_launch_colors.xml`,
      launchColoursFile([['ghemotoc_launch_background', nightPage]], 'at night'),
    ],
  ]);
}
