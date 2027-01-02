/**
 * Turns the website's design tokens, brand config and line icons into the apps' theme (APPS-2c,
 * ADR 0017; CLAUDE.md, section Apps: one source of truth, never hand-typed colours).
 *
 * Who runs it: `npm run apps:theme` writes the files; `npm run apps:theme:check` (CI, job
 * "checks") fails when the committed files no longer match their sources.
 * What it reads: src/styles/tokens.css (the day block `:root, [data-theme='light']`, the night
 * block `[data-theme='night']` and the radii in the last `@theme` block), src/config/brand.ts
 * (brandDefaults) and, through app-icons.ts, src/components/icons.
 * What it writes (Kotlin, package tech.ghemotoc.ui.theme unless named):
 * - GhemotocColors.kt: every plain colour token by day (GhemotocLightColors) and at night
 *   (GhemotocNightColors). Night starts from the day values and takes its own where it sets one,
 *   as the CSS does. Gradients, shadows and blurs are left out: the new look draws none.
 * - GhemotocRadii.kt: the corner radii in dp.
 * - GhemotocTypeScale.kt: the type-* styles from src/styles/index.css (app-type.ts, APPS-2g).
 * - GhemotocSizes.kt: every text, gap and height by name, from contracts/app-sizes.json
 *   (app-sizes.ts, S1-E16-16).
 * - tech/ghemotoc/core/GhemotocBrand.kt in shared/core: the product name, site and addresses.
 * - The app name under the icon: Android values/ghemotoc_brand.xml, iPhone Brand.xcconfig (APPS-2g).
 * - GhemotocIcons.kt and the iPhone tab image sets (app-icons.ts).
 * - ForumLooks.kt: the forum and space icons and banner colours (app-forum-looks.ts, S1-E16-74).
 * - The iPhone shell's colour sets (AccentColor, ghemotoc.page) with day and night.
 * - The Android launcher icon layers and launch colours (app-launcher.ts).
 * Staff stay on the website (Robert, 1 Dec 2026): the staff and high-contrast blocks are never
 * read, and a token whose name mentions staff is dropped.
 */
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { appSigning } from '../../src/config/appSigning';
import { brandDefaults } from '../../src/config/brand';
import { buildForumLookFiles } from './app-forum-looks';
import { buildIconFiles } from './app-icons';
import { buildLauncherFiles } from './app-launcher';
import { buildSizeFiles } from './app-sizes';
import { buildTypeFiles } from './app-type';

/** The tokens file. */
export const tokensFile = 'src/styles/tokens.css';

/** Where the generated theme files go. */
export const themeFolder = 'apps/kotlin/shared/ui/src/commonMain/kotlin/tech/ghemotoc/ui/theme';

/** Where the generated brand file goes. */
export const brandFile =
  'apps/kotlin/shared/core/src/commonMain/kotlin/tech/ghemotoc/core/GhemotocBrand.kt';

/**
 * The iPhone shell's colour sets (SwiftUI draws them before Compose), each with a day ("Any") and
 * a night ("Dark") value from the same token. AccentColor tints the selected tab and native
 * controls: the link colour, raspberry by day and the lighter pink at night for contrast on black.
 */
export const iosColourSets: Readonly<Record<string, string>> = {
  AccentColor: 'link',
  'ghemotoc.page': 'paper',
  // The cat and the name at the top of the iPad's menu (S1-E16-53).
  'ghemotoc.heading': 'heading',
};

/** Where the iPhone shell's asset catalogue lives. */
export const iosAssetCatalogFolder = 'apps/kotlin/iosApp/iosApp/Assets.xcassets';

/**
 * The brand values the apps use. The operator's name and address are for the legal pages, which the
 * apps show too since S1-E16-22 (GDPR art. 13(1)(a), E-Commerce Directive art. 5).
 */
export const appBrandKeys = [
  'productName',
  'siteDomain',
  'contactEmail',
  'supportEmail',
  'privacyEmail',
  'authoritiesEmail',
  'operatorName',
  'operatorAddress',
  'socialHandle',
] as const;

/** A colour as red, green, blue (0 to 255) and alpha (0 to 1). */
export type Rgba = { red: number; green: number; blue: number; alpha: number };

/**
 * Reads the `--name: value;` declarations of the first CSS block whose selector starts the way
 * given, comments removed.
 *
 * @param css the whole tokens file.
 * @param selectorStart the start of the block's selector line, such as `[data-theme='night'] {`.
 * @returns the declarations in file order.
 * @throws Error when the block is missing.
 */
export function blockDeclarations(css: string, selectorStart: string): Map<string, string> {
  const start = css.indexOf(`\n${selectorStart}`);
  if (start < 0) throw new Error(`${tokensFile} has no block starting "${selectorStart}".`);
  const end = css.indexOf('\n}', start);
  const body = css.slice(start, end).replace(/\/\*[\s\S]*?\*\//g, '');
  const declarations = new Map<string, string>();
  for (const match of body.matchAll(/(--[\w-]+)\s*:\s*([^;]+);/g)) {
    declarations.set(match[1] ?? '', (match[2] ?? '').trim());
  }
  return declarations;
}

/**
 * Reads a colour written as #rgb, #rrggbb or #rrggbbaa.
 *
 * @returns the colour, or undefined when the value is not a hex colour.
 */
function parseHexColour(value: string): Rgba | undefined {
  const hex = /^#([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})$/i.exec(value)?.[1];
  if (!hex) return undefined;
  const full = hex.length === 3 ? [...hex].map((digit) => digit + digit).join('') : hex;
  const byte = (index: number) => parseInt(full.slice(index, index + 2), 16);
  const alpha = full.length === 8 ? byte(6) / 255 : 1;
  return { red: byte(0), green: byte(2), blue: byte(4), alpha };
}

/**
 * Reads a colour written as rgb() or rgba(), with commas or the space and slash form.
 *
 * @returns the colour, or undefined when the value is not one.
 */
function parseFunctionalColour(value: string): Rgba | undefined {
  const inside = /^rgba?\(([^)]*)\)$/.exec(value)?.[1];
  if (!inside) return undefined;
  const numbers = inside
    .split(/[\s,/]+/)
    .filter(Boolean)
    .map(Number);
  if (numbers.length < 3 || numbers.some(Number.isNaN)) return undefined;
  const [red = 0, green = 0, blue = 0, alpha = 1] = numbers;
  return { red, green, blue, alpha };
}

/**
 * Reads one plain colour: hex, rgb()/rgba() or transparent.
 *
 * @param value the CSS value.
 * @returns the colour, or undefined when the value is not a plain colour (a gradient, a shadow).
 */
export function parseColour(value: string): Rgba | undefined {
  if (value === 'transparent') return { red: 0, green: 0, blue: 0, alpha: 0 };
  return parseHexColour(value) ?? parseFunctionalColour(value);
}

/**
 * Follows `var(--other)` references until a plain value, in one set of tokens.
 *
 * @param tokens the set, name to value.
 * @param value the value to resolve.
 * @returns the plain value, or undefined when a reference leads nowhere or loops.
 */
export function resolveValue(tokens: Map<string, string>, value: string): string | undefined {
  let current = value;
  for (let step = 0; step < 10; step += 1) {
    const reference = /^var\((--[\w-]+)\)$/.exec(current)?.[1];
    if (!reference) return current;
    const next = tokens.get(reference);
    if (next === undefined) return undefined;
    current = next;
  }
  return undefined;
}

/**
 * Resolves one set of tokens into colours, leaving out anything that isn't a plain colour.
 *
 * @param tokens the merged set (night = day values with the night block laid over them).
 * @returns token name (without --) to colour, in the set's order.
 */
export function colourTokens(tokens: Map<string, string>): Map<string, Rgba> {
  const colours = new Map<string, Rgba>();
  for (const [name, value] of tokens) {
    if (name.includes('staff')) continue;
    const resolved = resolveValue(tokens, value);
    const colour = resolved === undefined ? undefined : parseColour(resolved);
    if (colour) colours.set(name.slice(2), colour);
  }
  return colours;
}

/**
 * Makes a Kotlin property name from a token name: surface-box-inner becomes surfaceBoxInner.
 *
 * @returns the camel-case name.
 */
export function kotlinTokenName(name: string): string {
  return name.replace(/-([a-z0-9])/g, (_match, letter: string) => letter.toUpperCase());
}

/**
 * Writes a colour as a Kotlin Color(0xAARRGGBB) literal.
 *
 * @returns the literal.
 */
export function kotlinColour(colour: Rgba): string {
  const byte = (value: number) => Math.round(value).toString(16).padStart(2, '0').toUpperCase();
  return `Color(0x${byte(colour.alpha * 255)}${byte(colour.red)}${byte(colour.green)}${byte(colour.blue)})`;
}

/**
 * Reads the day and night colours from the tokens file.
 *
 * @param css the tokens file.
 * @returns the day and night colours; both have the same names, day first.
 */
export function dayAndNightColours(css: string): {
  day: Map<string, Rgba>;
  night: Map<string, Rgba>;
} {
  const dayTokens = blockDeclarations(css, ":root,\n[data-theme='light'] {");
  const nightTokens = new Map([...dayTokens, ...blockDeclarations(css, "[data-theme='night'] {")]);
  const day = colourTokens(dayTokens);
  const night = colourTokens(nightTokens);
  // Only names that are a colour in both sets, so the interface is the same for both.
  for (const name of [...day.keys()]) {
    if (!night.has(name)) day.delete(name);
  }
  return { day, night: new Map([...day.keys()].map((name) => [name, night.get(name) as Rgba])) };
}

/**
 * Writes the Kotlin colours file.
 *
 * @param css the tokens file.
 * @returns the file's contents.
 */
export function kotlinColoursSource(css: string): string {
  const { day, night } = dayAndNightColours(css);
  const names = [...day.keys()];
  const declare = names.map((name) => `    val ${kotlinTokenName(name)}: Color`);
  const values = (set: Map<string, Rgba>) =>
    names.map(
      (name) =>
        `    override val ${kotlinTokenName(name)} = ${kotlinColour(set.get(name) as Rgba)}`,
    );
  return [
    "// Generated by scripts/contracts/app-theme.ts from src/styles/tokens.css (APPS-2c). Don't edit:",
    '// change the token and run npm run apps:theme. Each name is the CSS token in camel case',
    "// (--surface-box is surfaceBox); the website's comments in tokens.css say where each one is used.",
    'package tech.ghemotoc.ui.theme',
    '',
    'import androidx.compose.ui.graphics.Color',
    '',
    "/** Every colour token of the website's new look, by day or at night. */",
    'interface GhemotocColors {',
    ...declare,
    '}',
    '',
    "/** The day colours (the website's :root block). */",
    'object GhemotocLightColors : GhemotocColors {',
    ...values(day),
    '}',
    '',
    "/** The night colours (the website's [data-theme='night'] block over the day ones). */",
    'object GhemotocNightColors : GhemotocColors {',
    ...values(night),
    '}',
    '',
  ].join('\n');
}

/**
 * Writes the Kotlin radii file from the `--radius-*` tokens of the last @theme block.
 *
 * @param css the tokens file.
 * @returns the file's contents.
 * @throws Error when a radius is not in px.
 */
export function kotlinRadiiSource(css: string): string {
  const themeBlock = css.slice(css.lastIndexOf('\n@theme {'));
  const lines = [...blockDeclarations(themeBlock, '@theme {')]
    .filter(([name]) => name.startsWith('--radius-'))
    .map(([name, value]) => {
      const pixels = /^(\d+(?:\.\d+)?)px$/.exec(value)?.[1];
      if (!pixels) throw new Error(`The radius ${name} is ${value}; the apps need a px value.`);
      return `    val ${kotlinTokenName(name.slice('--radius-'.length))} = ${pixels}.dp`;
    });
  return [
    "// Generated by scripts/contracts/app-theme.ts from src/styles/tokens.css (APPS-2c). Don't edit.",
    'package tech.ghemotoc.ui.theme',
    '',
    'import androidx.compose.ui.unit.dp',
    '',
    '/** Corner radii of the new look: boxes 16, buttons and fields 12, dialogs 20, covers 6. */',
    'object GhemotocRadii {',
    ...lines,
    '}',
    '',
  ].join('\n');
}

/**
 * Writes the Kotlin brand file from the website's brand defaults.
 *
 * @returns the file's contents.
 */
export function kotlinBrandSource(): string {
  const lines = appBrandKeys.map(
    (key) => `    const val ${key} = ${JSON.stringify(brandDefaults[key])}`,
  );
  return [
    "// Generated by scripts/contracts/app-theme.ts from src/config/brand.ts (APPS-2c). Don't edit:",
    '// the product name, site and addresses are settings, never typed into code (CLAUDE.md).',
    'package tech.ghemotoc.core',
    '',
    '/** The brand values the apps show. */',
    'object GhemotocBrand {',
    ...lines,
    `    const val siteUrl = ${JSON.stringify(`https://${brandDefaults.siteDomain}`)}`,
    '',
    '    /** Whether iPhones check our return addresses (src/config/appSigning.ts, S1-E16-12). */',
    `    const val isAppleReturnChecked = ${appSigning.appleTeamId !== ''}`,
    '',
    '    /** Whether Android phones check our return addresses. */',
    `    const val isAndroidReturnChecked = ${appSigning.androidFingerprints.length > 0}`,
    '}',
    '',
  ].join('\n');
}

/** The Android app's name, generated so the manifest never types the product name (APPS-2g). */
export const androidBrandFile = 'apps/kotlin/androidApp/src/main/res/values/ghemotoc_brand.xml';

/** The iPhone app's name for Xcode, included by Config.xcconfig (APPS-2g). */
export const iosBrandFile = 'apps/kotlin/iosApp/Configuration/Brand.xcconfig';

/**
 * Writes the app name for Android and iPhone from brand.ts, in the brand's own casing (the
 * wordmark is lower-case, brandDefaults.productName). Android reads @string/ghemotoc_app_name;
 * Xcode reads APP_DISPLAY_NAME for CFBundleDisplayName.
 *
 * @returns a map from path to contents.
 */
export function appNameFiles(): Map<string, string> {
  const name = brandDefaults.productName;
  const escaped = name.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/'/g, "\\'");
  const android = [
    '<?xml version="1.0" encoding="utf-8"?>',
    "<!-- Generated by scripts/contracts/app-theme.ts from src/config/brand.ts (APPS-2g). Don't edit. -->",
    '<resources>',
    `    <string name="ghemotoc_app_name" translatable="false">${escaped}</string>`,
    '    <!-- The website the app may open for, and whether Android checks it (S1-E16-12). -->',
    `    <string name="ghemotoc_site_domain" translatable="false">${brandDefaults.siteDomain}</string>`,
    `    <bool name="ghemotoc_is_return_checked">${appSigning.androidFingerprints.length > 0}</bool>`,
    '</resources>',
    '',
  ].join('\n');
  const ios = [
    "// Generated by scripts/contracts/app-theme.ts from src/config/brand.ts (APPS-2g). Don't edit.",
    '// The name under the app icon; Config.xcconfig includes this file.',
    `APP_DISPLAY_NAME = ${name}`,
    '// Who signs the app (src/config/appSigning.ts). Empty until the Apple developer account exists;',
    '// builds are unsigned until then.',
    `TEAM_ID = ${appSigning.appleTeamId}`.trimEnd(),
    '// The website whose addresses iOS may hand to the app. Only a signed app may ask for it',
    '// (S1-E16-12), so the entitlements file is left out while TEAM_ID is empty.',
    `SITE_DOMAIN = ${brandDefaults.siteDomain}`,
    ...(appSigning.appleTeamId === ''
      ? []
      : ['CODE_SIGN_ENTITLEMENTS = Configuration/iosApp.entitlements']),
    '',
  ].join('\n');
  return new Map([
    [androidBrandFile, android],
    [iosBrandFile, ios],
  ]);
}

/**
 * Writes one colour of an Xcode colour set, in sRGB with hex components as Xcode writes them.
 *
 * @returns the colour object for Contents.json.
 */
function xcodeColour(colour: Rgba): object {
  const hex = (value: number) =>
    `0x${Math.round(value).toString(16).padStart(2, '0').toUpperCase()}`;
  const components = {
    alpha: colour.alpha.toFixed(3),
    blue: hex(colour.blue),
    green: hex(colour.green),
    red: hex(colour.red),
  };
  return { 'color-space': 'srgb', components };
}

/**
 * Writes the iPhone shell's colour sets, day and night, from the tokens.
 *
 * @param css the tokens file.
 * @returns a map from path to Contents.json text.
 * @throws Error when a token named in iosColourSets is not a colour.
 */
export function iosColourSetFiles(css: string): Map<string, string> {
  const { day, night } = dayAndNightColours(css);
  const files = new Map<string, string>();
  for (const [setName, token] of Object.entries(iosColourSets)) {
    const dayColour = day.get(token);
    const nightColour = night.get(token);
    if (!dayColour || !nightColour)
      throw new Error(`The iPhone colour ${setName} needs the colour token --${token}.`);
    const dark = [{ appearance: 'luminosity', value: 'dark' }];
    const contents = {
      colors: [
        { color: xcodeColour(dayColour), idiom: 'universal' },
        { appearances: dark, color: xcodeColour(nightColour), idiom: 'universal' },
      ],
      info: { author: 'xcode', version: 1 },
    };
    files.set(
      `${iosAssetCatalogFolder}/${setName}.colorset/Contents.json`,
      `${JSON.stringify(contents, null, 2)}\n`,
    );
  }
  return files;
}

/**
 * Works out every generated theme file.
 *
 * @param root the repository root.
 * @returns a map from path (relative to the root) to contents.
 */
export function buildThemeFiles(root: string): Map<string, string> {
  const css = readFileSync(join(root, tokensFile), 'utf8');
  const files = new Map<string, string>([
    [`${themeFolder}/GhemotocColors.kt`, kotlinColoursSource(css)],
    [`${themeFolder}/GhemotocRadii.kt`, kotlinRadiiSource(css)],
    [brandFile, kotlinBrandSource()],
  ]);
  for (const [path, contents] of iosColourSetFiles(css)) files.set(path, contents);
  for (const [path, contents] of buildIconFiles(root)) files.set(path, contents);
  for (const [path, contents] of buildForumLookFiles(root)) files.set(path, contents);
  for (const [path, contents] of buildTypeFiles(root)) files.set(path, contents);
  for (const [path, contents] of buildSizeFiles(root)) files.set(path, contents);
  for (const [path, contents] of appNameFiles()) files.set(path, contents);
  const { day, night } = dayAndNightColours(css);
  for (const [path, contents] of buildLauncherFiles(root, day, night)) files.set(path, contents);
  return files;
}

/**
 * Lists the generated files that are missing or differ from what the sources give.
 *
 * @param root the repository root.
 * @returns the stale paths.
 */
export function staleThemeFiles(root: string): string[] {
  const stale: string[] = [];
  for (const [path, contents] of buildThemeFiles(root)) {
    const full = join(root, path);
    if (!existsSync(full) || readFileSync(full, 'utf8') !== contents) stale.push(path);
  }
  return stale;
}

/** Runs from the command line: `--check` only compares, otherwise it writes. */
function main(): void {
  const root = process.cwd();
  if (process.argv.includes('--check')) {
    const stale = staleThemeFiles(root);
    if (stale.length > 0) {
      console.error(
        `The app theme doesn't match its sources. Run npm run apps:theme.\n${stale.join('\n')}`,
      );
      process.exit(1);
    }
    console.log('The app theme matches its sources.');
    return;
  }
  const files = buildThemeFiles(root);
  for (const [path, contents] of files) {
    mkdirSync(join(root, path, '..'), { recursive: true });
    writeFileSync(join(root, path), contents);
  }
  console.log(`Wrote ${files.size} app theme files.`);
}

if (process.argv[1] === fileURLToPath(import.meta.url)) main();
