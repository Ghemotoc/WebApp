/**
 * Tests for the Android launcher generator (app-launcher.ts): the emblem fits the adaptive
 * icon's safe circle, the colours come from the tokens and the committed files match.
 */
import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import {
  adaptiveIconSafeDiameter,
  adaptiveIconSize,
  androidColour,
  androidResFolder,
  emblemFile,
  placeEmblem,
  readEmblem,
} from './app-launcher';
import { buildThemeFiles } from './app-theme';

const root = process.cwd();
const emblem = readEmblem(readFileSync(`${root}/${emblemFile}`, 'utf8'));

describe('android launcher icon', () => {
  it('reads the one path of the emblem with its even-odd fill', () => {
    expect(emblem.evenOdd).toBe(true);
    expect(emblem.viewBoxWidth).toBe(1000);
    expect(emblem.pathData.startsWith('M')).toBe(true);
  });

  it('refuses an emblem with more than one path', () => {
    const twoPaths = '<svg viewBox="0 0 10 10"><path d="M0 0L1 1Z"/><path d="M2 2L3 3Z"/></svg>';
    expect(() => readEmblem(twoPaths)).toThrow(/exactly one path/);
  });

  it('keeps every point of the emblem inside the 66 dp safe circle, centred', () => {
    const placement = placeEmblem(emblem);
    const numbers = (emblem.pathData.match(/-?\d*\.?\d+/g) ?? []).map(Number);
    const centre = adaptiveIconSize / 2;
    let furthest = 0;
    for (let index = 0; index + 1 < numbers.length; index += 2) {
      const x = (numbers[index] as number) * placement.scale + placement.translateX;
      const y = (numbers[index + 1] as number) * placement.scale + placement.translateY;
      furthest = Math.max(furthest, Math.hypot(x - centre, y - centre));
    }
    expect(furthest).toBeLessThanOrEqual(adaptiveIconSafeDiameter / 2 + 1e-9);
    // It fills the circle: the furthest point touches it.
    expect(furthest).toBeGreaterThan(adaptiveIconSafeDiameter / 2 - 0.01);
  });

  it('writes Android colours, with alpha only when see-through', () => {
    expect(androidColour({ red: 42, green: 14, blue: 51, alpha: 1 })).toBe('#2A0E33');
    expect(androidColour({ red: 255, green: 255, blue: 255, alpha: 0.5 })).toBe('#80FFFFFF');
  });

  it('paints the foreground in the day logo colour and the launch screen in the page colour', () => {
    const files = buildThemeFiles(root);
    const foreground = files.get(`${androidResFolder}/drawable/ic_launcher_foreground.xml`);
    const menu = files.get(`${androidResFolder}/drawable/ghemotoc_emblem.xml`);
    const day = files.get(`${androidResFolder}/values/ghemotoc_launch_colors.xml`);
    const night = files.get(`${androidResFolder}/values-night/ghemotoc_launch_colors.xml`);
    expect(foreground).toContain('android:fillColor="#2A0E33"');
    expect(foreground).toContain('android:fillType="evenOdd"');
    expect(menu).toContain('android:viewportWidth="1000"');
    expect(day).toContain('<color name="ghemotoc_launch_background">#FFFFFF</color>');
    expect(day).toContain('<color name="ghemotoc_icon_background">#F6F1FB</color>');
    expect(night).toContain('<color name="ghemotoc_launch_background">#0E0E10</color>');
    expect(night).not.toContain('ghemotoc_icon_background');
  });

  it('draws the notification icon in white, inside its box', () => {
    const icon =
      buildThemeFiles(root).get(`${androidResFolder}/drawable/ic_notification.xml`) ?? '';
    const scale = Number(/scaleX="([\d.]+)"/.exec(icon)?.[1]);
    const moveY = Number(/translateY="([\d.]+)"/.exec(icon)?.[1]);
    expect(icon).toContain('android:fillColor="#FFFFFFFF"');
    expect(emblem.viewBoxHeight * scale + 2 * moveY).toBeCloseTo(24, 3);
    expect(moveY).toBeGreaterThanOrEqual(0.999);
  });
});
