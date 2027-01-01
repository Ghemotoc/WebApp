/**
 * Checks the pictures of the writing guides (story S1-E11-126): every one has its small copy, 600 px
 * wide, which phones load, and none is heavier than a page can bear.
 */
import { readdirSync, statSync } from 'node:fs';
import { join } from 'node:path';

import { describe, expect, it } from 'vitest';

const folder = join(process.cwd(), 'public/guide-pictures');
const files = readdirSync(folder);
const isSmall = (file: string) => file.endsWith('-600.webp');

describe('the pictures in public/guide-pictures', () => {
  it('each have a small copy', () => {
    const large = files.filter((file) => !isSmall(file));
    expect(large.length).toBeGreaterThan(0);
    expect(files.filter(isSmall).sort()).toEqual(
      large.map((file) => file.replace(/\.webp$/, '-600.webp')).sort(),
    );
  });

  it('are 600 KB at most, and their small copies 200 KB', () => {
    const tooHeavy = files.filter(
      (file) => statSync(join(folder, file)).size > (isSmall(file) ? 200 : 600) * 1024,
    );
    expect(tooHeavy).toEqual([]);
  });
});
