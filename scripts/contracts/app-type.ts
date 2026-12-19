/**
 * Turns the website's type scale into the apps' text styles (APPS-2g, ADR 0017; CLAUDE.md,
 * section Apps: one source of truth, never hand-typed sizes).
 *
 * Who runs it: app-theme.ts calls buildTypeFiles(), so `npm run apps:theme` writes the file and
 * `npm run apps:theme:check` (CI, job "checks") fails when it drifts.
 * What it reads: the `@utility type-<name> { … }` blocks in src/styles/index.css, the ten-plus
 * styles every member screen uses (design books, Robert, 23 Nov 2026; new look NEWLOOK-1a).
 * What it writes: GhemotocTypeScale.kt in tech.ghemotoc.ui.theme, one GhemotocTextStyle per
 * style with its font role, size and line height in sp, weight and letter spacing in em. A style
 * with a phone size (a nested `@media (width < 640px)` block, as type-reading's 17/28) also gets
 * a `<name>Phone` style. GhemotocTheme.kt turns them into Compose TextStyles and Material roles.
 * Sizes are sp, so they grow with the phone's text size setting (Dynamic Type, Android font
 * scale): accessibility baseline (Morgan, 2025).
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

/** The stylesheet that holds the type utilities. */
export const typeStylesFile = 'src/styles/index.css';

/** The generated Kotlin file. */
export const typeScaleFile =
  'apps/kotlin/shared/ui/src/commonMain/kotlin/tech/ghemotoc/ui/theme/GhemotocTypeScale.kt';

/** Which font a style draws in, read from its `font-family: var(--font-…)`. */
export const fontRoles: Readonly<Record<string, string>> = {
  '--font-heading': 'Heading',
  '--font-body': 'Body',
  '--font-eyebrow': 'Body',
  '--font-story': 'Story',
};

/** One text style as the CSS writes it. */
export type TypeStyle = {
  name: string;
  role: string;
  sizePx: number;
  lineHeightPx: number;
  weight: number;
  letterSpacingEm: number;
  isCapitals: boolean;
};

/**
 * Reads one CSS declaration from a block's text.
 *
 * @returns the value, trimmed, or undefined when the block doesn't set it.
 */
function declaration(block: string, property: string): string | undefined {
  return new RegExp(`(?:^|[\\s;{])${property}\\s*:\\s*([^;]+);`).exec(block)?.[1]?.trim();
}

/**
 * Reads a px value.
 *
 * @throws Error when the value isn't in px, so a rem or clamp() size can't slip into the apps.
 */
function pixels(name: string, property: string, value: string | undefined): number {
  const match = /^(\d+(?:\.\d+)?)px$/.exec(value ?? '');
  if (!match) throw new Error(`type-${name} ${property} is "${value}"; the apps need px.`);
  return Number(match[1]);
}

/**
 * Reads one style from its block text (the nested phone block already cut out).
 *
 * @throws Error when the font, size, line height or weight is missing or not understood.
 */
export function readTypeStyle(name: string, block: string): TypeStyle {
  // Step 1: the font role from the CSS variable it uses.
  const family = /var\((--font-[\w-]+)\)/.exec(declaration(block, 'font-family') ?? '')?.[1];
  const role = family ? fontRoles[family] : undefined;
  if (!role) throw new Error(`type-${name} uses a font the apps don't know: ${family}.`);
  // Step 2: size, line height and weight, in px and numbers.
  const weight = Number(declaration(block, 'font-weight'));
  if (!Number.isInteger(weight)) throw new Error(`type-${name} has no numeric font-weight.`);
  // Step 3: letter spacing in em (0 when unset) and capitals from text-transform.
  const spacing = declaration(block, 'letter-spacing') ?? '0';
  const letterSpacingEm = spacing === '0' ? 0 : Number(/^(-?[\d.]+)em$/.exec(spacing)?.[1]);
  if (Number.isNaN(letterSpacingEm)) throw new Error(`type-${name} letter-spacing "${spacing}".`);
  return {
    name,
    role,
    sizePx: pixels(name, 'font-size', declaration(block, 'font-size')),
    lineHeightPx: pixels(name, 'line-height', declaration(block, 'line-height')),
    weight,
    letterSpacingEm,
    isCapitals: declaration(block, 'text-transform') === 'uppercase',
  };
}

/**
 * Finds every `@utility type-<name>` block and its phone override.
 *
 * @param css the stylesheet.
 * @returns the styles in file order, a phone style right after its base style.
 */
export function typeStyles(css: string): TypeStyle[] {
  const styles: TypeStyle[] = [];
  const blockPattern = /@utility type-([\w-]+) \{([\s\S]*?)\n\}/g;
  for (const match of css.matchAll(blockPattern)) {
    const name = match[1] ?? '';
    const body = (match[2] ?? '').replace(/\/\*[\s\S]*?\*\//g, '');
    // The phone block sits inside the style; read it apart and take it out of the base.
    const phone = /@media \(width < 640px\) \{([\s\S]*?)\}/.exec(body);
    const base = readTypeStyle(name, phone ? body.replace(phone[0], '') : body);
    styles.push(base);
    if (phone) {
      const phoneBlock = phone[1] ?? '';
      styles.push({
        ...base,
        name: `${name}-phone`,
        sizePx: pixels(name, 'phone font-size', declaration(phoneBlock, 'font-size')),
        lineHeightPx: pixels(name, 'phone line-height', declaration(phoneBlock, 'line-height')),
      });
    }
  }
  if (styles.length === 0) throw new Error(`${typeStylesFile} has no @utility type-* blocks.`);
  return styles;
}

/** Turns `display-hero-m` into `displayHeroM`. */
export function kotlinStyleName(name: string): string {
  return name.replace(/-(\w)/g, (_, letter: string) => letter.toUpperCase());
}

/** Writes a number as a Kotlin Double literal: 0 becomes 0.0, so it never reads as an Int. */
export function kotlinDouble(value: number): string {
  return Number.isInteger(value) ? `${value}.0` : String(value);
}

/** Writes one style as a Kotlin property. */
function kotlinStyleLine(style: TypeStyle): string {
  const arguments_ = [
    `GhemotocFontRole.${style.role}`,
    `size = ${style.sizePx}`,
    `lineHeight = ${style.lineHeightPx}`,
    `weight = ${style.weight}`,
    `letterSpacingEm = ${kotlinDouble(style.letterSpacingEm)}`,
    `isCapitals = ${style.isCapitals}`,
  ];
  return `    val ${kotlinStyleName(style.name)} = GhemotocTextStyle(${arguments_.join(', ')})`;
}

/**
 * Writes GhemotocTypeScale.kt.
 *
 * @param css the stylesheet.
 * @returns the file's contents.
 */
export function kotlinTypeScaleSource(css: string): string {
  return [
    "// Generated by scripts/contracts/app-type.ts from src/styles/index.css (APPS-2g). Don't edit:",
    '// change the type-* utility on the website and run npm run apps:theme.',
    'package tech.ghemotoc.ui.theme',
    '',
    '/** The font a style draws in: Literata headings, Inter interface text, Literata story text. */',
    'enum class GhemotocFontRole { Heading, Body, Story }',
    '',
    '/**',
    ' * One style of the type scale. Sizes are sp, so they follow the phone text size setting.',
    ' *',
    ' * @property size the font size in sp.',
    ' * @property lineHeight the line height in sp.',
    ' * @property weight 400 or 600 (the new look draws no other weight).',
    ' * @property letterSpacingEm the letter spacing in em; negative tightens big headings.',
    ' * @property isCapitals true when the website draws it in capitals.',
    ' */',
    'data class GhemotocTextStyle(',
    '    val role: GhemotocFontRole,',
    '    val size: Int,',
    '    val lineHeight: Int,',
    '    val weight: Int,',
    '    val letterSpacingEm: Double,',
    '    val isCapitals: Boolean,',
    ')',
    '',
    '/** Every type-* style of the website, by its website name (type-title is `title`). */',
    'object GhemotocTypeScale {',
    ...typeStyles(css).map(kotlinStyleLine),
    '}',
    '',
  ].join('\n');
}

/**
 * Works out the generated type file.
 *
 * @param root the repository root.
 * @returns a map from path to contents.
 */
export function buildTypeFiles(root: string): Map<string, string> {
  const css = readFileSync(join(root, typeStylesFile), 'utf8');
  return new Map([[typeScaleFile, kotlinTypeScaleSource(css)]]);
}
