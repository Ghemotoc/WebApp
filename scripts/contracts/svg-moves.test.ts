/**
 * Tests for the moves in the apps' icons (S1-E16-39): Android 8 puts a relative move after a closed
 * outline in the wrong place, so none may reach Kotlin.
 */
import { describe, expect, it } from 'vitest';

import { buildThemeFiles } from './app-theme';
import { fixedMoves } from './svg-moves';

describe('moves in an SVG path', () => {
  it('count from the first point of the outline before them', () => {
    expect(fixedMoves('M56,48h48V64H56Zm0,32h48v96H56Zm48,128H56V192h48v16Z')).toBe(
      'M56,48h48V64H56ZM56,80h48v96H56ZM104,208H56V192h48v16Z',
    );
  });

  it('read numbers without a space between them, and keep the lines after a move', () => {
    expect(fixedMoves('M1 1h2zm.5-.25 3 4z')).toBe('M1 1h2zM1.5,0.75l3,4z');
  });

  it('stay as they are when they already name a fixed point', () => {
    expect(fixedMoves('M8 8a4 4 0 1 0 8 0zM2 2h1z')).toBe('M8 8a4 4 0 1 0 8 0zM2 2h1z');
  });

  it('are refused after an open line, where the point would have to be worked out', () => {
    expect(() => fixedMoves('M1 1h2m3 3h1')).toThrow('open line');
  });

  it('are never relative in the Kotlin files', () => {
    for (const [path, contents] of buildThemeFiles(process.cwd())) {
      if (path.endsWith('.kt')) expect(contents, path).not.toMatch(/"M[^"]*[zZ][\s,]*m/);
    }
  });
});
