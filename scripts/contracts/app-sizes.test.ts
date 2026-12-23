/**
 * Tests for the apps' one list of sizes (S1-E16-16): scripts/contracts/app-sizes.ts turns
 * contracts/app-sizes.json into Kotlin. The guard's own tests are in app-size-guard.test.ts.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import { kotlinSizesSource, readSizes, sizesFile } from './app-sizes';
import { typeStylesFile } from './app-type';

const root = process.cwd();
const css = readFileSync(join(root, typeStylesFile), 'utf8');

/** A list with one name in each group; a test swaps the group it looks at. */
function listWith(groups: Record<string, unknown>): string {
  const one = { value: 8, use: 'One size.' };
  const text = { body: { value: 'body', use: 'Running text.' } };
  return JSON.stringify({
    text,
    space: { small: one },
    size: { icon: one },
    fixed: { line: one },
    ...groups,
  });
}

/** The Kotlin for a list. */
function kotlinFor(groups: Record<string, unknown>): string {
  return kotlinSizesSource(readSizes(listWith(groups)), css);
}

describe('the list of sizes', () => {
  it('reads the real file and gives every name one use', () => {
    const sizes = readSizes(readFileSync(join(root, sizesFile), 'utf8'));
    expect(Object.keys(sizes.size).length).toBeGreaterThan(20);
  });

  it('writes one number as the same size in every window', () => {
    const kotlin = kotlinFor({ size: { button: { value: 48, use: 'A button.' } } });
    expect(kotlin).toContain(
      '/** A button. */\n    val button: Dp\n        @Composable get() = 48.dp',
    );
  });

  it('writes a size for each width', () => {
    const value = { phone: 44, smallTablet: 44, tablet: 48 };
    const kotlin = kotlinFor({ size: { button: { value, use: 'A button.' } } });
    expect(kotlin).toContain(
      'get() = forWindow(phone = 44.dp, smallTablet = 44.dp, tablet = 48.dp)',
    );
  });

  it('writes a size for iPhone and Android, each by width where it needs to', () => {
    const value = { iphone: 48, android: { phone: 56, smallTablet: 56, tablet: 64 } };
    const kotlin = kotlinFor({ size: { topBar: { value, use: 'The bar.' } } });
    expect(kotlin).toContain(
      'get() = forSystem(iphone = 48.dp, android = forWindow(phone = 56.dp, smallTablet = 56.dp, tablet = 64.dp))',
    );
  });

  it('writes a text as a website style or as its own size', () => {
    const own = { font: 'Heading', size: 17, lineHeight: 22, weight: 600 };
    const kotlin = kotlinFor({
      text: { row: { value: 'card-title', use: 'A row.' }, bar: { value: own, use: 'The bar.' } },
    });
    expect(kotlin).toContain('get() = GhemotocTypeScale.cardTitle.toTextStyle()');
    expect(kotlin).toContain(
      'get() = GhemotocTextStyle(GhemotocFontRole.Heading, 17, 22, 600, 0.0, false).toTextStyle()',
    );
  });

  it('refuses a text style the website does not have', () => {
    const text = { row: { value: 'huge-title', use: 'A row.' } };
    expect(() => kotlinFor({ text })).toThrow('no type-huge-title');
  });

  it.each([
    ['a missing width', { value: { phone: 44, tablet: 48 }, use: 'A button.' }],
    ['a negative size', { value: -4, use: 'A button.' }],
    ['a name without its use', { value: 48 }],
  ])('refuses %s', (_, button) => {
    expect(() => kotlinFor({ size: { button } })).toThrow();
  });

  it('keeps a fixed value to one number', () => {
    const line = { value: { phone: 1, smallTablet: 1, tablet: 2 }, use: 'A line.' };
    expect(() => kotlinFor({ fixed: { line } })).toThrow();
  });
});
