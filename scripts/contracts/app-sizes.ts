/**
 * Turns the one list of sizes into the apps' Kotlin sizes (S1-E16-16, ADR 0017; Robert, 23 Dec
 * 2026: "Everything should become a system").
 *
 * Who runs it: app-theme.ts calls buildSizeFiles(), so `npm run apps:theme` writes the file and
 * `npm run apps:theme:check` (CI, job "checks") fails when it drifts.
 * What it reads: contracts/app-sizes.json. Each name has a `value` and a `use`, one line on where
 * it belongs. The names follow the design's table of sizes, so a board, a story and the code say
 * the same word. A value is written in one of three ways:
 * - `48`: the same in every window.
 * - `{ "phone": 44, "smallTablet": 44, "tablet": 48 }`: by the window's width. The widths where a
 *   window becomes a tablet are the `fixed` values smallTabletFrom and tabletFrom.
 * - `{ "iphone": 48, "android": 56 }`: by system, only where the system itself differs. Each side
 *   may again be a value by width.
 * The four groups: `text` (a website type style by name, or an own font, size, line height and
 * weight), `space` (gaps and margins), `size` (heights, widths, icons) and `fixed` (lines, corners
 * and the widths where a layout changes; one number each, so drawing code can use them).
 * What it writes: GhemotocSizes.kt in tech.ghemotoc.ui.theme.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { z } from 'zod';
import { fontRoles, kotlinStyleName, typeStyles, typeStylesFile } from './app-type';

/** The one list of sizes. */
export const sizesFile = 'contracts/app-sizes.json';

/** The generated Kotlin file. */
export const kotlinSizesFile =
  'apps/kotlin/shared/ui/src/commonMain/kotlin/tech/ghemotoc/ui/theme/GhemotocSizes.kt';

/**
 * A value that may differ by width and by system.
 *
 * @param plain the schema of the value itself.
 * @returns a schema for the three ways to write it.
 */
function valueOf<Plain extends z.ZodType>(plain: Plain) {
  const byWidth = z.strictObject({ phone: plain, smallTablet: plain, tablet: plain });
  const inOneSystem = z.union([plain, byWidth]);
  return z.union([plain, byWidth, z.strictObject({ iphone: inOneSystem, android: inOneSystem })]);
}

/** A size in dp. */
const dp = z.number().nonnegative();

/** A text style: a website style by its name, or an own one. */
const textStyle = z.union([
  z.string(),
  z.strictObject({
    font: z.enum(Object.values(fontRoles) as [string, ...string[]]),
    size: z.number().int().positive(),
    lineHeight: z.number().int().positive(),
    weight: z.union([z.literal(400), z.literal(600)]),
  }),
]);

/** One group of names; a name is a Kotlin property name, a use is one plain sentence. */
function groupOf<Value extends z.ZodType>(value: Value) {
  const name = z.string().regex(/^[a-z][A-Za-z0-9]*$/);
  return z.record(name, z.strictObject({ value, use: z.string().min(1).endsWith('.') }));
}

/** The whole file. */
const sizesSchema = z.strictObject({
  text: groupOf(valueOf(textStyle)),
  space: groupOf(valueOf(dp)),
  size: groupOf(valueOf(dp)),
  fixed: groupOf(dp),
});

/** The list of sizes as read from the file. */
export type AppSizes = z.infer<typeof sizesSchema>;

/**
 * Reads the list and checks its shape.
 *
 * @param text the JSON.
 * @returns the sizes.
 * @throws ZodError when a name, a value or a use is missing or written another way.
 */
export function readSizes(text: string): AppSizes {
  return sizesSchema.parse(JSON.parse(text));
}

/** Writes a size in Kotlin: 48 becomes `48.dp`. */
function kotlinDp(value: unknown): string {
  return `${dp.parse(value)}.dp`;
}

/**
 * Makes the writer for text styles.
 *
 * @param styleNames the website's styles.
 * @returns a function that writes one style in Kotlin; it throws on a name the website lacks.
 */
function kotlinTextWriter(styleNames: ReadonlySet<string>): (value: unknown) => string {
  return (value) => {
    const style = textStyle.parse(value);
    if (typeof style === 'string') {
      if (!styleNames.has(style)) throw new Error(`${typeStylesFile} has no type-${style}.`);
      return `GhemotocTypeScale.${kotlinStyleName(style)}`;
    }
    const { font, size, lineHeight, weight } = style;
    return `GhemotocTextStyle(GhemotocFontRole.${font}, ${size}, ${lineHeight}, ${weight}, 0.0, false)`;
  };
}

/** Says whether a value is written by width or by system rather than as itself. */
function hasKey(value: unknown, key: string): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && key in value;
}

/**
 * Writes a value in Kotlin, with the choice by system or by width around it where it has one.
 *
 * @param value the value from the list.
 * @param write how the value itself is written.
 */
function kotlinValue(value: unknown, write: (plain: unknown) => string): string {
  if (hasKey(value, 'iphone')) {
    const iphone = kotlinValue(value.iphone, write);
    const android = kotlinValue(value.android, write);
    return `forSystem(iphone = ${iphone}, android = ${android})`;
  }
  if (hasKey(value, 'phone')) {
    const widths = ['phone', 'smallTablet', 'tablet'];
    return `forWindow(${widths.map((width) => `${width} = ${write(value[width])}`).join(', ')})`;
  }
  return write(value);
}

/** One group of names on its way to a Kotlin object. */
interface KotlinGroup {
  /** The object's name. */
  name: string;
  /** Its doc comment, one line. */
  what: string;
  /** The Kotlin type of its values. */
  type: 'Dp' | 'TextStyle';
  /** The names from the list. */
  entries: Record<string, { value: unknown; use: string }>;
}

/** One group as a Kotlin object whose values are read while a screen is drawn. */
function kotlinObject(group: KotlinGroup, write: (value: unknown) => string): string[] {
  const properties = Object.entries(group.entries).flatMap(([key, { value, use }]) => [
    `    /** ${use} */`,
    `    val ${key}: ${group.type}`,
    `        @Composable get() = ${write(value)}`,
    '',
  ]);
  // The last empty line belongs to no property.
  return [`/** ${group.what} */`, `object ${group.name} {`, ...properties.slice(0, -1), '}', ''];
}

/** The fixed values as plain Kotlin values, so code that draws can use them anywhere. */
function kotlinFixedObject(entries: AppSizes['fixed']): string[] {
  const properties = Object.entries(entries).flatMap(([key, { value, use }]) => [
    `    /** ${use} */`,
    `    val ${key} = ${kotlinDp(value)}`,
    '',
  ]);
  const what = 'Lines, corners and the widths where a layout changes: the same in every window.';
  return [`/** ${what} */`, 'object GhemotocFixed {', ...properties.slice(0, -1), '}', ''];
}

/**
 * Writes GhemotocSizes.kt.
 *
 * @param sizes the list.
 * @param css the website's stylesheet, which holds the type styles the texts name.
 * @returns the file's contents.
 */
export function kotlinSizesSource(sizes: AppSizes, css: string): string {
  const writeText = kotlinTextWriter(new Set(typeStyles(css).map((style) => style.name)));
  const writeSize = (value: unknown) => kotlinValue(value, kotlinDp);
  // A text's choice is made first and turned into a Compose style last.
  const writeStyle = (value: unknown) => `${kotlinValue(value, writeText)}.toTextStyle()`;
  return [
    "// Generated by scripts/contracts/app-sizes.ts from contracts/app-sizes.json (S1-E16-16). Don't",
    '// edit: change the value there and run npm run apps:theme.',
    'package tech.ghemotoc.ui.theme',
    '',
    'import androidx.compose.runtime.Composable',
    'import androidx.compose.ui.text.TextStyle',
    'import androidx.compose.ui.unit.Dp',
    'import androidx.compose.ui.unit.dp',
    '',
    ...kotlinObject(
      {
        name: 'GhemotocText',
        what: "Every text by its part on a screen. Sizes grow with the reader's own text setting.",
        type: 'TextStyle',
        entries: sizes.text,
      },
      writeStyle,
    ),
    ...kotlinObject(
      { name: 'GhemotocSpace', what: 'Every gap and margin.', type: 'Dp', entries: sizes.space },
      writeSize,
    ),
    ...kotlinObject(
      {
        name: 'GhemotocSize',
        what: 'Every height, width and icon. A height is always a least height, so large text fits.',
        type: 'Dp',
        entries: sizes.size,
      },
      writeSize,
    ),
    ...kotlinFixedObject(sizes.fixed),
  ].join('\n');
}

/**
 * Works out the generated sizes file.
 *
 * @param root the repository root.
 * @returns a map from path to contents.
 */
export function buildSizeFiles(root: string): Map<string, string> {
  const sizes = readSizes(readFileSync(join(root, sizesFile), 'utf8'));
  const css = readFileSync(join(root, typeStylesFile), 'utf8');
  return new Map([[kotlinSizesFile, kotlinSizesSource(sizes, css)]]);
}
