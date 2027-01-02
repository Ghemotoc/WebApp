/**
 * Every screen of the apps reads its texts through the app's own functions, so a text that the team
 * changes on the website shows in the apps too (S1-E16-115). Compose has functions of the same names
 * that know only the texts built into the app, and a screen with those would keep the old words.
 *
 * Who calls it: `npm test`. What it reads: the Kotlin files of the apps.
 */
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';

import { placeholderFiles } from './app-texts';

const appFolders = ['apps/kotlin/shared/ui/src', 'apps/kotlin/androidApp/src'];

/** The one file that may use Compose's own functions: it holds the app's. */
const ownFunctions = 'teamtexts/AppText.kt';

const composeImport =
  /^import org\.jetbrains\.compose\.resources\.(stringResource|pluralStringResource|getString|getPluralString|stringArrayResource|\*)/m;

describe('texts that the team changes', () => {
  it('reach every screen, because none reads a text past the app’s own functions', () => {
    const late = appFolders.flatMap((folder) =>
      readdirSync(folder, { recursive: true, encoding: 'utf8' })
        .filter((file) => file.endsWith('.kt') && !file.endsWith(ownFunctions))
        .filter((file) => composeImport.test(readFileSync(join(folder, file), 'utf8'))),
    );
    // Import the function of the same name from tech.ghemotoc.ui.teamtexts instead.
    expect(late).toEqual([]);
  });

  it('get a new version number when a placeholder moves', () => {
    const files = (names: string[]) => [
      ...placeholderFiles(
        new Map([
          ['a__b', names],
          ['a__c', []],
        ]),
      ).values(),
    ];
    const [list, version] = files(['day', 'name']);
    expect(list).toBe('a__b=day,name\n');
    expect(version).toContain('PLACEHOLDER_VERSION = "');
    expect(files(['name', 'day'])[1]).not.toBe(version);
  });
});
