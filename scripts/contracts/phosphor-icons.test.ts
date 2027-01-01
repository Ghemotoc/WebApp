/**
 * Tests for the icons that come from Phosphor's package (S1-E16-63, S1-E16-67): a drawing is
 * Phosphor's own, only the three styles that DESIGN chose can be used, a wrong name stops the command,
 * and the apps get a filled shape on Phosphor's grid of 256.
 * Each test writes a small package to a folder of its own, so the tests don't depend on which icons
 * the website uses today. The last ones read the real package and the real lists.
 */
import { globSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import {
  iconsOfFile,
  kotlinIconsSource,
  svgSource,
  wowShapesOf,
  type IconShape,
} from './app-icons';
import {
  phosphorFolder,
  phosphorGrid,
  phosphorPackageFolder,
  phosphorPath,
  phosphorPathsOf,
} from './phosphor-icons';

/** The text of a Phosphor file with these shapes. */
const phosphorFile = (...paths: string[]) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" fill="currentColor">${paths.map((path) => `<path d="${path}"/>`).join('')}</svg>`;

/** An app icon made of Phosphor's house. */
const house: IconShape[] = [{ pathData: 'M8,8h16Z', filled: true, grid: phosphorGrid }];

describe("Phosphor's icons", () => {
  let root = '';

  beforeEach(() => {
    root = mkdtempSync(join(tmpdir(), 'phosphor-'));
    for (const weight of ['regular', 'bold', 'thin'])
      mkdirSync(join(root, phosphorPackageFolder, weight), { recursive: true });
    const write = (file: string, text: string) =>
      writeFileSync(join(root, phosphorPackageFolder, file), text);
    write('regular/house.svg', phosphorFile('M8,8h16Z'));
    write('bold/house-bold.svg', phosphorFile('M9,9h16Z'));
    write('thin/house-thin.svg', phosphorFile('M7,7h16Z'));
    write('regular/two.svg', phosphorFile('M8,8h16Z', 'M40,8h16Z'));
  });

  afterEach(() => rmSync(root, { recursive: true }));

  it('need only their name and style, and nobody copies a file', () => {
    expect(phosphorPath(root, 'house', 'regular')).toBe('M8,8h16Z');
    expect(phosphorPath(root, 'house', 'bold')).toBe('M9,9h16Z');
  });

  it('stop the command when Phosphor has no icon with that name, and say which one', () => {
    expect(() => phosphorPath(root, 'hous', 'regular')).toThrow(/no icon named "hous"/);
  });

  it.each(['thin', 'light', 'duotone'])('stop the command when the list asks for %s', (weight) => {
    expect(() => phosphorPath(root, 'house', weight)).toThrow(
      `The icon "house" asks for the style "${weight}". We only use regular, bold, fill.`,
    );
  });

  it('say that npm ci is missing when the package is not there', () => {
    rmSync(join(root, phosphorPackageFolder), { recursive: true });
    expect(() => phosphorPath(root, 'house', 'regular')).toThrow(/Run npm ci/);
  });

  it('are refused when a file holds more than one filled path', () => {
    const withCircle = phosphorFile('M8,8h16Z').replace('</svg>', '<circle r="4"/></svg>');
    expect(() => phosphorPathsOf(withCircle)).toThrow(/filled paths/);
    expect(() => phosphorPath(root, 'two', 'regular')).toThrow(/more than one shape/);
  });

  it('reach Android through the Phosphor helper, and our own lines through the line helper', () => {
    const own = iconsOfFile('const drawings = {\n  check: <path d="M5 12l4 4" />,\n} as const;');
    expect(own.get('check')).toEqual([{ pathData: 'M5 12l4 4', filled: false }]);
    const kotlin = kotlinIconsSource(new Map([['home', house], ...own]));
    expect(kotlin).toContain('phosphorIcon("home", listOf(\n            "M8,8h16Z",');
    expect(kotlin).toContain('lineIcon("check", listOf(\n            Line("M5 12l4 4"),');
    expect(kotlin).toContain('ImageVector.Builder(name, 24.dp, 24.dp, 256f, 256f)');
  });

  it('keep their grid in an iPhone image, with no line around the shape', () => {
    const svg = svgSource(house);
    expect(svg).toContain('viewBox="0 0 256 256"');
    expect(svg).not.toContain('stroke');
  });

  it('leave our own surprised face as lines', () => {
    const source = "const wowPath =\n  'M1 1h2';";
    expect(wowShapesOf(source)).toEqual([{ pathData: 'M1 1h2', filled: false }]);
    expect(() => wowShapesOf('')).toThrow(/wowPath/);
  });
});

describe("Phosphor's package", () => {
  it('stays at one exact version, for our commands only', () => {
    const { dependencies, devDependencies } = JSON.parse(readFileSync('package.json', 'utf8')) as {
      dependencies: Record<string, string>;
      devDependencies: Record<string, string>;
    };
    expect(devDependencies['@phosphor-icons/core']).toBe('2.1.1');
    expect(dependencies).not.toHaveProperty('@phosphor-icons/core');
  });

  it('is never loaded by a page, and its license stands beside the drawings we use', () => {
    const loading = globSync('{src,server,functions}/**/*.{ts,tsx}').filter((file) =>
      readFileSync(file, 'utf8').includes('@phosphor-icons/'),
    );
    expect(loading).toEqual([]);
    expect(globSync(`${phosphorFolder}/*.svg`)).toEqual([]);
    expect(readFileSync(join(phosphorFolder, 'LICENSE'), 'utf8')).toContain('MIT License');
  });
});
