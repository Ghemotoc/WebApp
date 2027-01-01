/**
 * Turns the website's line icons into the apps' icons (APPS-2c, ADR 0017; CLAUDE.md rule 16: the
 * apps draw the same line icons, generated from the same SVG drawings).
 *
 * Who runs it: scripts/contracts/app-theme.ts, which `npm run apps:theme` and
 * `npm run apps:theme:check` (CI, job "checks") call, so the apps never drift from the website.
 * What it reads: CrossIcon.tsx and the `drawings` of NavIcon.tsx, ActionIcon.tsx, MoodIcon.tsx and
 * appOnlyIcons.tsx (24 px grid, 1.8 px round strokes; a `<g fill="currentColor" stroke="none">` group is
 * filled dots). An icon marked `// Phosphor: house` is a filled shape on a 256 grid instead
 * (S1-E16-63, ./phosphor-icons.ts). Both kinds may stand in one file. It also reads the six reactions of ReactionIcon.tsx (S1-E16-36), which are plain path data.
 * What it gives back: the Kotlin file `GhemotocIcons.kt` (one ImageVector per icon, drawn in the
 * colour Compose's Icon tints it with) and the iPhone tab bar's vector image sets
 * (`ghemotoc.<name>.imageset`, template rendering, so iOS colours them like system symbols).
 * StaffMenuIcon is never read: staff stay on the website (Robert, 1 Dec 2026).
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { checkedPhosphorPaths, phosphorGrid, phosphorNameOf } from './phosphor-icons';

/**
 * The icon files the apps share, in order: on a name clash the first file wins. So an icon in
 * appOnlyIcons.tsx replaces the website's for the apps, and the nav set wins over the rest.
 */
export const iconSources: readonly string[] = [
  // S1-E16-33: what only the apps draw, so that the website's pages stay as small as they are.
  'src/components/icons/appOnlyIcons.tsx',
  'src/components/icons/NavIcon.tsx',
  'src/components/icons/ActionIcon.tsx',
  // MOODS-1: the twelve moods' line icons (moodSad, moodCosy…), for the apps' mood chips.
  'src/components/icons/MoodIcon.tsx',
];

/**
 * Icons that have a file of their own on the website, by the name the apps give them: the cross that
 * closes a window (S1-E16-17c).
 */
export const singleIconFiles: Readonly<Record<string, string>> = {
  close: 'src/components/icons/CrossIcon.tsx',
};

/** Where the website keeps the drawings of the reactions to a comment (S1-E6-02, S1-E16-36). */
export const reactionIconFile = 'src/features/comments/components/ReactionIcon.tsx';

/** App names for website icons, where the apps use another word (the Profile tab is a person). */
export const iconAliases: Readonly<Record<string, string>> = { profile: 'person' };

/**
 * The icons SwiftUI draws itself, written as image sets: the iPhone's tab bar and the iPad's menu
 * (board X38), then the buttons a page puts into Apple's own bar (S1-E16-56).
 */
export const iosTabIcons: readonly string[] = [
  'home',
  'library',
  'write',
  'profile',
  'search',
  'messages',
  'people',
  'share',
  'more',
  'plus',
  'flag',
];

/** Where the iPhone shell's asset catalogue lives. */
export const iosAssetCatalog = 'apps/kotlin/iosApp/iosApp/Assets.xcassets';

/** Where the generated Kotlin icons go. */
export const kotlinIconsFile =
  'apps/kotlin/shared/ui/src/commonMain/kotlin/tech/ghemotoc/ui/theme/GhemotocIcons.kt';

/**
 * The companies' own logos the apps show on "Continue with …" (APPS-SOCIAL-1), as files in
 * src/assets/brands. Their shapes and colours are never changed (DoD, third-party buttons).
 */
export const brandLogos: readonly string[] = ['google', 'apple'];

/** Where the generated logos go. */
export const kotlinLogosFile =
  'apps/kotlin/shared/ui/src/commonMain/kotlin/tech/ghemotoc/ui/theme/GhemotocBrandLogos.kt';

/**
 * One shape of an icon as SVG path data: a line (stroked) or a dot (filled). `grid` stands only on
 * Phosphor's shapes, which are drawn 256 wide; every other shape is drawn 24 wide.
 */
export type IconShape = { pathData: string; filled: boolean; grid?: typeof phosphorGrid };

/**
 * Reads one attribute of an SVG element written in JSX.
 *
 * @param element the element's source, such as `<circle cx="9" cy="6" r="1.3" />`.
 * @param name the attribute's name.
 * @returns its number value, or 0 when it is missing.
 */
function numberAttribute(element: string, name: string): number {
  const match = new RegExp(`\\s${name}="([^"]*)"`).exec(element);
  return match ? Number(match[1]) : 0;
}

/**
 * Turns a circle into path data: two half-circle arcs.
 *
 * @returns path data for the circle.
 */
export function circlePath(centreX: number, centreY: number, radius: number): string {
  const diameter = radius * 2;
  return `M${centreX - radius} ${centreY}a${radius} ${radius} 0 1 0 ${diameter} 0a${radius} ${radius} 0 1 0 ${-diameter} 0z`;
}

/**
 * Turns a rectangle with optional round corners into path data.
 *
 * @param element the `<rect … />` source.
 * @returns path data for the rectangle.
 */
export function rectanglePath(element: string): string {
  const x = numberAttribute(element, 'x');
  const y = numberAttribute(element, 'y');
  const width = numberAttribute(element, 'width');
  const height = numberAttribute(element, 'height');
  const corner = numberAttribute(element, 'rx');
  if (corner === 0) return `M${x} ${y}h${width}v${height}h${-width}z`;
  // Straight sides shortened by the corner, each corner a quarter arc.
  const arc = (dx: number, dy: number) => `a${corner} ${corner} 0 0 1 ${dx} ${dy}`;
  return [
    `M${x + corner} ${y}h${width - 2 * corner}`,
    arc(corner, corner),
    `v${height - 2 * corner}`,
    arc(-corner, corner),
    `h${-(width - 2 * corner)}`,
    arc(-corner, -corner),
    `v${-(height - 2 * corner)}`,
    arc(corner, -corner),
    'z',
  ].join('');
}

/**
 * Turns one SVG element into path data.
 *
 * @param element the element's source.
 * @returns path data, or undefined for an element that draws nothing (a group's tags).
 * @throws Error for a kind of element the generator doesn't know yet.
 */
export function elementPath(element: string): string | undefined {
  const kind = /^<(\w+)/.exec(element)?.[1] ?? '';
  if (kind === 'path') return /\sd="([^"]*)"/.exec(element)?.[1];
  if (kind === 'circle') {
    return circlePath(
      numberAttribute(element, 'cx'),
      numberAttribute(element, 'cy'),
      numberAttribute(element, 'r'),
    );
  }
  if (kind === 'rect') return rectanglePath(element);
  if (kind === 'g') return undefined;
  throw new Error(
    `The icon generator can't draw <${kind}> yet: add it to scripts/contracts/app-icons.ts.`,
  );
}

/**
 * Reads the shapes of one icon's drawing.
 *
 * @param drawing the JSX between `name: (` and the next icon.
 * @returns the shapes in drawing order.
 */
export function drawingShapes(drawing: string): IconShape[] {
  const shapes: IconShape[] = [];
  let filled = false;
  // Step 1: walk the tags in order; a `<g fill="currentColor">` group fills what is inside it.
  for (const tag of drawing.match(/<\/?\w+[^>]*>/g) ?? []) {
    if (tag.startsWith('<g')) filled = /fill="currentColor"/.test(tag);
    if (tag === '</g>') filled = false;
    if (tag.startsWith('</')) continue;
    // Step 2: every drawing element becomes path data.
    const pathData = elementPath(tag);
    if (pathData) shapes.push({ pathData, filled });
  }
  return shapes;
}

/**
 * Turns the shapes of an icon that is marked as Phosphor's into filled shapes on Phosphor's grid.
 *
 * @param root the repository root.
 * @param original the name of Phosphor's file, without `.svg`.
 * @param written the shapes as the website's icon file holds them.
 * @returns the shapes of Phosphor's file.
 * @throws Error when the drawing isn't Phosphor's own.
 */
function phosphorShapes(root: string, original: string, written: IconShape[]): IconShape[] {
  const pathData = written.map((shape) => shape.pathData);
  return checkedPhosphorPaths(root, original, pathData).map((path) => ({
    pathData: path,
    filled: true,
    grid: phosphorGrid,
  }));
}

/**
 * Reads every icon of one icon file.
 *
 * @param source the TSX file's text.
 * @param root the repository root, where Phosphor's files are looked up.
 * @returns each icon's name and shapes, in file order.
 * @throws Error when an icon marked as Phosphor's differs from Phosphor's file.
 */
export function iconsOfFile(source: string, root: string): Map<string, IconShape[]> {
  const start = source.indexOf('const drawings = {');
  const end = source.indexOf('} as const;', start);
  const body = source.slice(start, end);
  const icons = new Map<string, IconShape[]>();
  // Each icon starts on a line `  name: ` at two spaces; its drawing runs to the next one.
  const pieces = body.split(/^ {2}(?=\w+: )/m);
  for (const [index, part] of pieces.entries()) {
    // What stands before the first icon is not an icon.
    if (index === 0) continue;
    const name = /^(\w+): /.exec(part)?.[1] ?? '';
    const shapes = drawingShapes(part.replace(/^\s*\/\/.*$/gm, ''));
    // The line above an icon is the last line of the piece before it.
    const lineAbove = (pieces[index - 1] ?? '').trimEnd().split('\n').at(-1) ?? '';
    const original = phosphorNameOf(lineAbove);
    icons.set(name, original ? phosphorShapes(root, original, shapes) : shapes);
  }
  return icons;
}

/**
 * Reads the reactions' icons: `reactionPaths` names one path for each kind, and the faces share an
 * outline and the eyes through constants above it.
 *
 * @param source the text of ReactionIcon.tsx.
 * @param root the repository root, where Phosphor's files are looked up.
 * @returns the icons as reactionHeart, reactionFire and so on, in file order.
 * @throws Error when the file has no reaction the generator can read, or when a reaction marked as
 *   Phosphor's differs from Phosphor's file.
 */
export function reactionIconsOf(source: string, root: string): Map<string, IconShape[]> {
  // Step 1: the parts several faces share, by the name of their constant.
  const sharedParts = new Map<string, string>();
  for (const [, name = '', pathData = ''] of source.matchAll(/^const (\w+) = '([^']+)';/gm)) {
    sharedParts.set(name, pathData);
  }
  // Step 2: each kind's path, with the shared parts put in.
  const start = source.indexOf('const reactionPaths');
  const body = source.slice(start, source.indexOf('};', start));
  const icons = new Map<string, IconShape[]>();
  // A reaction may have the line `// Phosphor: heart` above it.
  const reactions = body.matchAll(/^((?: {2}\/\/.*\n)?) {2}(\w+):\s+['`]([^'`]+)['`],/gm);
  for (const [, lineAbove = '', kind = '', written = ''] of reactions) {
    const pathData = written.replace(/\$\{(\w+)\}/g, (_, name: string) => {
      const part = sharedParts.get(name);
      if (!part) throw new Error(`The reaction ${kind} uses ${name}, which isn't in the file.`);
      return part;
    });
    const shapes = [{ pathData, filled: false }];
    const original = phosphorNameOf(lineAbove);
    icons.set(
      `reaction${kotlinIconName(kind)}`,
      original ? phosphorShapes(root, original, shapes) : shapes,
    );
  }
  if (icons.size === 0) throw new Error(`No reaction could be read from ${reactionIconFile}.`);
  return icons;
}

/**
 * Reads every app icon from the icon files, with the aliases added.
 *
 * @param root the repository root.
 * @returns icon names, sorted, and their shapes.
 */
export function readAppIcons(root: string): Map<string, IconShape[]> {
  const icons = new Map<string, IconShape[]>();
  for (const file of iconSources) {
    for (const [name, shapes] of iconsOfFile(readFileSync(join(root, file), 'utf8'), root)) {
      if (!icons.has(name)) icons.set(name, shapes);
    }
  }
  for (const [name, file] of Object.entries(singleIconFiles)) {
    // The drawing is all there is inside the file's one <svg>.
    const source = readFileSync(join(root, file), 'utf8');
    const drawing = source.slice(source.indexOf('{...svgProps}'), source.indexOf('</svg>'));
    const shapes = drawingShapes(drawing);
    const original = phosphorNameOf(source);
    icons.set(name, original ? phosphorShapes(root, original, shapes) : shapes);
  }
  for (const [name, shapes] of reactionIconsOf(
    readFileSync(join(root, reactionIconFile), 'utf8'),
    root,
  )) {
    icons.set(name, shapes);
  }
  for (const [alias, original] of Object.entries(iconAliases)) {
    const shapes = icons.get(original);
    if (!shapes)
      throw new Error(`The icon alias ${alias} points at ${original}, which no icon file draws.`);
    icons.set(alias, shapes);
  }
  return new Map([...icons].sort(([first], [second]) => first.localeCompare(second)));
}

/**
 * Makes a Kotlin property name from an icon name: openBook becomes OpenBook.
 *
 * @returns the name with a capital first letter.
 */
export function kotlinIconName(name: string): string {
  return name.charAt(0).toUpperCase() + name.slice(1);
}

/** The start of GhemotocIcons.kt: imports and the helper that builds one icon. */
const kotlinIconsHeader: readonly string[] = [
  "// Generated by scripts/contracts/app-icons.ts from src/components/icons (APPS-2c). Don't edit:",
  "// change the website's icon and run npm run apps:theme.",
  'package tech.ghemotoc.ui.theme',
  '',
  'import androidx.compose.ui.graphics.Color',
  'import androidx.compose.ui.graphics.SolidColor',
  'import androidx.compose.ui.graphics.StrokeCap',
  'import androidx.compose.ui.graphics.StrokeJoin',
  'import androidx.compose.ui.graphics.vector.ImageVector',
  'import androidx.compose.ui.graphics.vector.addPathNodes',
  'import androidx.compose.ui.unit.dp',
  '',
  '/** One shape of an icon: a 1.8 px round line, or a filled dot. */',
  'private sealed class IconShape(val pathData: String)',
  'private class Line(pathData: String) : IconShape(pathData)',
  'private class Dot(pathData: String) : IconShape(pathData)',
  '',
  '/**',
  ' * Builds one 24 dp line icon. It draws in black; Icon() tints it with the content colour, so',
  " * every icon follows the text colour by day and at night, like the website's currentColor.",
  ' */',
  'private fun lineIcon(name: String, shapes: List<IconShape>): ImageVector {',
  '    val builder = ImageVector.Builder(name, 24.dp, 24.dp, 24f, 24f)',
  '    for (shape in shapes) {',
  '        val ink = SolidColor(Color.Black)',
  '        if (shape is Dot) {',
  '            builder.addPath(addPathNodes(shape.pathData), fill = ink)',
  '        } else {',
  '            builder.addPath(',
  '                addPathNodes(shape.pathData),',
  '                stroke = ink,',
  '                strokeLineWidth = 1.8f,',
  '                strokeLineCap = StrokeCap.Round,',
  '                strokeLineJoin = StrokeJoin.Round,',
  '            )',
  '        }',
  '    }',
  '    return builder.build()',
  '}',
  '',
  '/**',
  " * Builds one 24 dp icon from Phosphor's own shapes: filled, on a 256 grid (S1-E16-63). A bold icon",
  ' * is another drawing, not a thicker line.',
  ' */',
  'private fun phosphorIcon(name: String, paths: List<String>): ImageVector {',
  '    val builder = ImageVector.Builder(name, 24.dp, 24.dp, 256f, 256f)',
  '    for (pathData in paths) builder.addPath(addPathNodes(pathData), fill = SolidColor(Color.Black))',
  '    return builder.build()',
  '}',
  '',
];

/**
 * Writes one icon as a Kotlin property.
 *
 * @param name the icon's name on the website.
 * @param shapes its shapes.
 * @returns the property's lines.
 */
function kotlinIconProperty(name: string, shapes: IconShape[]): string {
  const isPhosphor = shapes.some((shape) => shape.grid === phosphorGrid);
  const shapeLines = shapes.map((shape) => {
    if (isPhosphor) return `            "${shape.pathData}",`;
    return `            ${shape.filled ? 'Dot' : 'Line'}("${shape.pathData}"),`;
  });
  return [
    `    val ${kotlinIconName(name)}: ImageVector by lazy {`,
    `        ${isPhosphor ? 'phosphorIcon' : 'lineIcon'}("${name}", listOf(`,
    ...shapeLines,
    '        ))',
    '    }',
  ].join('\n');
}

/**
 * Writes the Kotlin icons file.
 *
 * @param icons the icons from readAppIcons.
 * @returns the file's contents.
 */
export function kotlinIconsSource(icons: Map<string, IconShape[]>): string {
  const properties = [...icons].map(([name, shapes]) => kotlinIconProperty(name, shapes));
  return [
    ...kotlinIconsHeader,
    "/** The website's line icons for the apps: Icon(GhemotocIcons.Home, contentDescription = …). */",
    'object GhemotocIcons {',
    properties.join('\n\n'),
    '}',
    '',
  ].join('\n');
}

/** A company's logo: the size of its drawing and its filled shapes. */
export type BrandLogo = {
  width: number;
  height: number;
  shapes: { colour: string; pathData: string }[];
};

/**
 * Reads a logo file made of filled paths.
 *
 * @param svg the file's text.
 * @returns the logo.
 * @throws Error when the file holds anything else, so a new logo is never drawn half.
 */
export function readBrandLogo(svg: string): BrandLogo {
  const box = /viewBox="0 0 ([\d.]+) ([\d.]+)"/.exec(svg);
  const shapes = [...svg.matchAll(/<path fill="#([0-9A-Fa-f]{6})" d="([^"]+)"\/>/g)].map(
    ([, colour = '', pathData = '']) => ({ colour: colour.toUpperCase(), pathData }),
  );
  // Every element after <svg> has to be one of the paths just read.
  const elementCount = (svg.match(/<[a-z]/g) ?? []).length - 1;
  if (!box || shapes.length === 0 || shapes.length !== elementCount)
    throw new Error('A logo in src/assets/brands is not made of filled paths only.');
  return { width: Number(box[1]), height: Number(box[2]), shapes };
}

/**
 * Writes the Kotlin logos file.
 *
 * @param logos each logo by name.
 * @returns the file's contents.
 */
export function kotlinLogosSource(logos: Map<string, BrandLogo>): string {
  const properties = [...logos].map(([name, logo]) =>
    [
      `    val ${kotlinIconName(name)}: ImageVector by lazy {`,
      `        logo("${name}", ${logo.width}f, ${logo.height}f, listOf(`,
      ...logo.shapes.map(
        (shape) => `            Color(0xFF${shape.colour}) to "${shape.pathData}",`,
      ),
      '        ))',
      '    }',
    ].join('\n'),
  );
  return [
    "// Generated by scripts/contracts/app-icons.ts from src/assets/brands (APPS-SOCIAL-1). Don't edit:",
    "// change the website's logo and run npm run apps:theme.",
    'package tech.ghemotoc.ui.theme',
    '',
    'import androidx.compose.ui.graphics.Color',
    'import androidx.compose.ui.graphics.SolidColor',
    'import androidx.compose.ui.graphics.vector.ImageVector',
    'import androidx.compose.ui.graphics.vector.addPathNodes',
    'import androidx.compose.ui.unit.dp',
    '',
    '/** Builds one logo, 20 dp tall, from its filled shapes. */',
    'private fun logo(name: String, width: Float, height: Float, shapes: List<Pair<Color, String>>): ImageVector {',
    '    val builder = ImageVector.Builder(name, (20 * width / height).dp, 20.dp, width, height)',
    '    for ((colour, pathData) in shapes) builder.addPath(addPathNodes(pathData), fill = SolidColor(colour))',
    '    return builder.build()',
    '}',
    '',
    "/** The companies' own logos, in their own colours: never redraw them. */",
    'object GhemotocBrandLogos {',
    properties.join('\n\n'),
    '}',
    '',
  ].join('\n');
}

/**
 * Writes one icon as an SVG file for Xcode's asset catalogue.
 *
 * @param shapes the icon's shapes.
 * @returns the SVG text.
 */
export function svgSource(shapes: IconShape[]): string {
  // Phosphor's icon: the file as Phosphor wrote it, in the black that the iPhone tints.
  if (shapes.some((shape) => shape.grid === phosphorGrid)) {
    return [
      '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 256 256" fill="#000000">',
      ...shapes.map((shape) => `  <path d="${shape.pathData}"/>`),
      '</svg>',
      '',
    ].join('\n');
  }
  const paths = shapes.map((shape) =>
    shape.filled
      ? `  <path d="${shape.pathData}" fill="#000000" stroke="none"/>`
      : `  <path d="${shape.pathData}"/>`,
  );
  return [
    '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#000000" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">',
    ...paths,
    '</svg>',
    '',
  ].join('\n');
}

/**
 * Works out every generated icon file: the Kotlin icons and logos, and the iPhone tab image sets.
 *
 * @param root the repository root.
 * @returns a map from path (relative to the root) to contents.
 * @throws Error when a tab icon is missing.
 */
export function buildIconFiles(root: string): Map<string, string> {
  const icons = readAppIcons(root);
  const logos = new Map(
    brandLogos.map((name) => [
      name,
      readBrandLogo(readFileSync(join(root, 'src/assets/brands', `${name}.svg`), 'utf8')),
    ]),
  );
  const files = new Map<string, string>([
    [kotlinIconsFile, kotlinIconsSource(icons)],
    [kotlinLogosFile, kotlinLogosSource(logos)],
  ]);
  for (const name of iosTabIcons) {
    const shapes = icons.get(name);
    if (!shapes) throw new Error(`The iPhone tab icon ${name} is in no icon file.`);
    const folder = `${iosAssetCatalog}/ghemotoc.${name}.imageset`;
    const contents = {
      images: [{ filename: `${name}.svg`, idiom: 'universal' }],
      info: { author: 'xcode', version: 1 },
      properties: {
        'preserves-vector-representation': true,
        'template-rendering-intent': 'template',
      },
    };
    files.set(`${folder}/Contents.json`, `${JSON.stringify(contents, null, 2)}\n`);
    files.set(`${folder}/${name}.svg`, svgSource(shapes));
  }
  return files;
}
