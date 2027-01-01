/**
 * Checks that no file in public/ has an address that a function in functions/ answers (story
 * S1-E11-126; Quinn, 1 January 2027).
 *
 * Cloudflare Pages runs a function before it looks for a file, so a picture in public/guides/ would
 * never show: functions/guides/ answers with the page instead. The preview server of the browser
 * tests doesn't do that, so only this test sees it.
 */
import { readdirSync } from 'node:fs';
import { join } from 'node:path';

import { describe, expect, it } from 'vitest';

/** The names in a folder of the project, as they stand in an address. */
function namesIn(folder: string): string[] {
  return readdirSync(join(process.cwd(), folder)).map((name) => name.replace(/\.tsx?$/, ''));
}

describe('the files in public', () => {
  it('have no name that a function answers', () => {
    const answered = new Set(namesIn('functions'));
    expect(answered).toContain('guides');
    expect(namesIn('public').filter((name) => answered.has(name))).toEqual([]);
  });
});
