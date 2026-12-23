/**
 * Tests for the guard that keeps typed sizes out of the app screens (S1-E16-16):
 * scripts/contracts/app-size-guard.ts.
 */
import { describe, expect, it } from 'vitest';
import { allowedPaths, checkScreen, checkScreens, isAllowedPath } from './app-size-guard';

/** What the guard finds in a line of code. */
function foundIn(code: string): string[] {
  return checkScreen('Screen.kt', code).map(({ text }) => text);
}

describe('the size guard', () => {
  it('finds no typed size in the screens today, and no exception that is not needed', () => {
    expect(checkScreens(process.cwd())).toEqual({ findings: [], unused: [] });
  });

  it.each([
    ['Modifier.padding(16.dp)', '16.dp'],
    ['val line = 1.75.dp.toPx()', '1.75.dp'],
    ['offset(x = (-3).dp)', '3).dp'],
    ['copy(fontSize = 12.sp)', '12.sp'],
    ['height(Dp(12f))', 'Dp(12f'],
    ['height(ROW_HEIGHT.dp)', 'ROW_HEIGHT.dp'],
    ['style = MaterialTheme.typography.titleLarge', 'typography.titleLarge'],
    ['GhemotocTypeScale.h2.toTextStyle()', 'GhemotocTypeScale.h2'],
  ])('finds the size in %s', (code, text) => {
    expect(foundIn(code)).toEqual([text]);
  });

  it.each([
    ['Modifier.padding(GhemotocSpace.large)'],
    ['style = GhemotocText.titleRow'],
    ['copy(fontSize = chosenSize.sp)'],
    ['max(MINIMUM_COVER_TITLE_SIZE.dp, size)'],
    ['height(SHELF_COVER_WIDTH * 1.5f)'],
    ['// the board draws 16.dp here'],
    ['/** 48.dp on a phone. */'],
    ['import androidx.compose.ui.unit.dp'],
  ])('lets %s pass', (code) => {
    expect(foundIn(code)).toEqual([]);
  });

  it('names the right line under a long comment', () => {
    const code = '/*\n * Two lines.\n */\nval gap = 8.dp';
    expect(checkScreen('Screen.kt', code)[0]?.line).toBe(4);
  });

  it('treats a path that ends in a slash as a folder', () => {
    expect(isAllowedPath(`${allowedPaths[0]}GhemotocSizes.kt`)).toBe(true);
    expect(isAllowedPath('apps/kotlin/shared/ui/Other.kt')).toBe(false);
  });
});
