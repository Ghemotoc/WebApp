/**
 * Tests for the app theme and icon generators (APPS-2c): how tokens.css becomes Kotlin colours,
 * how the website's icons become Kotlin and iPhone icons, and that nothing staff reaches an app.
 */
import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import {
  circlePath,
  drawingShapes,
  iconsOfFile,
  readBrandLogo,
  kotlinIconName,
  readAppIcons,
  rectanglePath,
} from './app-icons';
import {
  blockDeclarations,
  buildThemeFiles,
  colourTokens,
  dayAndNightColours,
  kotlinColour,
  kotlinTokenName,
  parseColour,
  resolveValue,
  staleThemeFiles,
} from './app-theme';

const root = process.cwd();

describe('app theme colours', () => {
  it('reads hex, rgb with commas, rgb with a slash and transparent', () => {
    expect(parseColour('#ca064b')).toEqual({ red: 202, green: 6, blue: 75, alpha: 1 });
    expect(parseColour('#fff')).toEqual({ red: 255, green: 255, blue: 255, alpha: 1 });
    expect(parseColour('rgba(202, 6, 75, 0.16)')).toEqual({
      red: 202,
      green: 6,
      blue: 75,
      alpha: 0.16,
    });
    expect(parseColour('rgb(255 255 255 / 0.85)')).toEqual({
      red: 255,
      green: 255,
      blue: 255,
      alpha: 0.85,
    });
    expect(parseColour('transparent')?.alpha).toBe(0);
  });

  it('leaves out gradients, shadows and blurs', () => {
    expect(parseColour('linear-gradient(#f6f1fb, #f6f1fb)')).toBeUndefined();
    expect(parseColour('0 10px 24px rgb(42 14 51 / 0.1)')).toBeUndefined();
    expect(parseColour('none')).toBeUndefined();
  });

  it('follows var() references and drops staff tokens', () => {
    const tokens = new Map([
      ['--accent', '#ca064b'],
      ['--thread', 'var(--accent)'],
      ['--staff-strip', '#48125d'],
    ]);
    expect(resolveValue(tokens, 'var(--thread)')).toBe('#ca064b');
    expect([...colourTokens(tokens).keys()]).toEqual(['accent', 'thread']);
  });

  it('writes Kotlin names and colours', () => {
    expect(kotlinTokenName('surface-box-inner')).toBe('surfaceBoxInner');
    expect(kotlinColour({ red: 202, green: 6, blue: 75, alpha: 0.16 })).toBe('Color(0x29CA064B)');
  });

  it('reads one block only, without its comments', () => {
    const css = "\n[data-theme='night'] {\n  /* --ghost: #000; */\n  --paper: #0e0e10;\n}\n";
    expect([...blockDeclarations(css, "[data-theme='night'] {")]).toEqual([['--paper', '#0e0e10']]);
  });

  it('gives the same names by day and at night, with the new look values', () => {
    const { day, night } = dayAndNightColours(readFileSync('src/styles/tokens.css', 'utf8'));
    expect([...day.keys()]).toEqual([...night.keys()]);
    expect(day.get('plum-from')).toEqual({ red: 202, green: 6, blue: 75, alpha: 1 });
    expect(night.get('paper')).toEqual({ red: 14, green: 14, blue: 16, alpha: 1 });
  });
});

describe('app icons', () => {
  it('turns circles and round rectangles into path data', () => {
    expect(circlePath(12, 8, 4)).toBe('M8 8a4 4 0 1 0 8 0a4 4 0 1 0 -8 0z');
    expect(rectanglePath('<rect x="3" y="5" width="18" height="14" rx="2" />')).toMatch(
      /^M5 5h14a2 2 0 0 1 2 2v10/,
    );
  });

  it('fills the dots inside a currentColor group and strokes the rest', () => {
    const shapes = drawingShapes(
      '<path d="M1 1h2" /><g fill="currentColor" stroke="none"><circle cx="5" cy="12" r="1" /></g>',
    );
    expect(shapes.map((shape) => shape.filled)).toEqual([false, true]);
  });

  it('reads every icon of a file, comments left out', () => {
    const source =
      'const drawings = {\n  // A tick.\n  check: <path d="M5 12l4 4" />,\n  plus: (\n    <>\n      <path d="M12 5v14" />\n    </>\n  ),\n} as const;';
    expect([...iconsOfFile(source, root).keys()]).toEqual(['check', 'plus']);
  });

  it("has the six reactions to a comment, five of them Phosphor's and our own surprised face", () => {
    const icons = readAppIcons(root);
    for (const name of ['Heart', 'Fire', 'Laugh', 'Sad', 'Star']) {
      expect(icons.get(`reaction${name}`)?.[0]).toMatchObject({ filled: true, grid: 256 });
    }
    // Ours stays a line on the grid of 24, which has no `grid` of its own.
    expect(icons.get('reactionWow')?.[0]).toMatchObject({ filled: false });
  });

  it('has the tab icons, with Profile drawn as the person icon', () => {
    const icons = readAppIcons(root);
    for (const name of ['home', 'library', 'write', 'profile', 'search', 'back'])
      expect(icons.has(name)).toBe(true);
    expect(icons.get('profile')).toEqual(icons.get('person'));
    expect(kotlinIconName('openBook')).toBe('OpenBook');
    // The cross that closes a window comes from the website's small set (S1-E16-17c).
    expect(icons.has('close')).toBe(true);
    // The bold and filled drawings have the weight in their name.
    expect(icons.has('libraryFilled')).toBe(true);
  });

  it("keeps a company logo's own colours, and refuses a file it can't draw whole", () => {
    const start = '<svg viewBox="0 0 48 24" aria-hidden="true">';
    const logo = readBrandLogo(`${start}<path fill="#ea4335" d="M1 1h2z"/></svg>`);
    expect(logo).toEqual({
      width: 48,
      height: 24,
      shapes: [{ colour: 'EA4335', pathData: 'M1 1h2z' }],
    });
    expect(() =>
      readBrandLogo(`${start}<path fill="#ea4335" d="M1 1z"/><circle r="2"/></svg>`),
    ).toThrow('filled paths only');
  });

  it('writes the iPhone tab image sets as template vectors', () => {
    const files = buildThemeFiles(root);
    const contents = JSON.parse(
      files.get('apps/kotlin/iosApp/iosApp/Assets.xcassets/ghemotoc.home.imageset/Contents.json') ??
        '{}',
    );
    expect(contents.properties).toEqual({
      'preserves-vector-representation': true,
      'template-rendering-intent': 'template',
    });
  });

  it('writes the iPhone colour sets with a day and a night value', () => {
    const files = buildThemeFiles(root);
    const accent = JSON.parse(
      files.get('apps/kotlin/iosApp/iosApp/Assets.xcassets/AccentColor.colorset/Contents.json') ??
        '{}',
    );
    expect(accent.colors[0].color.components.red).toBe('0xCA');
    expect(accent.colors[1].appearances).toEqual([{ appearance: 'luminosity', value: 'dark' }]);
    expect(accent.colors[1].color.components.red).toBe('0xFF');
  });

  it('never writes a staff icon or token', () => {
    const files = buildThemeFiles(root);
    for (const [path, text] of files) {
      expect(path.toLowerCase()).not.toContain('staff');
      expect(text).not.toMatch(/val staff/i);
    }
  });

  it('matches the committed files', () => {
    expect(staleThemeFiles(root)).toEqual([]);
  });
});
