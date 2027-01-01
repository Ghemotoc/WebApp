/**
 * Tests for the icons that come from Phosphor (S1-E16-63): the drawing is Phosphor's own, unchanged,
 * and the apps get it as a filled shape on Phosphor's grid of 256.
 * Each test writes a small Phosphor file to a folder of its own, so the tests don't depend on which
 * icons the website uses today.
 */
import { mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { iconsOfFile, kotlinIconsSource, reactionIconsOf, svgSource } from './app-icons';
import { phosphorFolder, phosphorNameOf, phosphorPathsOf } from './phosphor-icons';

/** One Phosphor file with two shapes. */
const phosphorFile =
  '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" fill="currentColor"><path d="M8,8h16Z"/><path d="M40,8h16Z"/></svg>';

/** An icon file of the website with our own tick beside Phosphor's house. */
function iconFile(housePath: string, marker = '// Phosphor: house'): string {
  return [
    'const drawings = {',
    `  ${marker}`,
    '  home: (',
    '    <>',
    `      <path d="${housePath}" />`,
    '      <path d="M40,8h16Z" />',
    '    </>',
    '  ),',
    '  check: <path d="M5 12l4 4" />,',
    '} as const;',
  ].join('\n');
}

describe("Phosphor's icons", () => {
  let root = '';

  beforeEach(() => {
    root = mkdtempSync(join(tmpdir(), 'phosphor-'));
    mkdirSync(join(root, phosphorFolder), { recursive: true });
    writeFileSync(join(root, phosphorFolder, 'house.svg'), phosphorFile);
  });

  afterEach(() => rmSync(root, { recursive: true }));

  it('become filled shapes on a grid of 256, and our own lines beside them stay lines', () => {
    const icons = iconsOfFile(iconFile('M8,8h16Z'), root);
    expect(icons.get('home')).toEqual([
      { pathData: 'M8,8h16Z', filled: true, grid: 256 },
      { pathData: 'M40,8h16Z', filled: true, grid: 256 },
    ]);
    expect(icons.get('check')).toEqual([{ pathData: 'M5 12l4 4', filled: false }]);
  });

  it('stop the generator when a drawing was changed', () => {
    expect(() => iconsOfFile(iconFile('M9,9h16Z'), root)).toThrow(/Phosphor: house.*differs/);
  });

  it('stop the generator when the original file is missing', () => {
    const source = iconFile('M8,8h16Z', '// Phosphor: house-bold');
    expect(() => iconsOfFile(source, root)).toThrow(/Copy Phosphor's file house-bold\.svg/);
  });

  it('can stand among the reactions to a comment too', () => {
    const one = phosphorFile.replace('<path d="M40,8h16Z"/>', '');
    writeFileSync(join(root, phosphorFolder, 'heart.svg'), one);
    const source =
      "const reactionPaths = {\n  // Phosphor: heart\n  heart: 'M8,8h16Z',\n  wow: 'M1 1h2',\n};";
    const icons = reactionIconsOf(source, root);
    expect(icons.get('reactionHeart')?.[0]).toMatchObject({ filled: true, grid: 256 });
    expect(icons.get('reactionWow')).toEqual([{ pathData: 'M1 1h2', filled: false }]);
  });

  it('reach Android through the Phosphor helper, and the other icons through the line helper', () => {
    const kotlin = kotlinIconsSource(iconsOfFile(iconFile('M8,8h16Z'), root));
    expect(kotlin).toContain(
      'phosphorIcon("home", listOf(\n            "M8,8h16Z",\n            "M40,8h16Z",',
    );
    expect(kotlin).toContain('lineIcon("check", listOf(\n            Line("M5 12l4 4"),');
    expect(kotlin).toContain('ImageVector.Builder(name, 24.dp, 24.dp, 256f, 256f)');
  });

  it('keep their grid in an iPhone image, with no line around the shape', () => {
    const svg = svgSource(iconsOfFile(iconFile('M8,8h16Z'), root).get('home') ?? []);
    expect(svg).toContain('viewBox="0 0 256 256"');
    expect(svg).not.toContain('stroke');
  });

  it('are refused when a file holds more than filled paths', () => {
    expect(() =>
      phosphorPathsOf(phosphorFile.replace('</svg>', '<circle r="4"/></svg>')),
    ).toThrow();
    expect(phosphorNameOf('  // A tick.')).toBeUndefined();
  });

  it('stand in the repository as files that can be read, with the license beside them', () => {
    const files = readdirSync(phosphorFolder);
    expect(readFileSync(join(phosphorFolder, 'LICENSE'), 'utf8')).toContain('MIT License');
    for (const file of files.filter((name) => name.endsWith('.svg')))
      expect(phosphorPathsOf(readFileSync(join(phosphorFolder, file), 'utf8'))).not.toEqual([]);
  });
});
