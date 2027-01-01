/**
 * Tests for the split of the browser tests (story S1-E1-28): no file is left out or run twice, the
 * parts take about the same time, and the workflow has a machine for each part.
 */
import { readFileSync } from 'node:fs';

import { describe, expect, it } from 'vitest';

import {
  browserTestFiles,
  filesOfPart,
  readMeasuredSeconds,
  splitIntoParts,
} from './browser-parts.ts';

const workflow = readFileSync(new URL('../../.github/workflows/ci.yml', import.meta.url), 'utf8');

/** The part numbers in the workflow: one machine each. */
const partNumbers = (/^ {8}shard: \[([\d, ]+)\]$/m.exec(workflow)?.[1] ?? '')
  .split(',')
  .map(Number);

describe('the parts of the browser tests (S1-E1-28)', () => {
  it('has ten machines, numbered from 1 without a gap', () => {
    expect(partNumbers).toEqual([1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
  });

  it('runs every test file exactly once over the ten parts', () => {
    const files = partNumbers.flatMap((number) => filesOfPart(number, partNumbers.length));

    expect(files.toSorted()).toEqual(browserTestFiles());
    expect(files.length).toBeGreaterThan(300);
  });

  it('gives every part about the same work', () => {
    const parts = splitIntoParts(browserTestFiles(), readMeasuredSeconds(), partNumbers.length);
    const seconds = parts.map((part) => part.seconds);

    expect(Math.max(...seconds) - Math.min(...seconds)).toBeLessThan(120);
  });

  it('puts a file that nobody has measured in a part as well', () => {
    const parts = splitIntoParts(
      ['e2e/new.spec.ts', 'e2e/old.spec.ts'],
      { 'e2e/old.spec.ts': 5 },
      2,
    );

    expect(parts.map((part) => part.files)).toEqual([['e2e/new.spec.ts'], ['e2e/old.spec.ts']]);
  });

  it('stops with an error for a part that does not exist', () => {
    expect(() => filesOfPart(0, 10)).toThrow('There is no part 0 of 10.');
    expect(() => filesOfPart(11, 10)).toThrow('There is no part 11 of 10.');
    expect(() => filesOfPart(Number.NaN, 10)).toThrow();
  });
});
