/**
 * Gives the pictures that Apple's test tool exported names that a person can read.
 *
 * Who calls it: .github/workflows/iphone-look.yml, as
 * `node scripts/iphone-look/name-pictures.ts <exported folder> <folder for the pictures>`, after
 * `xcrun xcresulttool export attachments`. That writes the files under numbers, and manifest.json with
 * the names the test gave.
 * What it keeps: the pictures, and of a step that failed also Apple's last picture and short film.
 */
import { copyFileSync, mkdirSync, readFileSync } from 'node:fs';
import { extname, join } from 'node:path';
import { pathToFileURL } from 'node:url';

/** One test in Apple's list, with its files. */
export interface ExportedTest {
  testIdentifier: string;
  attachments: {
    exportedFileName: string;
    suggestedHumanReadableName: string;
    isAssociatedWithFailure?: boolean;
  }[];
}

/** The files worth keeping: where each one is and what it will be called. */
export function namedFiles(tests: ExportedTest[]): { from: string; to: string }[] {
  return tests.flatMap((test) => {
    const testName = test.testIdentifier.replace(/^.*\//, '').replace(/\(\)$/, '');
    return test.attachments.flatMap((file, index) => {
      const kind = extname(file.exportedFileName).toLowerCase();
      // Words that a test notes (a hierarchy, a log) are not pictures.
      if (!['.png', '.jpg', '.jpeg', '.heic', '.mp4', '.mov'].includes(kind)) return [];
      // Apple adds a number and a long code to the name that the test gave: "classics_day_0_1A2B….png".
      const given = file.suggestedHumanReadableName
        .replace(/\.\w+$/, '')
        .replace(/_\d+_[0-9A-F-]{36}$/i, '');
      const isOurs = /_(day|night)$/.test(given);
      const name = isOurs ? given : `failed_${testName}_${String(index)}`;
      return [{ from: file.exportedFileName, to: `${name}${kind}` }];
    });
  });
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
  const [, , exported, pictures] = process.argv;
  if (!exported || !pictures)
    throw new Error('Name the exported folder and the folder for the pictures.');
  const tests = JSON.parse(readFileSync(join(exported, 'manifest.json'), 'utf8')) as ExportedTest[];
  mkdirSync(pictures, { recursive: true });
  for (const { from, to } of namedFiles(tests))
    copyFileSync(join(exported, from), join(pictures, to));
}
