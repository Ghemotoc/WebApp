/**
 * The iPhone and iPad apps draw Apple's own symbols (S1-E16-64; Robert, 1 Jan 2027). Two things could
 * break that without anybody seeing it on Android, where the pictures of the screens are made: a page
 * that draws an icon past AppIcon, and a new icon without a symbol's name.
 *
 * Who calls it: `npm test`. What it reads: the shared pages, GhemotocIcons.kt and AppleSymbols.kt.
 */
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import { kotlinIconsFile } from './app-icons';

const sharedUi = 'apps/kotlin/shared/ui/src';
const symbolsFile = `${sharedUi}/iosMain/kotlin/tech/ghemotoc/ui/platform/AppleSymbols.kt`;

/** They look the same on every phone: Apple's hearts and faces mean other things, and it has no ghost. */
const sameEverywhere = [
  'reactionHeart',
  'reactionFire',
  'reactionLaugh',
  'reactionWow',
  'reactionSad',
  'reactionStar',
  'moodScary',
];

/** Only the website draws these today. An app page that needs one gives it Apple's name first. */
const onlyOnTheWebsite = [
  'import',
  'join',
  'sceneBreak',
  'split',
  'timer',
  'tree',
  'treeStructure',
];

/** Filled and bold drawings are for Android's bar and menus; Apple draws its own. */
const isForAndroidBars = (name: string) => /(Filled|Bold)$/.test(name);

/** The first words in quotes after each match of `pattern`. */
const namesIn = (file: string, pattern: RegExp) =>
  [...readFileSync(file, 'utf8').matchAll(pattern)].map((match) => match[1] ?? '');

describe("Apple's symbols in the iPhone and iPad apps", () => {
  const icons = namesIn(kotlinIconsFile, /(?:lineIcon|phosphorIcon)\("(\w+)"/g);
  const symbols = namesIn(symbolsFile, /^ {4}"(\w+)" to "/gm);

  it('every shared icon has a symbol, except the ones that look the same everywhere', () => {
    const missing = icons.filter((name) => !isForAndroidBars(name) && !symbols.includes(name));
    expect(missing.sort()).toEqual([...sameEverywhere, ...onlyOnTheWebsite].sort());
  });

  it('no app page draws an icon that only the website has', () => {
    const pages = readdirSync(sharedUi, { recursive: true, encoding: 'utf8' })
      .filter((file) => file.endsWith('.kt') && !file.endsWith('GhemotocIcons.kt'))
      .map((file) => readFileSync(join(sharedUi, file), 'utf8'))
      .join('\n');
    // In Kotlin the same name starts with a capital: "tree" is GhemotocIcons.Tree.
    const kotlinName = (name: string) => `${name.charAt(0).toUpperCase()}${name.slice(1)}`;
    const drawn = onlyOnTheWebsite.filter((name) =>
      new RegExp(`GhemotocIcons\\.${kotlinName(name)}\\b`).test(pages),
    );
    expect(drawn).toEqual([]);
  });

  it('no symbol belongs to an icon that is gone', () => {
    expect(symbols.filter((name) => !icons.includes(name))).toEqual([]);
  });

  it('every shared page draws its icons through AppIcon', () => {
    const pages = readdirSync(`${sharedUi}/commonMain`, { recursive: true, encoding: 'utf8' });
    const past = pages
      .filter((file) => file.endsWith('.kt') && !file.endsWith('components/AppIcon.kt'))
      .filter((file) =>
        readFileSync(join(sharedUi, 'commonMain', file), 'utf8').includes(
          'import androidx.compose.material3.Icon\n',
        ),
      );
    expect(past).toEqual([]);
  });
});
